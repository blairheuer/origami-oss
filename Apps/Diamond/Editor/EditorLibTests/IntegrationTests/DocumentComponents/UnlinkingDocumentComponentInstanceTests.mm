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

#import <EditorLib/DEEditor+Mutations.h>
#import <EditorLib/DEInsertionModel+Unlinking.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/types.h>

using namespace diamond::engine;

@interface DEValue (FixedSizeInitializer)

+ (instancetype)valueWithFixedWidth:(CGFloat)width height:(CGFloat)height;

@end

@implementation DEValue (FixedSizeInitializer)

+ (instancetype)valueWithFixedWidth:(CGFloat)width height:(CGFloat)height
{
  diamond::engine::Dimension widthD = diamond::engine::Dimension(diamond::engine::DimensionType::FIXED, width);
  diamond::engine::Dimension heightD = diamond::engine::Dimension(diamond::engine::DimensionType::FIXED, height);
  diamond::engine::DimensionVec2 dimensionVec2 = diamond::engine::DimensionVec2(widthD, heightD);
  return [DEValue valueWithDimensionVec2:dimensionVec2];
}

@end

@interface UnlinkingDocumentComponentInstanceTests : XCTestCase

@end

#define DEAssertConnectionExists(container, fromInstanceIdentifier, fromPortTag, toInstanceIdentifier, toPortTag, ...) \
  {                                                                                                                    \
    DEPatchInstance *fromInstance = [container findPatchWithIdentifier:fromInstanceIdentifier];                        \
    DEIdentifier fromPortIdentifier = [fromInstance findOutputPortWithTag:fromPortTag].identifier;                     \
    DEPatchInstance *toInstance = [container findPatchWithIdentifier:toInstanceIdentifier];                            \
    DEIdentifier toPortIdentifier = [toInstance findInputPortWithTag:toPortTag].identifier;                            \
    XCTAssertNotNil(                                                                                                   \
      fromInstance, @"%@ - Couldn't find fromInstance with id %@", @"" __VA_ARGS__, @(fromInstanceIdentifier));        \
    XCTAssertNotNil(                                                                                                   \
      toInstance, @"%@ - Couldn't find toInstance with id %@", @"" __VA_ARGS__, @(toInstanceIdentifier));              \
    DEConnectionModel *connection = [container findConnectionToInputPort:toPortIdentifier];                            \
    XCTAssertNotNil(                                                                                                   \
      connection, @"%@ - The given input port tag (id: %@) is not connected", @"" __VA_ARGS__, @(toPortIdentifier));   \
    XCTAssertEqual(fromInstanceIdentifier, connection.fromPatch);                                                      \
    XCTAssertEqual(fromPortIdentifier, connection.fromPort);                                                           \
    XCTAssertEqual(toInstanceIdentifier,                                                                               \
                   connection.toPatch,                                                                                 \
                   @"%@ - The input port is not connected to the expected patch",                                      \
                   __VA_ARGS__);                                                                                       \
    XCTAssertEqual(                                                                                                    \
      toPortIdentifier, connection.toPort, @"%@ - The input port is not connected to the expected port", __VA_ARGS__); \
  }

#define DEAssertConnectionCountEquals(expectedConnectionCount, container, fromInstanceIdentifier, fromPortTag, ...)    \
  {                                                                                                                    \
    DEPatchInstance *fromInstance = [container findPatchWithIdentifier:fromInstanceIdentifier];                        \
    DEIdentifier fromPortIdentifier = [fromInstance findOutputPortWithTag:fromPortTag].identifier;                     \
    XCTAssertNotNil(                                                                                                   \
      fromInstance, @"%@ - Couldn't find fromInstance with id %@", @"" __VA_ARGS__, @(fromInstanceIdentifier));        \
    const NSUInteger connectionCount = [container.patchGraph countConnectionsFromOutputPort:fromPortIdentifier];       \
    XCTAssertEqual(expectedConnectionCount,                                                                            \
                   connectionCount,                                                                                    \
                   @"Expected %@ connections from given output port but it has %@",                                    \
                   @(expectedConnectionCount),                                                                         \
                   @(connectionCount));                                                                                \
  }

