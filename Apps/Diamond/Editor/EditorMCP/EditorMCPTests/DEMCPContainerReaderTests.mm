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
#import <EditorMCP/DEMCPValueEncoder.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPContainerReaderTests : XCTestCase
@end

@implementation DEMCPContainerReaderTests

/// The first layer with the prototype in a read's layer tree, depth first.
- (nullable NSDictionary<NSString *, id> *)_layerWithPrototype:(NSString *)prototype
                                                      inLayers:(NSArray<NSDictionary<NSString *, id> *> *)layers
{
  for (NSDictionary<NSString *, id> *layer in layers) {
    if ([DESafeString(layer[@"prototype"]) isEqualToString:prototype]) {
      return layer;
    }
    if (NSDictionary<NSString *, id> *const child = [self _layerWithPrototype:prototype
                                                                     inLayers:DESafeArray(layer[@"children"]) ?: @[]]) {
      return child;
    }
  }
  return nil;
}

- (DEMCPContainerReader *)_readerForModelController:(DEModelController *)modelController
{
  return [self _readerForContainer:modelController.composition.root modelController:modelController];
}

- (DEMCPContainerReader *)_readerForContainer:(DEPatchContainer *)root
                              modelController:(DEModelController *)modelController
{
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:root];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[modelController compactIdentifierRegistryForResources]
                                          resourceManager:modelController.resourceManager];
  return [[DEMCPContainerReader alloc] initWithContainer:root
                                        staticPortValues:modelController.portValuesManager.staticPortValues
                                      identifierRegistry:registry
                                            valueEncoder:encoder
                                       commentMembership:[modelController commentMembershipForContainer:root]
                                    typeVarianceResolver:nil];
}

- (void)test_rootPatches_showOnlyDeviatingInputs_andSkipLayers
{
  DTComposition c = DTComposition(1000)
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000).input(Value(5.0)))
                      .child(DTSplitter(Type::FLOAT, "Copy", 3000))
                      .child(DTSplitter(Type::FLOAT, "Unset", 4000).input(Value(0.0)))
                      .child(DTSplitter(Type::VEC2, "Offset", 5000).input(Value(FloatVec2 {1.5, -2.0})))
                      .child(DTSplitter(Type::STRING, "Title", 6000).input(Value(std::string("Hello"))))
                      .child(DTScreen(7000))
                      .connect({
                        .from = {.patch = 2000, .tag = DESplitterPortTagResult},
                        .to = {.patch = 3000, .tag = DESplitterPortTagInput},
                      });

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DERoot *const root = modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:root];

  DEMCPContainerReader *const reader = [self _readerForModelController:modelController];

  NSString *const speed = [registry compactStringForIdentifier:2000];
  NSArray *const expected = @[
    @{@"id" : speed, @"prototype" : DEPatchPrototypeSplitter, @"name" : @"Speed", @"inputs" : @ {@"In[0]" : @5}},
    @{
      @"id" : [registry compactStringForIdentifier:3000],
      @"prototype" : DEPatchPrototypeSplitter,
      @"name" : @"Copy",
      @"inputs" : @ {@"In[0]" : @ {@"from" : [speed stringByAppendingString:@".Out[0]"]}},
    },
    @{@"id" : [registry compactStringForIdentifier:4000], @"prototype" : DEPatchPrototypeSplitter, @"name" : @"Unset"},
    @{
      @"id" : [registry compactStringForIdentifier:5000],
      @"prototype" : DEPatchPrototypeSplitter,
      @"name" : @"Offset",
      @"inputs" : @ {@"In[0]" : @ {@"X" : @1.5, @"Y" : @(-2)}},
    },
    @{
      @"id" : [registry compactStringForIdentifier:6000],
      @"prototype" : DEPatchPrototypeSplitter,
      @"name" : @"Title",
      @"inputs" : @ {@"In[0]" : @"Hello"},
    },
  ];
  XCTAssertEqualObjects([reader patches], expected);
}

