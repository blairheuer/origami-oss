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

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPEditTests : XCTestCase
@end

@implementation DEMCPEditTests {
  DETestEditor *_testEditor;
  DEEditor *_editor;
  DEModelController *_modelController;
  DEComponent *_card;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
                      .child(DTPatchComponentInstance("Card", 6000))
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTSplitter(Type::FLOAT, "Size", 2100))
                      .child(DTScreen(4000).child(DTRectangle(4100)));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _editor = _testEditor.editor;
  _modelController = _editor.modelController;
  _card = _modelController.composition.documentComponents.anyObject;
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (nullable NSString *)_nameOf:(DEIdentifier)identifier
{
  return [_modelController.composition.root findPatchWithIdentifier:identifier].name;
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
{
  return [self _edit:operations revision:_modelController.revision container:@"root"];
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
                               revision:(uint64_t)revision
                              container:(NSString *)container
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{
    @"revision" : @(revision),
    @"container" : container,
    @"operations" : operations,
    @"description" : @"Tidy names"
  }
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  return answer;
}

/// What the user does in the editor: renames a patch, one undo step of their own.
- (void)_userRenames:(DEIdentifier)identifier to:(NSString *)name
{
  XCTAssertTrue([_editor insertInsertionModel:[[_editor rootInsertionModel] setName:name forPatch:identifier]]);
}

- (void)test_aCall_isOneUndoStep_namedByItsDescription
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"Velocity"},
    @{@"op" : @"delete", @"ids" : @[ [self _idOf:2100] ]},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertEqualObjects([self _nameOf:2000], @"Velocity");
  XCTAssertNil([_modelController.composition.root findPatchWithIdentifier:2100]);
  XCTAssertEqualObjects(result[@"revision"], @(_modelController.revision));
  XCTAssertNotNil(result[@"changes"][@"containers"][@"root"], @"%@", result);
  XCTAssertEqualObjects(_modelController.undoManager.undoActionName, @"Tidy names");

  [_modelController.undoManager undo];
  XCTAssertEqualObjects([self _nameOf:2000], @"Speed");
  XCTAssertNotNil([_modelController.composition.root findPatchWithIdentifier:2100]);

  [_modelController.undoManager redo];
  XCTAssertEqualObjects([self _nameOf:2000], @"Velocity");
  XCTAssertNil([_modelController.composition.root findPatchWithIdentifier:2100]);
}

- (void)test_aFailedCall_changesNothing_andLeavesTheUsersUndoAlone
{
  [self _userRenames:2100 to:@"Width"];
  const uint64_t revision = _modelController.revision;

  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"Velocity"},
    @{@"op" : @"delete", @"ids" : @[ @"zzzzz" ]},
  ]];
  XCTAssertTrue([DESafeString(result[@"error"]) hasPrefix:@"operations[1] (delete):"], @"%@", result);
  XCTAssertEqualObjects([self _nameOf:2000], @"Speed", @"the rename before the failure is undone");

  // The user's own step is still the one Undo reverts, and Redo has nothing of the call's.
  XCTAssertFalse(_modelController.undoManager.canRedo);
  [_modelController.undoManager undo];
  XCTAssertEqualObjects([self _nameOf:2100], @"Size");
  XCTAssertGreaterThanOrEqual(_modelController.revision, revision);
}

- (void)test_aCallThatChangesNothing_leavesNoUndoStep
{
  [self _userRenames:2100 to:@"Width"];
  NSDictionary<NSString *, id> *const result = [self _edit:@[ @{@"op" : @"delete", @"ids" : @[ @"zzzzz" ]} ]];
  XCTAssertNotNil(result[@"error"]);
  [_modelController.undoManager undo];
  XCTAssertEqualObjects([self _nameOf:2100], @"Size", @"the user's Undo reverts their own step");
}

- (void)test_aFailedCall_rollsBack_withTheAppsAutomaticUndoGroups
{
  // The app groups undo by event (DETestEditor turns that off); a call must still roll back before answering.
  DEUndoManager *const undoManager = _modelController.undoManager;
  undoManager.groupsByEvent = YES;
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"Velocity"},
    @{@"op" : @"delete", @"ids" : @[ @"zzzzz" ]},
  ]];
  XCTAssertNotNil(result[@"error"]);
  XCTAssertEqualObjects([self _nameOf:2000], @"Speed");
  XCTAssertTrue(undoManager.groupsByEvent, @"the setting is restored");
  XCTAssertEqual(undoManager.groupingLevel, 0);
  undoManager.groupsByEvent = NO;
}