/// Checks that all document components that have a virtual sublayer have their corresponding virtual sublayer component and that is unique for each component.
/// The algorithm is:
/// - Split document components and virtual sublayer components
/// - Search in each component a virtual sublayer instance
/// - If found make sure there's a corresponding virtual sublayer component
/// - At the end make sure the count for virtual sublayer components match what was found.
#define DEAssertDocumentComponentsWithSublayerAreUnique(composition, numVirtualSublayers)                              \
  {                                                                                                                    \
    auto *const documentComponents =                                                                                   \
      [(composition).documentComponents objectsPassingTest:^BOOL(DEComponent *_Nonnull obj, BOOL *_Nonnull stop) {     \
        return obj.isLocalComponent;                                                                                   \
      }];                                                                                                              \
    NSMutableSet<NSString *> *virtualLayerPrototypes =                                                                 \
      [[(composition).documentComponents.allObjects mapToSet:^id _Nullable(DEComponent *_Nonnull obj) {                \
        if (obj.isVirtualLayerComponent) {                                                                             \
          return obj.prototype;                                                                                        \
        }                                                                                                              \
        return nil;                                                                                                    \
      }] mutableCopy];                                                                                                 \
    NSInteger virtualSublayersCount = 0;                                                                               \
    XCTAssertEqual((numVirtualSublayers),                                                                              \
                   virtualLayerPrototypes.count,                                                                       \
                   @"The number or virtual sublayer components doesn't match the input.");                             \
    for (DEComponent * component in documentComponents) {                                                              \
      auto virtualSublayerInstance = [component findVirtualSublayer];                                                  \
      if (virtualSublayerInstance) {                                                                                   \
        auto virtualSublayerComponent =                                                                                \
          [(composition) documentComponentWithPrototype:virtualSublayerInstance.prototype];                            \
        XCTAssertNotNil(virtualSublayerComponent,                                                                      \
                        @"virtual sublayer instance was unable to find its proper main component");                    \
        [virtualLayerPrototypes removeObject:virtualSublayerInstance.prototype];                                       \
        virtualSublayersCount += 1;                                                                                    \
      }                                                                                                                \
    }                                                                                                                  \
    XCTAssertEqual(                                                                                                    \
      virtualSublayersCount,                                                                                           \
      (numVirtualSublayers),                                                                                           \
      @"The number of virtual sublayer instances doesn't match the number of virtual sublayer main components");       \
    XCTAssertEqual(0,                                                                                                  \
                   virtualLayerPrototypes.count,                                                                       \
                   @"There are virtual sublayer main components that don't have an instance associated.");             \
  }

@implementation UnlinkingDocumentComponentInstanceTests