- (void)test_layers_areFrontToBack_withChildrenMasksAndFoldedBindings
{
  DTComposition c =
    DTComposition(1000)
      .child(DTGroup(2000).child(DTRectangle(3000)).child(DTRectangle(4000)))
      .child(DTRectangle(5000).mask(DTRectangle(6000)))
      .child(DTBinding({.patch = 3000, .port = "Position", .componentIndex = 1}, 7000).input(Value(100.0)))
      .child(DTBinding({.patch = 4000, .port = "Opacity"}, 8000).input(Value(0.5)));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DERoot *const root = modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:root];
  DEMCPContainerReader *const reader = [self _readerForModelController:modelController];
  auto idOf = ^NSString *(DEIdentifier identifier) {
    return [registry compactStringForIdentifier:identifier];
  };

  // The test DSL lists layers top-down, like the layer list.
  NSArray *const layers = [reader layers];
  XCTAssertEqualObjects([layers valueForKey:@"id"], (@[ idOf(2000), idOf(5000) ]));
  XCTAssertEqualObjects([layers[0][@"children"] valueForKey:@"id"], (@[ idOf(3000), idOf(4000) ]));
  XCTAssertEqualObjects([layers[1][@"masked"] valueForKey:@"id"], (@[ idOf(6000) ]));
  XCTAssertNil(layers[1][@"children"]);

  NSDictionary *const front = layers[0][@"children"][0];
  XCTAssertEqualObjects(front[@"inputs"][@"Position"],
                        (@{@"Y" : @ {@"from" : [idOf(7000) stringByAppendingString:@".Position"]}}));
  NSDictionary *const back = layers[0][@"children"][1];
  XCTAssertEqualObjects(back[@"inputs"][@"Opacity"], (@{@"from" : [idOf(8000) stringByAppendingString:@".Opacity"]}));

  // Bindings are listed; the hidden vector patch folded into Position and the layers are not.
  NSArray *const patchIDs = [[reader patches] valueForKey:@"id"];
  XCTAssertEqualObjects([NSSet setWithArray:patchIDs], ([NSSet setWithArray:@[ idOf(7000), idOf(8000) ]]));
}

- (void)test_childPortsDrivenByTheParentsVirtualSublayer_readControlledBy
{
  DTComposition c =
    DTComposition(1000)
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .sublayerContainer(DTSublayerContainer().virtualInput(
                         {.name = "Fade", .tag = DELayerPortTag::Opacity, .type = DEValueType::FLOAT}, Value(0.5))))
      .child(DTLayerComponentInstance("MyComponent", 2000).child(DTRectangle(3000)));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  [testEditor evaluateAndWaitEditorUpdate:self];
  DEModelController *const modelController = testEditor.editor.modelController;
  DERoot *const root = modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:root];
  DEMCPContainerReader *const reader = [self _readerForModelController:modelController];

  NSDictionary *const instance = [reader layers][0];
  XCTAssertEqualObjects(instance[@"id"], [registry compactStringForIdentifier:2000]);
  NSDictionary *const child = instance[@"children"][0];
  XCTAssertEqualObjects(child[@"id"], [registry compactStringForIdentifier:3000]);
  XCTAssertEqualObjects(child[@"inputs"][@"Opacity"],
                        (@{@"controlledBy" : [registry compactStringForIdentifier:2000]}));
}

