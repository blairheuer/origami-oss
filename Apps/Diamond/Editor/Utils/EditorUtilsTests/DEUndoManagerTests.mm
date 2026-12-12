/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import <XCTest/XCTest.h>

#import <EditorUtils/DECoalescedUndoInfo.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/NSNumber+DEIdentifier.h>

#pragma mark - FakePortValueDelegate

@interface FakeModelController : NSObject <DEUndoManagerCoalescedEditDelegate>

@property (nonatomic, readonly) DECoalescedUndoInfo *lastUndoPerformed;
@property (nonatomic, readonly) NSUInteger coalescedUndoesPerformedCount;

@property (nonatomic, readonly) NSMutableDictionary<NSNumber *, DEValue *> *portValues;

@property (nonatomic, readonly) NSInteger tag;

@end

@implementation FakeModelController

- (instancetype)initWithPortValues:(NSDictionary<NSNumber *, DEValue *> *)values
{
  self = [super init];
  if (self) {
    _portValues = [(values ?: @{}) mutableCopy];
  }
  return self;
}

- (DEValue *)valueForPortID:(DEIdentifier)portID
{
  return _portValues[@(portID)];
}

- (void)setValue:(DEValue *)value forPort:(DEIdentifier)portID andRegisterUndo:(DEUndoManager *)undoManager
{
  [self setValue:value forPort:portID andRegisterUndo:undoManager editingPortComponent:NSNotFound];
}

- (void)setValue:(DEValue *)value
               forPort:(DEIdentifier)portID
       andRegisterUndo:(DEUndoManager *)undoManager
  editingPortComponent:(NSUInteger)editingPortComponent
{
  DEValue *oldValue = self->_portValues[@(portID)];
  [undoManager registerUndoValue:oldValue forPortID:portID editingPortComponent:editingPortComponent];
  // Commit the value
  self->_portValues[@(portID)] = value;
}

- (void)undoManager:(DEUndoManager *)undoManager performCoalescedUndo:(nonnull DECoalescedUndoInfo *)undoInfo
{
  _coalescedUndoesPerformedCount += 1;
  _lastUndoPerformed = undoInfo;

  [undoInfo.portValuesToAdd
    enumerateKeysAndObjectsUsingBlock:^(NSNumber *_Nonnull portID, DEValue *_Nonnull value, BOOL *_Nonnull stop) {
      // Commit the values and register the redo operation
      [self setValue:value forPort:portID.deIdentifierValue andRegisterUndo:undoManager];
    }];
}

- (DEIdentifier)selectedRenderer
{
  return 0;
}

- (nullable DEEditorFocus *)focus
{
  return nil;
}

- (void)setTag:(NSInteger)tag andRegisterUndo:(DEUndoManager *)undoManager
{
  NSInteger oldTag = _tag;
  [undoManager registerUndoWithTarget:self
                              handler:^(FakeModelController *_Nonnull target) {
                                [target setTag:oldTag andRegisterUndo:undoManager];
                              }];
  _tag = tag;
}

@end

#pragma mark - FakeUndoObserver

@interface FakeUndoObserver : NSObject <DEUndoManagerObserver>
@property (nonatomic, readonly, assign) NSUInteger undoManagerWillUndo;
@property (nonatomic, readonly, assign) NSUInteger undoManagerDidUndo;
@property (nonatomic, readonly, assign) NSUInteger undoManagerWillRedo;
@property (nonatomic, readonly, assign) NSUInteger undoManagerDidRedo;
@property (nonatomic, readonly, assign) NSUInteger undoManagerWillRegisterUndo;
@end

@implementation FakeUndoObserver {
  NSUInteger _last;
}

- (void)undoManagerWillUndo:(DEUndoManager *)undoManager
{
  _undoManagerWillUndo = ++_last;
}

- (void)undoManagerDidUndo:(DEUndoManager *)undoManager
{
  _undoManagerDidUndo = ++_last;
}

- (void)undoManagerWillRedo:(DEUndoManager *)undoManager
{
  _undoManagerWillRedo = ++_last;
}

- (void)undoManagerDidRedo:(DEUndoManager *)undoManager
{
  _undoManagerDidRedo = ++_last;
}

- (void)undoManagerWillRegisterUndo:(DEUndoManager *)undoManager undoDescription:(NSString *)undoDescription
{
  _undoManagerWillRegisterUndo = ++_last;
}

- (void)undoManager:(DEUndoManager *)undoManager didBeginUndoGroupWithIdentifier:(NSString *)identifier
{
  // Ignored
}

- (void)undoManager:(DEUndoManager *)undoManager didEndUndoGroupWithIdentifier:(NSString *)identifier
{
  // Ignored
}