- (void)
  test_unlinkingADocumentComponentWithInputsAndOutputs_createsANewDocumentComponentMainAndUpgradesTheInstanceAccordingly
{
  const DEIdentifier mainID = 415820;
  const DEIdentifier componentRect = 123;
  const DEIdentifier instance1 = 139334;
  const DEIdentifier instance2 = 79873;
  const DEIdentifier numberPortTag = 5001;

  DTComposition c =
    DTComposition(100)
      .mainComponent(
        DTBasicLayerComponent("MyComponent", mainID)
          .sublayer(DTRectangle(componentRect).size(DTSize(50.00, 50.00)))
          .input({.name = "Scale", .tag = DELayerPortTag::Scale, .type = Type::FLOAT}, (Value)1.0)
          .input({.name = "Number", .tag = numberPortTag, .type = Type::FLOAT}, Value(20))
          .connect({.from = {.patch = mainID, .port = "Scale"}, .to = {.patch = componentRect, .port = "Scale"}})
          .output({.name = "OnTouch", .tag = 4444, .type = Type::BOOLEAN}))
      .child(DTScreen(8685731887273549354)
               .child(DTLayerComponentInstance("MyComponent", instance1).input("Scale", 0.5))
               .child(DTLayerComponentInstance("MyComponent", instance2).input("Number", 10.0)))
      .child(DTBinding({.patch = instance2, .port = "Scale"}, 360))
      .child(DTSplitter(Type::FLOAT, "", 3333).input(Value(2.0)))
      .connect(
        {.from = {.patch = 3333, .tag = DESplitterPortTagResult}, .to = {.patch = 360, .tag = DESplitterPortTagInput}})
      .child(DTBinding({.patch = instance2, .tag = 4444}, 7777));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEModelController *modelController = testEditor.modelController;

  NSString *originalComponentPrototype = modelController.composition.documentComponents.anyObject.prototype;
  DEComponentAndValues *originalComponent =
    [modelController documentComponentAndValuesForPrototype:originalComponentPrototype];
  DEEditor *editor = testEditor.editor;

  NSUInteger componentsBeforeUnlinking = modelController.composition.documentComponents.count;
  [editor unlinkPatch:instance2 withPatchName:@"MyComponent unlinked"];
  XCTAssertEqual(1,
                 modelController.composition.documentComponents.count - componentsBeforeUnlinking,
                 @"Only one component should be unlinked.");

  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertEqual(2, modelController.composition.documentComponents.count);
  NSString *newComponentMainPrototype =
    [modelController.composition.documentComponents
        .allObjects de_firstObjectPassingTest:^BOOL(DEComponent *_Nonnull object, NSUInteger idx, BOOL *_Nonnull stop) {
      return ![object.prototype isEqualToString:originalComponent.component.prototype];
    }].prototype;
  DEComponentAndValues *newComponentMain =
    [modelController documentComponentAndValuesForPrototype:newComponentMainPrototype];

  XCTAssertEqualObjects(
    @"MyComponent unlinked", newComponentMain.component.name, @"The new component main has a new name");
  XCTAssertNotEqual(originalComponent.component.identifier,
                    newComponentMain.identifier,
                    @"The new component main has a new identifier");
  XCTAssertNotEqualObjects(
    originalComponent.component.prototype, newComponentMain.prototype, @"The new component main has a new prototype");
  XCTAssertEqualObjects(originalComponent.component.prototype,
                        newComponentMain.component.editorData.unlinkedPrototype,
                        @"The new component is unlinked from the original one");
  NSArray<DEPatchInstance *> *rectangles =
    [newComponentMain.component findAllInstancesOfPrototypeInGraph:DEPatchPrototypeRectangleLayer];
  XCTAssertEqual(1, rectangles.count);
  DEPatchInstance *rectangle = rectangles.firstObject;
  DEPortModel *rectangleSizePortInNewComponent = [rectangle findInputPortWithTag:DELayerPortTag::Size];
  DEValue *staticSizeOfRectangleInNewComponent =
    newComponentMain.staticValues[rectangleSizePortInNewComponent.identifier];
  XCTAssertEqualObjects([DEValue valueWithFixedWidth:50.0 height:50.0], staticSizeOfRectangleInNewComponent);
  XCTAssertEqualObjects(newComponentMain.resources, originalComponent.resources);

  DEComponentInstance *updatedInstance2 = [modelController.composition.root findPatchWithIdentifier:instance2];
  XCTAssertEqualObjects(
    updatedInstance2.prototype, newComponentMain.prototype, @"The updated instance points to the new main");
  XCTAssertEqualObjects(
    @"MyComponent unlinked", updatedInstance2.name, @"The updated component instance has a new name");

  DEPortModel *newNumberPort = [newComponentMain.component findInputPortWithTag:numberPortTag];
  DEValue *scale =
    [editor.modelController.portValuesManager readStaticValueForMainInputPort:newNumberPort
                                                          ofComponentInstance:updatedInstance2
                                                                      inScope:modelController.composition.root];
  XCTAssertEqualObjects(
    [DEValue valueWithFloat:10], scale, @"A static value on the original instance is preserved in the updated one");

  DERoot *updatedRoot = modelController.composition.root;

  DEPortModel *oldNumberPort = [originalComponent.component findInputPortWithTag:numberPortTag];
  DEValue *oldScale = [editor.modelController.portValuesManager readStaticValueForMainInputPort:oldNumberPort
                                                                            ofComponentInstance:updatedInstance2
                                                                                        inScope:updatedRoot];
  XCTAssertNil(oldScale, @"Static values in the old instance are no longer available");

  DEAssertConnectionExists(updatedRoot,
                           360,
                           DESplitterPortTagResult,
                           instance2,
                           DELayerPortTag::Scale,
                           @"The updated instance is not connected to what the old one was");
  DEAssertConnectionCountEquals(1, updatedRoot, 360, DESplitterPortTagResult);

  DEAssertConnectionExists(updatedRoot,
                           instance2,
                           4444,
                           7777,
                           DESplitterPortTagInput,
                           @"The updated instance is not connected to what the old one was");
  DEAssertConnectionCountEquals(1, updatedRoot, instance2, 4444);
}

