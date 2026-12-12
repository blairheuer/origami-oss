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

#import <vector>

#import <XCTest/XCTest.h>

#import <EditorLib/DEInsertionModel+BindingMutations.h>
#import <EditorLib/DEInsertionModel+LayerGroupingMutations.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

@interface DELayer_LayerGroupingTests : XCTestCase
@end

@implementation DELayer_LayerGroupingTests

- (DEPatchInstance *)groupModelForGroupedLayerIdentifier:(DEIdentifier)groupedLayer
                                          insertionModel:(DEInsertionModel *)groupModel
{
  DELayer *afterGroupHierarchy = [groupModel.patch.layerHierarchy find:groupedLayer];
  DELayer *parentGroup =
    [groupModel.patch.layerHierarchy findParentOfLayerWithIdentifier:afterGroupHierarchy.identifier];
  return [groupModel.patch findPatchWithIdentifier:parentGroup.identifier];
}

- (void)groupPatches:(NSArray<NSNumber *> *)patches
   onTestComposition:(DTComposition &)composition
             andTest:(void (^)(DEInsertionModel *model,
                               DEPatchInstance *groupModel,
                               NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                               NSDictionary<NSNumber *, DEValue *> *portValues))tests
{
  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEInsertionModel *groupingModel = [testEditor.editor currentContainerInsertionModel];
  groupingModel = [groupingModel groupLayers:patches
                                      device:testEditor.modelController.device
                                patchLibrary:testEditor.patchLibrary
                             graphPortValues:testEditor.editor.modelController.portValuesManager.portValues
                               bindingsState:testEditor.bindingsState
                           rendererInspector:testEditor.rendererInspector
                              fitToContainer:NO
                           skipRepositioning:NO
                                enableLayout:NO
                                  mainLookup:nil];

  // Find the group model
  DEPatchInstance *groupPatchInstance =
    [self groupModelForGroupedLayerIdentifier:[patches.firstObject deIdentifierValue] insertionModel:groupingModel];
  XCTAssertNotNil(groupPatchInstance);

  NSMutableDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier = [NSMutableDictionary dictionary];
  for (NSNumber *boxedIdentifier in patches) {
    DEPatchInstance *layerAfterGrouping =
      [groupingModel.patch findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull instance) {
        return instance.identifier == boxedIdentifier.deIdentifierValue;
      }];
    XCTAssertNotNil(layerAfterGrouping);
    groupedLayersByIdentifier[@(layerAfterGrouping.identifier)] = layerAfterGrouping;
  }
  tests(groupingModel, groupPatchInstance, groupedLayersByIdentifier, groupingModel.values);
}

#pragma mark - Assert Helpers

- (void)assertPortTag:(DEIdentifier)tag
              onPatch:(DEIdentifier)patch
               inRoot:(DEPatchContainer *)root
             hasValue:(DEValue *)value
             inValues:(NSDictionary<NSNumber *, DEValue *> *)values
{
  DEPatchInstance *model = [root findPatchWithIdentifier:patch];
  XCTAssertNotNil(model);
  DEPortModel *portModel = [model findInputPortWithTag:tag];
  XCTAssertNotNil(portModel);
  DEValue *portValue = values[@(portModel.identifier)] ?: portModel.defaultValue;
  XCTAssertTrue([portValue isEqualToDEValue:value], @"portValue %@ is not equal to value %@", portValue, value);
}

- (void)assertPortTag:(DEIdentifier)tag
              onPatch:(DEIdentifier)patch
               inRoot:(DEPatchContainer *)root
              hasSize:(CGSize)size
             inValues:(NSDictionary<NSNumber *, DEValue *> *)values
{
  using namespace diamond::engine;
  DEValue *dimension = [DEValue valueWithDimensionVec2:DimensionVec2Make({size.width, size.height})];
  [self assertPortTag:tag onPatch:patch inRoot:root hasValue:dimension inValues:values];
}

- (void)assertPortTag:(DEIdentifier)tag
              onPatch:(DEIdentifier)patch
               inRoot:(DEPatchContainer *)root
          hasPosition:(CGPoint)position
             inValues:(NSDictionary<NSNumber *, DEValue *> *)values
{
  [self assertPortTag:tag
              onPatch:patch
               inRoot:root
             hasValue:[DEValue valueWithFloatVec3:{position.x, position.y, 0}]
             inValues:values];
}

