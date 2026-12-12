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
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPGroupTests : DERealBuiltinTestCase
@end

@implementation DEMCPGroupTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  // As DELayer+LayerGroupingTests' testGroupingTwoLayersWithTheSameParent.
  DTComposition c = DTComposition()
                      .child(DTRectangle(1000).anchor({0.5, 0.5}).size(DTSize(150, 150)))
                      .child(DTRectangle(2000).position(DTAbsolute(150, 0)).anchor({0.5, 0.5}).size(DTSize(150, 150)));
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
                        measuringCanvas:(BOOL)measuringCanvas
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [_testEditor evaluateAndWaitEditorUpdate:self];
  [DEMCPEditTool editWithArguments:@{@"revision" : @(_modelController.revision), @"operations" : operations}
                   modelController:_modelController
                   canvasInspector:measuringCanvas ? _testEditor.rendererInspector : nil
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  return answer;
}

/// The top-level layers as read shows them, front to back.
- (NSArray<NSDictionary<NSString *, id> *> *)_readLayers
{
  DERoot *const root = _modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [_modelController compactIdentifierRegistryForContainer:root];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[_modelController compactIdentifierRegistryForResources]
                                          resourceManager:_modelController.resourceManager];
  return [[DEMCPContainerReader alloc] initWithContainer:root
                                        staticPortValues:_modelController.portValuesManager.staticPortValues
                                      identifierRegistry:registry
                                            valueEncoder:encoder
                                       commentMembership:[_modelController commentMembershipForContainer:root]
                                    typeVarianceResolver:nil]
    .layers;
}

- (void)test_groupLayers_keepsHowTheyLook_andUngroupLayersRestoresIt
{
  NSString *const left = [self _idOf:1000];
  NSString *const right = [self _idOf:2000];
  NSDictionary<NSString *, id> *const grouped = [self _edit:@[
    @{@"op" : @"groupLayers", @"ids" : @[ left, right ], @"as" : @"pair", @"name" : @"Pair"},
  ]
                                            measuringCanvas:YES];
  XCTAssertNil(grouped[@"error"], @"%@", grouped);
  NSArray<NSDictionary<NSString *, id> *> *const layers = [self _readLayers];
  XCTAssertEqual(layers.count, 1u, @"%@", layers);
  NSDictionary<NSString *, id> *const group = layers.firstObject;
  XCTAssertEqualObjects(group[@"id"], grouped[@"created"][@"pair"]);
  XCTAssertEqualObjects(group[@"name"], @"Pair");
  XCTAssertEqualObjects(group[@"inputs"][@"Size"], (@{@"W" : @300, @"H" : @150}), @"%@", group);
  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *const children =
    [DESafeArray(group[@"children"]) indexBy:^id<NSCopying>(NSDictionary<NSString *, id> *child) {
      return child[@"id"];
    }];
  XCTAssertEqualObjects(children[left][@"inputs"][@"Position"][@"X"], @(-75), @"%@", children);
  XCTAssertEqualObjects(children[right][@"inputs"][@"Position"][@"X"], @75, @"%@", children);

  NSDictionary<NSString *, id> *const ungrouped =
    [self _edit:@[ @{@"op" : @"ungroupLayers", @"ids" : @[ group[@"id"] ]} ] measuringCanvas:YES];
  XCTAssertNil(ungrouped[@"error"], @"%@", ungrouped);
  NSArray<NSString *> *const topLevel = [[self _readLayers] map:^id(NSDictionary<NSString *, id> *layer) {
    return layer[@"id"];
  }];
  XCTAssertEqualObjects([NSSet setWithArray:topLevel], ([NSSet setWithArray:@[ left, right ]]));

  [_modelController.undoManager undo];
  XCTAssertEqual([self _readLayers].count, 1u, @"Undo brings the group back");
}