- (void)test_unlinkDocumentComponentWithVirtualSublayer
{
  const DEIdentifier parentComponentID = DEIdentifierCreate();
  const DEIdentifier groupID = DEIdentifierCreate();

  // Build a composition with a virtual sublayer
  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("ParentComponent")
                                       .sublayerContainer(DTSublayerContainer().virtualInput({
                                         .name = "Opacity",
                                         .tag = DELayerPortTag::Opacity,
                                         .type = DEValueType::FLOAT,
                                       })))
                      .child(DTLayerComponentInstance("ParentComponent", parentComponentID).child(DTGroup(groupID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = testEditor.modelController;

  // At this point there should be two document components 1 for the ParentComponent
  // and one that backs the virtual sublayer.
  XCTAssertEqual(2, modelController.composition.documentComponents.count);
  DEAssertDocumentComponentsWithSublayerAreUnique(modelController.composition, 1);

  NSUInteger componentsBeforeUnlinking = modelController.composition.documentComponents.count;
  [editor unlinkPatch:parentComponentID withPatchName:@"ParentComponent unlinked"];
  XCTAssertEqual(2,
                 modelController.composition.documentComponents.count - componentsBeforeUnlinking,
                 @"Two new components from unlinking: ParentComponent unlinked and one virtual sublayer");

  [testEditor evaluateAndWaitEditorUpdate:self];

  // After unlinking there should be four document components 2 real local components
  // and two that back the virtual sublayers.
  XCTAssertEqual(4, modelController.composition.documentComponents.count);
  DEAssertDocumentComponentsWithSublayerAreUnique(modelController.composition, 2);
}

- (void)test_unlinkExternalComponentWithVirtualSublayer
{
  const DEIdentifier componentID = DEIdentifierCreate();

  DTSystem s = DTSystem("com.diamond.tests")
                 .publicComponent(DTBasicLayerComponent("myComponent")
                                    .sublayerContainer(DTSublayerContainer().virtualInput({
                                      .name = "Opacity",
                                      .tag = DELayerPortTag::Opacity,
                                      .type = DEValueType::FLOAT,
                                    })));
  DTComposition c = DTComposition().child(
    DTLayerComponentInstance("myComponent", componentID).fromSystem("com.diamond.tests").child(DTGroup()));
  NSError *error = nil;

  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:DETestEditorSettings { }
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = testEditor.modelController;

  // At this point we have 0 document components
  XCTAssertEqual(0, modelController.composition.documentComponents.count);
  // And 1 External Component
  XCTAssertEqual(1, modelController.composition.externalComponents.count);

  NSUInteger componentsBeforeUnlinking = modelController.composition.documentComponents.count;
  [editor unlinkPatch:componentID withPatchName:@"myComponent unlinked"];
  XCTAssertEqual(2,
                 modelController.composition.documentComponents.count - componentsBeforeUnlinking,
                 @"Only one component should be unlinked");

  [testEditor evaluateAndWaitEditorUpdate:self];

  // After unlinking there should be two document components; one real local component
  // and one that backs the virtual sublayer.
  XCTAssertEqual(2, modelController.composition.documentComponents.count);
  DEAssertDocumentComponentsWithSublayerAreUnique(modelController.composition, 1);
}

@end