#pragma mark - Actual Tests

- (void)testGroupingSingleLayer
{
  DTComposition c = DTComposition().child(DTRectangle(1000).position(DTAbsolute(-100, -100)).size(DTSize(150, 150)));

  [self groupPatches:@[ @1000 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Assert expected values
                [self assertPortTag:DELayerPortTag::Size
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                            hasSize: {150, 150}
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:1000
                             inRoot:model.patch
                        hasPosition:CGPointZero
                           inValues:portValues];
              }];
}

- (void)testGroupingTwoLayersWithTheSameParent
{
  DTComposition c = DTComposition()
                      .child(DTRectangle(1000).anchor({0.5, 0.5}).size(DTSize(150, 150)))
                      .child(DTRectangle(2000).position(DTAbsolute(150, 0)).anchor({0.5, 0.5}).size(DTSize(150, 150)));

  [self groupPatches:@[ @1000, @2000 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Assert expected values
                [self assertPortTag:DELayerPortTag::Size
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                            hasSize: {300, 150}
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:1000
                             inRoot:model.patch
                        hasPosition:CGPointMake(-75, 0)
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:2000
                             inRoot:model.patch
                        hasPosition:CGPointMake(75, 0)
                           inValues:portValues];
              }];
}

- (void)testGroupingTwoLayersWithTheSameParentAndDifferentAnchorPoints
{
  DTComposition c = DTComposition()
                      .child(DTRectangle(1000).anchor({0.5, 0.5}).size(DTSize(150, 150)))
                      .child(DTRectangle(2000).position(DTAbsolute(150, 0)).anchor({0, 0.5}).size(DTSize(150, 150)));

  [self groupPatches:@[ @1000, @2000 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Assert expected values
                [self assertPortTag:DELayerPortTag::Size
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                            hasSize: {187.5, 150}
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:1000
                             inRoot:model.patch
                        hasPosition:CGPointMake(-18.75, 0)
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:2000
                             inRoot:model.patch
                        hasPosition:CGPointMake(37.5, 0)
                           inValues:portValues];
              }];
}

- (void)testGroupingTwoLayersWithDifferentAncestors
{
  DTComposition c =
    DTComposition()
      .child(DTGroup()
               .child(DTRectangle(1000).position(DTAbsolute(0, -150)).anchor({0.5, 0.5}).size(DTSize(150, 150)))
               .anchor({0.5, 0.5})
               .size(DTSize(375, 667)))
      .child(DTGroup()
               .child(DTRectangle(2000).position(DTAbsolute(0, 150)).anchor({0.5, 0.5}).size(DTSize(150, 150)))
               .anchor({0.5, 0.5})
               .size(DTSize(375, 667)));

  [self groupPatches:@[ @1000, @2000 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Assert expected values
                [self assertPortTag:DELayerPortTag::Size
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                            hasSize: {150, 450}
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:1000
                             inRoot:model.patch
                        hasPosition:CGPointMake(0, -150)
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:2000
                             inRoot:model.patch
                        hasPosition:CGPointMake(0, 150)
                           inValues:portValues];
              }];
}

- (void)testGroupingTwoLayersWithDifferentAncestorsAndSizes
{
  DTComposition c =
    DTComposition()
      .child(DTGroup()
               .child(DTRectangle(1000).anchor({0.5, 0.5}).size(DTSize(150, 150)))
               .anchor({0.5, 0.5})
               .size(DTSize(375, 200)))
      .child(DTGroup().child(DTRectangle(2000).size(DTSize(150, 150))).anchor({0, 0.5}).size(DTSize(200, 667)));

  [self groupPatches:@[ @1000, @2000 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Assert expected values
                [self assertPortTag:DELayerPortTag::Size
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                            hasSize: {262.5, 408.5}
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:1000
                             inRoot:model.patch
                        hasPosition:CGPointMake(56.25, 129.25)
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:2000
                             inRoot:model.patch
                        hasPosition:CGPointZero
                           inValues:portValues];
              }];
}