- (void)undoManager:(DEUndoManager *)undoManager didBeginCoalescingChanges:(DECoalescedUndoInfo *)undoInfo
{
  // Ignored
}

- (void)undoManager:(DEUndoManager *)undoManager
  willRegisterCoalescedChangesWhenSomethingNewChanges:(DECoalescedUndoInfo *)undoInfo
{
  // Ignored
}

@end

#pragma mark - DEUndoManagerTests

@interface DEUndoManagerTests : XCTestCase
@end

@implementation DEUndoManagerTests

- (void)testObserver
{
  DEUndoManager *undoManager = [DEUndoManager new];
  FakeUndoObserver *observer = [FakeUndoObserver new];

  // Add observer and confirm that methods are called in expected order.
  [undoManager addObserver:observer];

  XCTAssertEqual(0, observer.undoManagerWillRegisterUndo);
  [undoManager registerUndoWithTarget:undoManager
                              handler:^(id _Nonnull target) { // Undo
                                [target registerUndoWithTarget:target
                                                       handler:^(id _Nonnull target2) { // Redo in Undo
                                                         [target2 registerUndoWithTarget:target2
                                                                                 handler:^(id _Nonnull target3) {
                                                                                   // Undo in Redo
                                                                                   // Nothing more for test
                                                                                 }];
                                                       }];
                              }];
  XCTAssertEqual(1, observer.undoManagerWillRegisterUndo);

  XCTAssertEqual(0, observer.undoManagerWillUndo);
  XCTAssertEqual(0, observer.undoManagerDidUndo);
  [undoManager undo];
  XCTAssertEqual(2, observer.undoManagerWillUndo);
  XCTAssertEqual(3, observer.undoManagerWillRegisterUndo); // This undo registers redo
  XCTAssertEqual(4, observer.undoManagerDidUndo);

  XCTAssertEqual(0, observer.undoManagerWillRedo);
  XCTAssertEqual(0, observer.undoManagerDidRedo);
  [undoManager redo];
  XCTAssertEqual(5, observer.undoManagerWillRedo);
  XCTAssertEqual(6, observer.undoManagerWillRegisterUndo); // This redo registers undo
  XCTAssertEqual(7, observer.undoManagerDidRedo);

  // Now remove observer and confirm that none of the methods called again.
  [undoManager removeObserver:observer];

  [undoManager registerUndoWithTarget:undoManager
                              handler:^(id _Nonnull target) {
                                [target registerUndoWithTarget:target
                                                       handler:^(id _Nonnull innerTarget) {
                                                       }];
                              }];
  [undoManager undo];
  [undoManager redo];

  XCTAssertEqual(2, observer.undoManagerWillUndo);
  XCTAssertEqual(4, observer.undoManagerDidUndo);
  XCTAssertEqual(5, observer.undoManagerWillRedo);
  XCTAssertEqual(6, observer.undoManagerWillRegisterUndo);
  XCTAssertEqual(7, observer.undoManagerDidRedo);
}

#pragma mark - Port Coalescing

- (void)testCoalescedPortImplicitGroup
{
  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent = YES; // Implicit undo group will be created
  FakeModelController *fakeModelController = [[FakeModelController alloc] initWithPortValues:@{
    @1001 : [DEValue valueWithFloat:0.],
    @2001 : [DEValue valueWithFloat:0.],
  }];
  undoManager.coalescedEditDelegate = fakeModelController;

  // Set value on coalesced port
  [fakeModelController setValue:[DEValue valueWithFloat:1.] forPort:1001 andRegisterUndo:undoManager];

  // Set another value on coalesced port
  [fakeModelController setValue:[DEValue valueWithFloat:2.] forPort:1001 andRegisterUndo:undoManager];

  // One value on another port
  [fakeModelController setValue:[DEValue valueWithFloat:3.] forPort:2001 andRegisterUndo:undoManager];

  // No undo has happened yet
  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 0,
                 @"The fake model controller should not have performed an undo action yet");

  // The coalescing is still happening, but by triggering undo it is flushed and registered as an undo
  [undoManager undo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 1,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:0.],
                        @"Port should have gone back to the original value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:0.],
                        @"Port should have gone back to the original value");

  // Redo, which should go directly back to value 2.0 (the value 1.0 was coalesced and shouldn't show up again)
  [undoManager redo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 2,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:2.],
                        @"Port should have gone back to the last set value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:3.],
                        @"Port should have gone back to the last set value");
}