- (void)test_values_colorsGradientsSizesSpacingJSONAndLayers
{
  const GradientColor gradient({{0.0, Color {1.0, 0.0, 0.0, 1.0}}, {1.0, Color {0.0, 0.0, 1.0, 0.5}}},
                               GradientColorType::LINEAR);
  DTComposition c =
    DTComposition(1000)
      .child(DTRectangle(1500))
      .child(DTSplitter(Type::COLOR, "Solid", 2000).input(Value(GradientColor(Color {1.0, 0.0, 0.0, 1.0}))))
      .child(DTSplitter(Type::COLOR, "Gradient", 3000).input(Value(gradient)))
      .child(DTSplitter(Type::DIMENSION_VEC2, "Size", 4000)
               .input(Value(
                 DimensionVec2(Dimension(DimensionType::PERCENTAGE, 0.8), Dimension(DimensionType::GROW, 300.0)))))
      .child(DTSplitter(Type::SPACING, "Spacing", 5000).input(Value(Spacing(SpacingType::AROUND, 12.0))))
      .child(DTSplitter(Type::UNSTRUCTURED, "JSON", 6000)
               .input(Value(Unstructured(Unstructured::Map {{"from", Unstructured("x")}}))))
      .child(DTBuiltinPatch(Type::FLOAT, "Layer Info", "builtin.layer.size", 7000)
               .input("Layer", Value(Unstructured(static_cast<DEIdentifier>(1500)))));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DECompactIdentifierRegistry *const registry =
    [modelController compactIdentifierRegistryForContainer:modelController.composition.root];

  NSMutableDictionary<NSString *, id> *const inputsByName = [NSMutableDictionary dictionary];
  for (NSDictionary *patch in [[self _readerForModelController:modelController] patches]) {
    inputsByName[patch[@"name"]] = patch[@"inputs"];
  }
  XCTAssertEqualObjects(inputsByName[@"Solid"][@"In[0]"], (@{@"R" : @1, @"G" : @0, @"B" : @0, @"A" : @1}));
  XCTAssertEqualObjects(inputsByName[@"Gradient"][@"In[0]"], (@{
                          @"gradient" : @ {
                            @"type" : @"Linear",
                            @"start" : @ {@"X" : @0, @"Y" : @0},
                            @"end" : @ {@"X" : @1, @"Y" : @1},
                            @"stops" : @[
                              @{@"position" : @0, @"color" : @ {@"R" : @1, @"G" : @0, @"B" : @0, @"A" : @1}},
                              @{@"position" : @1, @"color" : @ {@"R" : @0, @"G" : @0, @"B" : @1, @"A" : @0.5}},
                            ],
                          }
                        }));
  XCTAssertEqualObjects(inputsByName[@"Size"][@"In[0]"], (@{@"W" : @"80%", @"H" : @"Grow"}));
  XCTAssertEqualObjects(inputsByName[@"Spacing"][@"In[0]"], @"Evenly");
  XCTAssertEqualObjects(inputsByName[@"JSON"][@"In[0]"], (@{@"json" : @ {@"from" : @"x"}}));
  XCTAssertEqualObjects(inputsByName[@"Layer Info"][@"Layer"],
                        (@{@"layer" : [registry compactStringForIdentifier:1500]}));
}

