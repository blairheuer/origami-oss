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
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorMCP/DEMCPContainerReader.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPCommentTests : DERealBuiltinTestCase
@end

@implementation DEMCPCommentTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTSplitter(Type::FLOAT, "Size", 2100))
                      .child(DTSplitter(Type::FLOAT, "Far", 2200))
                      .child(DTRectangle(4100));
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;

  // Placed as the patch editor would have placed them (grid columns and rows).
  NSDictionary<NSNumber *, NSValue *> *const positions = @{
    @2000 : [NSValue valueWithPoint:NSMakePoint(0, 0)],
    @2100 : [NSValue valueWithPoint:NSMakePoint(20, 0)],
    @2200 : [NSValue valueWithPoint:NSMakePoint(200, 200)],
  };
  DEPatchContainer *const root = _modelController.composition.root;
  NSArray<DEPatchInstance *> *const placed = [root.patchGraph.patches map:^id(DEPatchInstance *patch) {
    NSValue *const position = positions[@(patch.identifier)];
    return position ? [patch modelWithPosition:position.pointValue] : patch;
  }];
  XCTAssertTrue([_testEditor.editor
    insertInsertionModel:[[_testEditor.editor rootInsertionModel]
                           insertionModelWithPatch:[root
                                                     modelWithPatchGraph:[root.patchGraph modelWithPatches:placed]]]]);
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{@"revision" : @(_modelController.revision), @"operations" : operations}
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  return answer;
}

/// The comments as read shows them, by id.
- (NSDictionary<NSString *, NSDictionary<NSString *, id> *> *)_readComments
{
  DERoot *const root = _modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [_modelController compactIdentifierRegistryForContainer:root];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[_modelController compactIdentifierRegistryForResources]
                                          resourceManager:_modelController.resourceManager];
  NSArray<NSDictionary<NSString *, id> *> *const comments =
    [[DEMCPContainerReader alloc] initWithContainer:root
                                   staticPortValues:_modelController.portValuesManager.staticPortValues
                                 identifierRegistry:registry
                                       valueEncoder:encoder
                                  commentMembership:[_modelController commentMembershipForContainer:root]
                               typeVarianceResolver:nil]
      .comments;
  return [comments indexBy:^id<NSCopying>(NSDictionary<NSString *, id> *comment) {
    return comment[@"id"];
  }];
}

- (void)test_comment_framesThePatches_andNestsAroundComments
{
  NSString *const speed = [self _idOf:2000];
  NSString *const size = [self _idOf:2100];
  NSString *const far = [self _idOf:2200];
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"comment", @"as" : @"inputs", @"contains" : @[ speed, size ], @"title" : @"Inputs", @"color" : @"Red"},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSString *const inputs = DESafeString(result[@"created"][@"inputs"]) ?: @"";
  NSDictionary<NSString *, id> *const comment = [self _readComments][inputs];
  XCTAssertEqualObjects(comment[@"title"], @"Inputs");
  XCTAssertEqualObjects([NSSet setWithArray:DESafeArray(comment[@"contains"]) ?: @[]],
                        ([NSSet setWithArray:@[ speed, size ]]));
  XCTAssertEqualObjects(comment[@"color"], @"Red", @"%@", comment);

  NSDictionary<NSString *, id> *const outer = [self _edit:@[
    @{@"op" : @"comment", @"as" : @"all", @"contains" : @[ inputs, far ]},
    @{@"op" : @"rename", @"id" : inputs, @"name" : @"Knobs"},
  ]];
  XCTAssertNil(outer[@"error"], @"%@", outer);
  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *const comments = [self _readComments];
  NSString *const all = DESafeString(outer[@"created"][@"all"]) ?: @"";
  XCTAssertEqualObjects([NSSet setWithArray:DESafeArray(comments[all][@"contains"]) ?: @[]],
                        ([NSSet setWithArray:@[ inputs, far ]]));
  XCTAssertEqualObjects([NSSet setWithArray:DESafeArray(comments[inputs][@"contains"]) ?: @[]],
                        ([NSSet setWithArray:@[ speed, size ]]),
                        @"still holds its own");
  XCTAssertEqualObjects(comments[inputs][@"title"], @"Knobs");

  [_modelController.undoManager undo];
  XCTAssertNil([self _readComments][all]);
}

- (void)test_comment_needsPlacedPatches
{
  NSDictionary<NSString *, id> *const unplaced = [self _edit:@[
    @{@"op" : @"add", @"as" : @"pop", @"prototype" : @"builtin.bouncy"},
    @{@"op" : @"comment", @"contains" : @[ @"$pop" ]},
  ]];
  XCTAssertTrue([DESafeString(unplaced[@"error"]) containsString:@"no place in the patch graph yet"], @"%@", unplaced);
  NSDictionary<NSString *, id> *const layer =
    [self _edit:@[ @{@"op" : @"comment", @"contains" : @[ [self _idOf:4100] ]} ]];
  XCTAssertTrue([DESafeString(layer[@"error"]) containsString:@"comments go around patches"], @"%@", layer);
  XCTAssertTrue([DESafeString([self _edit:@[ @{@"op" : @"comment"} ]][@"error"]) containsString:@"needs `contains`"]);
  XCTAssertEqual([self _readComments].count, 0u);
}

@end

NS_ASSUME_NONNULL_END