- (void)testCoalescedPortImplicitGroupWithPortComponent
{
  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent = YES; // Implicit undo group will be created
  auto initialValue = [DEValue valueWithFloatVec2:{0., 0.}];
  auto fakeModelController = [[FakeModelController alloc] initWithPortValues:@{@1001 : initialValue}];
  undoManager.coalescedEditDelegate = fakeModelController;

  // Set value on port component 0
  [fakeModelController setValue:[DEValue valueWithFloatVec2:{1., 0.}]
                        forPort:1001
                andRegisterUndo:undoManager
           editingPortComponent:0];
  [undoManager registerCoalescedUndoWhenSomethingNewChanges];

  // Set another value on port component 0
  auto valueAfterFirstCoalescing = [DEValue valueWithFloatVec2:{2., 0.}];
  [fakeModelController setValue:valueAfterFirstCoalescing
                        forPort:1001
                andRegisterUndo:undoManager
           editingPortComponent:0];
  [undoManager registerCoalescedUndoWhenSomethingNewChanges];

  // Set value on another port component 1
  auto finalValue = [DEValue valueWithFloatVec2:{2., 1.}];
  [fakeModelController setValue:finalValue forPort:1001 andRegisterUndo:undoManager editingPortComponent:1];
  [undoManager registerCoalescedUndoWhenSomethingNewChanges];

  // No undo has happened yet
  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 0,
                 @"The fake model controller should not have performed an undo action yet");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001], finalValue, @"Port should be set to final value");

  // The second coalescing is still happening, but by triggering undo it is flushed and registered as an undo
  [undoManager undo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 1,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        valueAfterFirstCoalescing,
                        @"Port should have gone back to the value after first coalescing");

  // Another undo should take us back to the beginning
  [undoManager undo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 2,
                 @"The fake model controller should have performed another undo action");
  XCTAssertEqualObjects(
    [fakeModelController valueForPortID:1001], initialValue, @"Port should have gone back to the original value");

  // Redo, should go back to value after first coalescing
  [undoManager redo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 3,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        valueAfterFirstCoalescing,
                        @"Port should have gone back to the last set value");

  // Redo, should go back to final value
  [undoManager redo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 4,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects(
    [fakeModelController valueForPortID:1001], finalValue, @"Port should have gone back to the last set value");
}

- (void)testCoalescedPortImplicitGroupWithTargetAction
{
  DEUndoManager *undoManager = [DEUndoManager new];
  FakeModelController *fakeModelController = [[FakeModelController alloc] initWithPortValues:@{
    @1001 : [DEValue valueWithFloat:1.],
    @2001 : [DEValue valueWithFloat:2.],
  }];
  undoManager.coalescedEditDelegate = fakeModelController;

  undoManager.groupsByEvent = YES; // Implicit undo group will be created
  // We trigger the implicit undo group by creating and closing an undo group. The implicit runloop-based one will still be open. This is a
  // little hacky, but the closest we can get to simulating the production behavior in this test method.
  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierPatchDragging];
  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierPatchDragging];

  // Set coalesced values
  [fakeModelController setValue:[DEValue valueWithFloat:4.] forPort:1001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:5.] forPort:1001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:6.] forPort:2001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:7.] forPort:2001 andRegisterUndo:undoManager];

  // Registering a different non-coalesced undo implicitly stops the coalescing of the ports
  XCTAssertEqual(fakeModelController.tag, 0, @"The tag should start out at 0");
  [fakeModelController setTag:10 andRegisterUndo:undoManager];

  // More coalesced values, which should be in a new coalesced action
  [fakeModelController setValue:[DEValue valueWithFloat:8.] forPort:1001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:9.] forPort:1001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:10.] forPort:2001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:11.] forPort:2001 andRegisterUndo:undoManager];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 0,
                 @"The fake model controller should not have performed an undo action yet");

  [undoManager undo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 2,
                 @"The edit delegate should have performed two coalesced actions since the last time");

  // Should have gone all the way back before the two coalesced sets
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:1.],
                        @"Port should have gone back to the last set value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:2.],
                        @"Port should have gone back to the last set value");
  XCTAssertEqual(fakeModelController.tag, 0, @"The tag should have undone back to initial value");

  // This just undoes the tag set
  [undoManager redo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 4,
                 @"The edit delegate should have performed two coalesced actions since the last time");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:9.],
                        @"Port should have gone back to the last set value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:11.],
                        @"Port should have gone back to the last set value");
  XCTAssertEqual(fakeModelController.tag, 10, @"The tag should have undone back to the set value");
}