- (void)test_groupingWithoutTheCanvas_measuresTheRealSizes
{
  NSString *const left = [self _idOf:1000];
  NSDictionary<NSString *, NSArray<NSDictionary<NSString *, id> *> *> *const cases = @{
    @"is not a group" : @[ @{@"op" : @"ungroupLayers", @"ids" : @[ left ]} ],
    @"leave out `fit`" : @[ @{@"op" : @"groupLayers", @"ids" : @[ left ], @"fit" : @"parent", @"layout" : @YES} ],
  };
  [cases enumerateKeysAndObjectsUsingBlock:^(
           NSString *message, NSArray<NSDictionary<NSString *, id> *> *operations, BOOL *stop) {
    NSDictionary<NSString *, id> *const result = [self _edit:operations measuringCanvas:YES];
    XCTAssertTrue([DESafeString(result[@"error"]) containsString:message], @"%@: %@", message, result);
  }];

  NSDictionary<NSString *, id> *const late = [self _edit:@[
    @{@"op" : @"rename", @"id" : left, @"name" : @"Left"},
    @{@"op" : @"groupLayers", @"ids" : @[ left ], @"as" : @"g"},
  ]
                                         measuringCanvas:YES];
  XCTAssertNil(late[@"error"], @"%@", late);
  XCTAssertNil(
    late[@"notes"], @"after another change in the call the engine lays out the document as it is now: %@", late);
  XCTAssertEqualObjects(
    [self _readLayers].lastObject[@"inputs"][@"Size"], (@{@"W" : @150, @"H" : @150}), @"%@", [self _readLayers]);
  XCTAssertNil(([self _edit:@[ @{@"op" : @"ungroupLayers", @"ids" : @[ late[@"created"][@"g"] ]} ]
            measuringCanvas:YES][@"error"]));

  NSDictionary<NSString *, id> *const withoutCanvas =
    [self _edit:@[ @{@"op" : @"groupLayers", @"ids" : @[ left ], @"as" : @"g"} ] measuringCanvas:NO];
  XCTAssertNil(withoutCanvas[@"error"], @"%@", withoutCanvas);
  XCTAssertNil(withoutCanvas[@"notes"], @"%@", withoutCanvas);
  NSDictionary<NSString *, id> *const group = [[self _readLayers]
    de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *layer, NSUInteger idx, BOOL *stop) {
      return [layer[@"id"] isEqual:withoutCanvas[@"created"][@"g"]];
    }];
  XCTAssertEqualObjects(group[@"inputs"][@"Size"],
                        (@{@"W" : @150, @"H" : @150}),
                        @"without the canvas the group still fits the layer: %@",
                        group);
  NSDictionary<NSString *, id> *const ungrouped =
    [self _edit:@[ @{@"op" : @"ungroupLayers", @"ids" : @[ withoutCanvas[@"created"][@"g"] ]} ] measuringCanvas:NO];
  XCTAssertNil(ungrouped[@"error"], @"%@", ungrouped);
  XCTAssertNil(ungrouped[@"notes"], @"%@", ungrouped);
}

- (void)test_groupingLayersNothingDraws_measuresTheirRealSizes
{
  // What the Viewer measures has neither the second Screen, which it does not present, nor the disabled group's layers.
  DTComposition c =
    DTComposition()
      .child(DTScreen(4000).child(DTRectangle(4100).size(DTSize(300, 300))))
      .child(DTScreen(5000).child(DTGroup(5200)
                                    .input("Enable", false)
                                    .size(DTSize(300, 300))
                                    .child(DTRectangle(5100).position(DTAbsolute(40, 60)).size(DTSize(100, 100)))
                                    .child(DTGroup(5300)
                                             .layout({.enable = true})
                                             .size(DTSize(DTAuto(0), DTAuto(0)))
                                             .child(DTRectangle(5310).size(DTSize(80, 40)))
                                             .child(DTRectangle(5320).size(DTSize(60, 40))))));
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;

  NSDictionary<NSString *, id> *const grouped = [self _edit:@[
    @{@"op" : @"groupLayers", @"ids" : @[ [self _idOf:5100] ], @"as" : @"fixed"},
    @{@"op" : @"groupLayers", @"ids" : @[ [self _idOf:5300] ], @"as" : @"auto"},
  ]
                                            measuringCanvas:YES];
  XCTAssertNil(grouped[@"error"], @"%@", grouped);
  XCTAssertNil(grouped[@"notes"], @"%@", grouped);
  NSDictionary<NSString *, id> *const screen = [[self _readLayers]
    de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *layer, NSUInteger idx, BOOL *stop) {
      return [layer[@"id"] isEqual:[self _idOf:5000]];
    }];
  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *const children =
    [DESafeArray(DESafeArray(screen[@"children"]).firstObject[@"children"])
      indexBy:^id<NSCopying>(NSDictionary<NSString *, id> *child) {
        return child[@"id"];
      }];
  XCTAssertEqualObjects(
    children[grouped[@"created"][@"fixed"]][@"inputs"][@"Size"], (@{@"W" : @100, @"H" : @100}), @"%@", children);
  // The Auto group's size is what the engine's layout computes from its children, never 0.
  NSDictionary<NSString *, id> *const autoSize =
    DESafeDictionary(children[grouped[@"created"][@"auto"]][@"inputs"][@"Size"]);
  XCTAssertGreaterThanOrEqual(DESafeNumber(autoSize[@"W"]).doubleValue, 80, @"%@", children);
  XCTAssertGreaterThanOrEqual(DESafeNumber(autoSize[@"H"]).doubleValue, 40, @"%@", children);
}

@end

NS_ASSUME_NONNULL_END