- (void)test_aStaleCall_isRejectedOnlyWhenAContainerItTouchesChanged
{
  const uint64_t revision = _modelController.revision;
  [self _userRenames:2100 to:@"Width"];

  NSDictionary<NSString *, id> *const stale =
    [self _edit:@[ @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"Velocity"} ]
       revision:revision
      container:@"root"];
  XCTAssertNotNil(stale[@"error"]);
  XCTAssertNotNil(stale[@"changes"][@"containers"][@"root"], @"%@", stale);
  XCTAssertEqualObjects([self _nameOf:2000], @"Speed");

  // The root changed, not the component: an edit inside the component goes through.
  NSString *const inner =
    [[_modelController compactIdentifierRegistryForContainer:_card] compactStringForIdentifier:5100] ?: @"";
  NSDictionary<NSString *, id> *const inComponent =
    [self _edit:@[ @{@"op" : @"rename", @"id" : inner, @"name" : @"Inside"} ]
       revision:revision
      container:_card.prototype];
  XCTAssertNil(inComponent[@"error"], @"%@", inComponent);
  DEComponent *const card = [_modelController.composition documentComponentWithPrototype:_card.prototype];
  XCTAssertEqualObjects([card findPatchWithIdentifier:5100].name, @"Inside", @"edited without entering the component");
  XCTAssertTrue(_editor.currentContainer.isRoot);
}

- (void)test_add_createsAPatch_thatLaterOperationsReachByItsName
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"add", @"as" : @"pop", @"prototype" : @"builtin.bouncy"},
    @{@"op" : @"rename", @"id" : @"$pop", @"name" : @"Card Spring"},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSString *const shortID = DESafeString(result[@"created"][@"pop"]);
  XCTAssertNotNil(shortID, @"%@", result);
  DEPatchInstance *const added = [_modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return [[self _idOf:patch.identifier] isEqualToString:shortID];
    }];
  XCTAssertEqualObjects(added.prototype, @"builtin.bouncy");
  XCTAssertEqualObjects(added.name, @"Card Spring");
  XCTAssertTrue(added.editorData.needsAutoLayout, @"the patch editor places it when it shows the root");

  [_modelController.undoManager undo];
  XCTAssertNil([_modelController.composition.root findPatchWithIdentifier:added.identifier]);
}

- (void)test_add_refusesLayersWithoutAPlace_andUnknownPrototypes
{
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"add", @"prototype" : @"builtin.layer.rectangle"} ]][@"error"])
    containsString:@"needs `parent`"]);
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"add", @"prototype" : @"builtin.nope"} ]][@"error"])
    containsString:@"not in the patch library"]);
}

- (void)test_tidyUp_measuresThePatchEditor_firstInTheCall
{
  // The test editor has no patch editor view to measure.
  XCTAssertTrue(
    [DESafeString([self _edit:@[ @{@"op" : @"tidyUp"} ]][@"error"]) containsString:@"patch editor, which is not open"]);
  NSDictionary<NSString *, id> *const late = [self _edit:@[
    @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"Velocity"},
    @{@"op" : @"tidyUp", @"ids" : @[ [self _idOf:2000] ]},
  ]];
  XCTAssertTrue([DESafeString(late[@"error"]) containsString:@"put it first"], @"%@", late);
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"tidyUp", @"ids" : @[ [self _idOf:4100] ]} ]][@"error"])
    containsString:@"not in the patch graph"]);
  XCTAssertEqualObjects([self _nameOf:2000], @"Speed");
}

- (void)test_mistakes_areExplained_beforeAnythingChanges
{
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"paint"} ]][@"error"]) containsString:@"unknown op paint"]);
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"rename", @"id" : @"$nope", @"name" : @"X"} ]][@"error"])
    containsString:@"$nope"]);
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"X"} ]
                                 revision:_modelController.revision
                                container:@"com.example.missing"][@"error"]) containsString:@"Unknown container"]);
  XCTAssertEqualObjects([self _nameOf:2000], @"Speed");
}

@end

NS_ASSUME_NONNULL_END