- (void)testCoalescedPortExplicitGroup
{
  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent =
    NO; // Turn off auto-creating a group so we can control them explicitly. Otherwise, all adjacent groups are wrapped in another implicit group
  FakeModelController *fakeModelController = [[FakeModelController alloc] initWithPortValues:@{
    @1001 : [DEValue valueWithFloat:1.],
    @2001 : [DEValue valueWithFloat:2.],
  }];
  undoManager.coalescedEditDelegate = fakeModelController;

  /*** First undo group ***/

  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];

  // Set value on coalesced port
  [fakeModelController setValue:[DEValue valueWithFloat:3.] forPort:1001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:4.] forPort:1001 andRegisterUndo:undoManager];

  // One value on another port
  [fakeModelController setValue:[DEValue valueWithFloat:5.] forPort:2001 andRegisterUndo:undoManager];

  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 0,
                 @"The fake model controller should not have performed an undo action yet");

  /*** Second undo group ***/

  // Do another group on the same ports
  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];

  [fakeModelController setValue:[DEValue valueWithFloat:6.] forPort:1001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:7.] forPort:1001 andRegisterUndo:undoManager];

  [fakeModelController setValue:[DEValue valueWithFloat:8.] forPort:2001 andRegisterUndo:undoManager];
  [fakeModelController setValue:[DEValue valueWithFloat:9.] forPort:2001 andRegisterUndo:undoManager];

  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];

  // No undo has happened yet
  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 0,
                 @"The fake model controller should not have performed an undo action yet");

  [undoManager undo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 1,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:4.],
                        @"Port should have gone back to the value in the first undo group");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:5.],
                        @"Port should have gone back to the value in the first undo group");

  [undoManager undo];

  XCTAssertEqual(fakeModelController.coalescedUndoesPerformedCount,
                 2,
                 @"The fake model controller should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:1.],
                        @"Port should have gone back to the original value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:2.],
                        @"Port should have gone back to the original value");

  // Redo, which should replay the first undo group
  [undoManager redo];

  XCTAssertEqual(
    fakeModelController.coalescedUndoesPerformedCount, 3, @"The edit delegate should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:4.],
                        @"Port should have gone back to first undo group value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:5.],
                        @"Port should have gone back to first undo group value");

  // Redo, which should replay the first undo group
  [undoManager redo];

  XCTAssertEqual(
    fakeModelController.coalescedUndoesPerformedCount, 4, @"The edit delegate should have performed an undo action");
  XCTAssertEqualObjects([fakeModelController valueForPortID:1001],
                        [DEValue valueWithFloat:7.],
                        @"Port should have gone back to second undo group value");
  XCTAssertEqualObjects([fakeModelController valueForPortID:2001],
                        [DEValue valueWithFloat:9.],
                        @"Port should have gone back to second undo group value");
}

#pragma mark - Undo Groups

- (void)testBasicUndoGroup
{
  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent = NO; // Turn off auto-creating a group around events for easier testing.

  XCTAssertEqual(0, undoManager.groupingLevel, @"Should have no undo groups open to begin with.");

  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierInsertInsertionModel];
  XCTAssertEqual(1, undoManager.groupingLevel, @"Should have one undo group open after begin.");

  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierInsertInsertionModel];
  XCTAssertEqual(0, undoManager.groupingLevel, @"Should have no undo group opens after end.");
}

- (void)testNestedUndoGroup
{
  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent = NO; // Turn off auto-creating a group around events for easier testing.

  XCTAssertEqual(0, undoManager.groupingLevel, @"Should have no undo groups open to begin with.");

  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierInsertInsertionModel];
  XCTAssertEqual(1, undoManager.groupingLevel, @"Should have one undo group open after begin.");

  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];
  XCTAssertEqual(2, undoManager.groupingLevel, @"Should have two undo group open after begin.");

  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];
  XCTAssertEqual(1, undoManager.groupingLevel, @"Should have one undo group opens after end.");

  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierInsertInsertionModel];
  XCTAssertEqual(0, undoManager.groupingLevel, @"Should have no undo group opens after end.");
}

- (void)testUnbalancedUndoGroup
{
  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent = NO; // Turn off auto-creating a group around events for easier testing.

  XCTAssertEqual(0, undoManager.groupingLevel, @"Should have no undo groups open to begin with.");

  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];
  XCTAssertEqual(1, undoManager.groupingLevel, @"Should have one undo group open after begin.");

  // Wrong, but should still close out.
  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierInsertInsertionModel];
  XCTAssertEqual(0, undoManager.groupingLevel, @"Wrong, but should close it out to avoid leaving it open.");

  // Was already closed out, so shouldn't crash at least!
  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierScrubbing];
  XCTAssertEqual(0, undoManager.groupingLevel, @"Wrong, but should close it out to avoid leaving it open.");
}

@end