- (void)test_wirelessPatches_showScope_andOnlyLocalConnections
{
  DTComposition c =
    DTComposition(1000)
      .child(DTWirelessBroadcasterPatch(Type::FLOAT, "Foo", 2000, DEPatchEditorDataVariableScope::Global)
               .input(Value(100.0)))
      .child(DTWirelessReceiverPatch(Type::FLOAT, "Foo", 3000, DEPatchEditorDataVariableScope::Global))
      .child(DTWirelessBroadcasterPatch(Type::FLOAT, "Progress", 4000).input(Value(0.5)))
      .child(DTWirelessReceiverPatch(Type::FLOAT, "Progress", 5000))
      .child(DTWirelessReceiverPatch(Type::FLOAT, "Orphan", 6000))
      .connect(
        {.from = {.patch = 2000, .tag = DESplitterPortTagResult}, .to = {.patch = 3000, .tag = DESplitterPortTagInput}})
      .connect({.from = {.patch = 4000, .tag = DESplitterPortTagResult},
                .to = {.patch = 5000, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DECompactIdentifierRegistry *const registry =
    [modelController compactIdentifierRegistryForContainer:modelController.composition.root];

  NSMutableDictionary<NSString *, NSDictionary *> *const patchesByID = [NSMutableDictionary dictionary];
  for (NSDictionary *patch in [[self _readerForModelController:modelController] patches]) {
    patchesByID[patch[@"id"]] = patch;
  }
  NSDictionary *const globalReceiver = patchesByID[[registry compactStringForIdentifier:3000]];
  XCTAssertEqualObjects(patchesByID[[registry compactStringForIdentifier:2000]][@"scope"], @"Global");
  XCTAssertEqualObjects(globalReceiver[@"scope"], @"Global");
  XCTAssertEqualObjects(globalReceiver[@"inputs"],
                        (@{@"In[0]" : @ {@"global" : @"Foo"}}),
                        @"it receives by name, not the syncer's connection");
  XCTAssertEqualObjects(globalReceiver[@"type"], @"Number", @"same-named variables of different types are told apart");

  NSDictionary *const localReceiver = patchesByID[[registry compactStringForIdentifier:5000]];
  XCTAssertEqualObjects(localReceiver[@"scope"], @"Local");
  XCTAssertEqualObjects(localReceiver[@"name"], @"Progress", @"named after its broadcaster, as the canvas shows it");
  NSDictionary *const unlinkedReceiver = patchesByID[[registry compactStringForIdentifier:6000]];
  XCTAssertEqualObjects(
    unlinkedReceiver[@"name"], @"None", @"named Orphan but linked to nothing, as the canvas shows it");
  XCTAssertNil(unlinkedReceiver[@"inputs"]);
  XCTAssertEqualObjects(localReceiver[@"inputs"][@"In[0]"],
                        (@{@"from" : [[registry compactStringForIdentifier:4000] stringByAppendingString:@".Out[0]"]}));
}

- (void)test_virtualSublayer_readsAsAProtocol
{
  DTComposition c =
    DTComposition(1000)
      .mainComponent(
        DTBasicLayerComponent("MyComponent")
          .sublayerContainer(
            DTSublayerContainer()
              .virtualInput({.name = "Fade", .tag = DELayerPortTag::Opacity, .type = DEValueType::FLOAT}, Value(0.5))
              .virtualOutput({.name = "Where",
                              .tag = DELayerPortTag::Position,
                              .type = DEValueType::VEC2,
                              .subtype = static_cast<Subtype>(SubtypeFloat::Position)})))
      .child(DTLayerComponentInstance("MyComponent", 2000));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DEComponent *const component = [modelController.composition.documentComponents.allObjects
    de_firstObjectPassingTest:^BOOL(DEComponent *candidate, NSUInteger idx, BOOL *stop) {
      return [candidate.name isEqualToString:@"MyComponent"];
    }];
  XCTAssertNotNil(component);

  NSDictionary *const virtualSublayer = [self _layerWithPrototype:@"virtualSublayer"
                                                         inLayers:[[self _readerForContainer:component
                                                                             modelController:modelController] layers]];

  XCTAssertEqualObjects(virtualSublayer[@"protocol"], (@{
                          @"inputs" : @[ @{@"name" : @"Fade", @"type" : @"Number", @"tag" : @"Opacity"} ],
                          @"outputs" : @[ @{@"name" : @"Where", @"type" : @"Position", @"tag" : @"Position"} ],
                        }));
}

- (void)test_comments_listTitleColorAndDirectMembers_andAreNotPatches
{
  DTComposition c = DTComposition(1000)
                      .child(DTBuiltinPatch(Type::FLOAT, "Outer", diamond::fromNSString(DEPatchPrototypeComment), 2000)
                               .input(DECommentPortTagSize, Value(FloatVec2 {100.0, 100.0})))
                      .child(DTBuiltinPatch(Type::FLOAT, "Inner", diamond::fromNSString(DEPatchPrototypeComment), 3000)
                               .input(DECommentPortTagSize, Value(FloatVec2 {30.0, 20.0})))
                      .child(DTSplitter(Type::FLOAT, "In Inner", 4000))
                      .child(DTSplitter(Type::FLOAT, "In Outer", 5000))
                      .child(DTSplitter(Type::FLOAT, "Outside", 6000));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DERoot *const root = modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:root];

  // Positions in grid columns and rows; comment sizes in grid columns and half rows.
  NSDictionary<NSNumber *, NSValue *> *const positions = @{
    @2000 : [NSValue valueWithPoint:NSMakePoint(0, 0)],
    @3000 : [NSValue valueWithPoint:NSMakePoint(5, 5)],
    @4000 : [NSValue valueWithPoint:NSMakePoint(8, 8)],
    @5000 : [NSValue valueWithPoint:NSMakePoint(60, 30)],
    @6000 : [NSValue valueWithPoint:NSMakePoint(300, 300)],
  };
  NSArray<DEPatchInstance *> *const placed = [root.patchGraph.patches map:^id(DEPatchInstance *patch) {
    return [patch modelWithPosition:positions[@(patch.identifier)].pointValue];
  }];
  DERoot *const placedRoot = [root modelWithPatchGraph:[root.patchGraph modelWithPatches:placed]];

  DEMCPContainerReader *const reader = [self _readerForContainer:placedRoot modelController:modelController];
  auto idOf = ^NSString *(DEIdentifier identifier) {
    return [registry compactStringForIdentifier:identifier];
  };
  NSArray *const comments = [reader comments];
  XCTAssertEqualObjects([comments valueForKey:@"id"], (@[ idOf(2000), idOf(3000) ]));
  XCTAssertEqualObjects([comments valueForKey:@"title"], (@[ @"Outer", @"Inner" ]));
  XCTAssertEqualObjects(comments[0][@"contains"], (@[ idOf(3000), idOf(5000) ]));
  XCTAssertEqualObjects(comments[1][@"contains"], (@[ idOf(4000) ]));
  XCTAssertNotNil(DESafeCastToClass(comments[0][@"color"], NSString));
  XCTAssertEqualObjects([[reader patches] valueForKey:@"id"], (@[ idOf(4000), idOf(5000), idOf(6000) ]));
}

- (void)test_component_readsItsInterface_andThePatchesThatPublishIt
{
  const DEIdentifier inputGroupID = 2100;
  const DEIdentifier outputGroupID = 2200;
  const DEIdentifier splitterID = 2300;
  DTComposition c =
    DTComposition(1000)
      .mainComponent(DTMainComponent("Plus One", 2000)
                       .input({.name = "Amount",
                               .tag = 101,
                               .type = Type::FLOAT,
                               .groupPatchID = inputGroupID,
                               .behavior = PortLoopBehavior::InputPassthrough},
                              Value(2.0))
                       .input({.name = "Items",
                               .tag = 102,
                               .type = Type::FLOAT,
                               .groupPatchID = 2150,
                               .behavior = PortLoopBehavior::InputLoop})
                       .output({.name = "Result", .tag = 201, .type = Type::FLOAT, .groupPatchID = outputGroupID})
                       .child(DTSplitter(Type::FLOAT, "Pass", splitterID))
                       .connect({.from = {.patch = inputGroupID, .tag = DESplitterPortTagResult},
                                 .to = {.patch = splitterID, .tag = DESplitterPortTagInput}})
                       .connect({.from = {.patch = splitterID, .tag = DESplitterPortTagResult},
                                 .to = {.patch = outputGroupID, .tag = DESplitterPortTagInput}}))
      .child(DTPatchComponentInstance("Plus One", 3000))
      .child(DTPatchComponentInstance("Plus One", 4000));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DEComponent *const component = modelController.composition.documentComponents.anyObject;
  XCTAssertNotNil(component);
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:component];

  DEMCPContainerReader *const reader = [self _readerForContainer:component modelController:modelController];
  XCTAssertEqualObjects(
    [reader interface], (@{
      @"kind" : @"patch",
      @"inputs" : @[
        @{@"name" : @"Amount", @"type" : @"Number", @"default" : @2, @"loopBehavior" : @"Pass into Component"},
        @{@"name" : @"Items", @"type" : @"Number", @"default" : @0, @"loopBehavior" : @"Loop the Component"},
      ],
      @"outputs" : @[ @{@"name" : @"Result", @"type" : @"Number", @"default" : @0} ],
    }));

  NSMutableDictionary<NSString *, NSDictionary *> *const patchesByID = [NSMutableDictionary dictionary];
  for (NSDictionary *patch in [reader patches]) {
    patchesByID[patch[@"id"]] = patch;
  }
  XCTAssertEqualObjects(patchesByID[[registry compactStringForIdentifier:inputGroupID]][@"publishes"], @"Amount");
  XCTAssertNil(patchesByID[[registry compactStringForIdentifier:inputGroupID]][@"inputs"]);
  NSDictionary *const outputGroup = patchesByID[[registry compactStringForIdentifier:outputGroupID]];
  XCTAssertEqualObjects(outputGroup[@"publishes"], @"Result");
  XCTAssertEqualObjects(
    outputGroup[@"inputs"][@"In[0]"],
    (@{@"from" : [[registry compactStringForIdentifier:splitterID] stringByAppendingString:@".Out[0]"]}));
  XCTAssertNil(patchesByID[[registry compactStringForIdentifier:splitterID]][@"publishes"]);

  // The root reads no interface.
  XCTAssertEqualObjects([[self _readerForModelController:modelController] interface], @{});
}

@end

NS_ASSUME_NONNULL_END