- (void)testGroupingLayerWithBinding
{
  DTComposition c =
    DTComposition()
      .child(DTRectangle(1000).anchor({0.5, 0.5}).size(DTSize(150, 150)))
      .child(DTSplitter(Type::VEC3, "", 3030).input(Value(diamond::engine::FloatVec3 {-100.0, -100.0, 0.0})))
      .connect({.from = {.patch = 3030, .tag = DESplitterPortTagResult}, .to = {.patch = 1000, .port = "Position"}});

  [self groupPatches:@[ @1000 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Make sure we added a + patch for the binding offset
                DEPatchInstance *addPatch = [model.patch.patchGraph.patches
                  de_firstObjectPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
                    return [obj.prototype isEqualToString:DEPatchPrototypeAdd];
                  }];
                XCTAssertNotNil(addPatch);

                // Make sure the second input has the correct offset value
                DEPortModel *secondInput = addPatch.inputs.lastObject;
                XCTAssertNotNil(secondInput);
                DEValue *value = model.values[@(secondInput.identifier)];
                XCTAssertNotNil(value);
                XCTAssertTrue(value.floatVec3Value.x == 100, @"Expected X offset to be 100");
                XCTAssertTrue(value.floatVec3Value.y == 100, @"Expected Y offset to be 100");
                XCTAssertTrue(value.floatVec3Value.z == 0, @"Expected No Z Offset");
              }];
}

- (void)testGroupingLayersWithGrowConvertsToFixedSize
{
  DTComposition c = DTComposition(1000).child(
    DTGroup(101)
      .position(DTAbsolute(0, 0))
      .size(DTSize(300, 300)) // Default
      .layout({.enable = true})
      .child(DTRectangle(1).position(DTAbsolute(0, 0)).size(DTSize(DTGrow(300), DTGrow(300))).anchor({0.5, 0.5})));

  [self groupPatches:@[ @1 ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                DEPatchInstance *rectangle = groupedLayersByIdentifier[@1];
                XCTAssertNotNil(rectangle, @"Expected to find the rectangle being grouped");
                DEPortModel *sizePort = [rectangle findInputPortWithTag:DELayerPortTag::Size];
                XCTAssertNotNil(sizePort, @"Expected to find a size port for this layer");
                XCTAssertEqual(sizePort.typeInfo.type,
                               DEValueType::DIMENSION_VEC2,
                               @"Expected this port to have a dimension vec2 type");
                DEValue *sizeValue = portValues[@(sizePort.identifier)];
                XCTAssertNotNil(sizeValue, @"Expected to have a size value set after grouping");
                XCTAssertFalse(sizeValue.dimensionVec2Value.x.type == DimensionType::GROW,
                               @"Didn't expect the X dimension to be GROW after grouping");
                XCTAssertFalse(sizeValue.dimensionVec2Value.y.type == DimensionType::GROW,
                               @"Didn't expect the Y dimension to be GROW after grouping");
              }];
}

- (void)testGroupingLayersMaintainingVisualPosition
{
  const DEIdentifier LayerA = DEIdentifierCreate();
  const DEIdentifier LayerB = DEIdentifierCreate();
  const DEIdentifier LayerC = DEIdentifierCreate();
  const DEIdentifier LayerD = DEIdentifierCreate();

  DTComposition c = DTComposition().child(
    DTScreen().child(DTGroup()
                       .position(DTAbsolute(158.00, 103.00))
                       .size(DTSize(710.00, 544.00))
                       .child(DTGroup(LayerA).position(DTAbsolute(521.00, 373.00)).size(DTSize(97.00, 104.00)))
                       .child(DTRectangle(LayerB).position(DTAbsolute(303.00, 384.00)).size(DTSize(103.00, 93.00)))
                       .child(DTGroup(LayerC).position(DTAbsolute(381.00, 147.00)).size(DTSize(160.00, 152.00)))
                       .child(DTRectangle(LayerD).position(DTAbsolute(122.00, 230.00)).size(DTSize(145.00, 137.00)))));

  [self groupPatches:@[ @(LayerA), @(LayerB), @(LayerC), @(LayerD) ]
    onTestComposition:c
              andTest:^(DEInsertionModel *model,
                        DEPatchInstance *groupModel,
                        NSDictionary<NSNumber *, DEPatchInstance *> *groupedLayersByIdentifier,
                        NSDictionary<NSNumber *, DEValue *> *portValues) {
                // Assert expected values
                [self assertPortTag:DELayerPortTag::Position
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                        hasPosition:CGPointMake(122., 147.)
                           inValues:portValues];
                [self assertPortTag:DELayerPortTag::Size
                            onPatch:groupModel.identifier
                             inRoot:model.patch
                            hasSize: {496, 330}
                           inValues:portValues];
              }];
}

@end
