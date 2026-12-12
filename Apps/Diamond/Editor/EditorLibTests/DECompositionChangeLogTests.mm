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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorLib/DECompositionChangeLog+Private.h>
#import <Model/DEComposition.h>
#import <Model/DEValue.h>

@interface DECompositionChangeLogTests : XCTestCase
@end

@implementation DECompositionChangeLogTests {
  DEComposition *_compositionA;
  DEComposition *_compositionB;
}

- (void)setUp
{
  [super setUp];
  // The log never looks inside a composition, it only keeps it.
  _compositionA = OCMClassMock([DEComposition class]);
  _compositionB = OCMClassMock([DEComposition class]);
}

- (void)_recordValueChangeInLog:(DECompositionChangeLog *)log
                    composition:(DEComposition *)composition
                         portID:(NSUInteger)portID
                    valueBefore:(DEValue *)valueBefore
{
  [log recordChangeWithCompositionBefore:composition
                      compositionChanged:NO
                        portValuesBefore:@{@(portID) : valueBefore}
                 portsWithoutValueBefore:[NSSet set]];
}

- (void)test_recordingChanges_increasesTheRevisionByOne_andKeepsTheStateFromBefore
{
  auto *const log = [[DECompositionChangeLog alloc] initWithCapacity:128];
  XCTAssertEqual(log.revision, 0);
  XCTAssertTrue([log coversRevision:0]);
  XCTAssertFalse([log coversRevision:1]);

  [log recordChangeWithCompositionBefore:_compositionA
                      compositionChanged:YES
                        portValuesBefore:@{@1 : [DEValue valueWithFloat:1]}
                 portsWithoutValueBefore:[NSSet setWithObject:@2]];

  XCTAssertEqual(log.revision, 1);
  XCTAssertEqual(log.changes.count, 1);
  DECompositionChange *const change = log.changes.firstObject;
  XCTAssertEqual(change.fromRevision, 0);
  XCTAssertEqual(change.toRevision, 1);
  XCTAssertEqual(change.compositionBefore, _compositionA);
  XCTAssertTrue(change.compositionChanged);
  XCTAssertEqualObjects(change.portValuesBefore, @{@1 : [DEValue valueWithFloat:1]});
  XCTAssertEqualObjects(change.portsWithoutValueBefore, [NSSet setWithObject:@2]);
  XCTAssertEqualObjects(change.changedPortIDs, ([NSSet setWithObjects:@1, @2, nil]));
}

- (void)test_consecutiveChangesToTheSamePort_areMerged_keepingTheStateFromBeforeTheFirst
{
  auto *const log = [[DECompositionChangeLog alloc] initWithCapacity:128];

  [self _recordValueChangeInLog:log composition:_compositionA portID:1 valueBefore:[DEValue valueWithFloat:10]];
  [self _recordValueChangeInLog:log composition:_compositionB portID:1 valueBefore:[DEValue valueWithFloat:11]];
  [self _recordValueChangeInLog:log composition:_compositionB portID:1 valueBefore:[DEValue valueWithFloat:5]];

  XCTAssertEqual(log.revision, 3);
  XCTAssertEqual(log.changes.count, 1);
  DECompositionChange *const change = log.changes.firstObject;
  XCTAssertEqual(change.fromRevision, 0);
  XCTAssertEqual(change.toRevision, 3);
  XCTAssertEqual(change.compositionBefore, _compositionA);
  XCTAssertEqualObjects(change.portValuesBefore, @{@1 : [DEValue valueWithFloat:10]});
}

- (void)test_changesToOtherPorts_orToTheComposition_areNotMerged
{
  auto *const log = [[DECompositionChangeLog alloc] initWithCapacity:128];

  [self _recordValueChangeInLog:log composition:_compositionA portID:1 valueBefore:[DEValue valueWithFloat:1]];
  [self _recordValueChangeInLog:log composition:_compositionA portID:2 valueBefore:[DEValue valueWithFloat:2]];
  [log recordChangeWithCompositionBefore:_compositionA
                      compositionChanged:YES
                        portValuesBefore:@{@2 : [DEValue valueWithFloat:3]}
                 portsWithoutValueBefore:[NSSet set]];
  [self _recordValueChangeInLog:log composition:_compositionB portID:2 valueBefore:[DEValue valueWithFloat:4]];

  XCTAssertEqual(log.revision, 4);
  XCTAssertEqual(log.changes.count, 4);
}

- (void)test_whenFull_theOldestChangesAreDropped_andTheirRevisionsAreNoLongerCovered
{
  auto *const log = [[DECompositionChangeLog alloc] initWithCapacity:3];

  for (NSUInteger portID = 1; portID <= 5; portID++) {
    [self _recordValueChangeInLog:log composition:_compositionA portID:portID valueBefore:[DEValue valueWithFloat:1]];
  }

  XCTAssertEqual(log.revision, 5);
  XCTAssertEqual(log.changes.count, 3);
  XCTAssertEqual(log.changes.firstObject.fromRevision, 2);
  XCTAssertFalse([log coversRevision:1]);
  XCTAssertTrue([log coversRevision:2]);
  XCTAssertTrue([log coversRevision:5]);
  XCTAssertFalse([log coversRevision:6]);
}

@end
