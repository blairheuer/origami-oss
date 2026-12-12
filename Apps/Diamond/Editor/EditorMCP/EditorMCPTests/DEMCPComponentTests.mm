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
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECommonPorts.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPComponentTests : DERealBuiltinTestCase
@end

@implementation DEMCPComponentTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)_loadComposition:(DTComposition &)composition
{
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (DEIdentifier)_identifierOf:(NSString *)shortID inContainer:(DEPatchContainer *)container
{
  DEPatchInstance *const patch = [container.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *candidate, NSUInteger idx, BOOL *stop) {
      return [[[self->_modelController compactIdentifierRegistryForContainer:container]
        compactStringForIdentifier:candidate.identifier] isEqualToString:shortID];
    }];
  return patch ? patch.identifier : DEIdentifierInvalid;
}

- (nullable DEPatchInstance *)_rootPatchWithShortID:(NSString *)shortID
{
  return [_modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return [[self _idOf:patch.identifier] isEqualToString:shortID];
    }];
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
                        measuringCanvas:(BOOL)measuringCanvas
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  if (measuringCanvas) {
    [_testEditor evaluateAndWaitEditorUpdate:self];
  }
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

- (void)test_createComponent_ofPatches_turnsCrossingConnectionsIntoPorts
{
  DTComposition c = DTComposition(1000)
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTSplitter(Type::FLOAT, "Copy", 2100))
                      .child(DTSplitter(Type::FLOAT, "Driven", 2200))
                      .connect({.from = {.patch = 2000, .tag = DESplitterPortTagResult},
                                .to = {.patch = 2100, .tag = DESplitterPortTagInput}})
                      .connect({.from = {.patch = 2100, .tag = DESplitterPortTagResult},
                                .to = {.patch = 2200, .tag = DESplitterPortTagInput}});
  [self _loadComposition:c];

  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"createComponent", @"ids" : @[ [self _idOf:2100] ], @"name" : @"Relay", @"as" : @"relay"},
    @{@"op" : @"add", @"container" : @"$relay", @"prototype" : @"builtin.bouncy", @"as" : @"pop"},
  ]
                                           measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSString *const prototype = DESafeString(result[@"components"][@"relay"]) ?: @"";
  DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
  XCTAssertEqualObjects(main.name, @"Relay");
  XCTAssertNotNil([main findPatchWithIdentifier:2100], @"Copy moved into the component");
  XCTAssertNotNil(
    [main.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return [patch.prototype isEqualToString:@"builtin.bouncy"];
    }],
    @"the later operation ran inside it");
  XCTAssertEqual(main.inputs.count, 1u);
  XCTAssertEqual(main.outputs.count, 1u);

  DEPatchInstance *const instance = [self _rootPatchWithShortID:DESafeString(result[@"created"][@"relay"]) ?: @""];
  XCTAssertEqualObjects(instance.prototype, prototype);
  DEPatchGraph *const graph = _modelController.composition.root.patchGraph;
  XCTAssertEqual(
    [graph findConnectionToInputPort:instance.inputs.firstObject.identifier].fromPatch, 2000u, @"Speed feeds it");
  XCTAssertEqual([graph findConnectionToInputPort:[_modelController.composition.root findPatchWithIdentifier:2200]
                                                    .inputs.firstObject.identifier]
                   .fromPatch,
                 instance.identifier,
                 @"it feeds Driven");

  [_modelController.undoManager undo];
  XCTAssertNil([_modelController.composition documentComponentWithPrototype:prototype]);
  XCTAssertNotNil([_modelController.composition.root findPatchWithIdentifier:2100]);
}

- (void)test_createComponent_ofLayers_measuresThemWithOrWithoutTheCanvas
{
  // As CreatingDocumentComponentsTests' test_CreatingAComponent_outOfARectangle.
  DTComposition c = DTComposition(1000).child(
    DTScreen(2000).child(DTRectangle(3000).position(DTAbsolute(117.5, 263.5)).size(DTSize(140, 140))));
  [self _loadComposition:c];

  NSDictionary<NSString *, id> *const withoutCanvas =
    [self _edit:@[ @{@"op" : @"createComponent", @"ids" : @[ [self _idOf:3000] ]} ] measuringCanvas:NO];
  XCTAssertNil(withoutCanvas[@"error"], @"%@", withoutCanvas);
  XCTAssertNil(
    withoutCanvas[@"notes"], @"without the canvas the engine lays out the Screen to measure it: %@", withoutCanvas);
  [_modelController.undoManager undo];

  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{@"op" : @"createComponent", @"ids" : @[ [self _idOf:3000] ], @"as" : @"t1"} ] measuringCanvas:YES];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEComponent *const main =
    [_modelController.composition documentComponentWithPrototype:DESafeString(result[@"components"][@"t1"]) ?: @""];
  XCTAssertEqualObjects(main.name, @"Rectangle", @"named as the dialog proposes");
  XCTAssertTrue(main.isLayer);
  DEPatchInstance *const instance = [self _rootPatchWithShortID:DESafeString(result[@"created"][@"t1"]) ?: @""];
  XCTAssertTrue(instance.isLayer);
  XCTAssertNil([_modelController.composition.root findPatchWithIdentifier:3000],
               @"the Rectangle moved into the component");
}

- (void)test_deleteComponent_needsConsentToUngroupItsInstances
{
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
                      .child(DTPatchComponentInstance("Card", 6000));
  [self _loadComposition:c];
  DEComponent *const card = _modelController.composition.documentComponents.anyObject;

  NSDictionary<NSString *, id> *const refused =
    [self _edit:@[ @{@"op" : @"deleteComponent", @"component" : card.prototype} ] measuringCanvas:NO];
  XCTAssertTrue([DESafeString(refused[@"error"]) containsString:@"has 1 instance"], @"%@", refused);
  XCTAssertNotNil([_modelController.composition documentComponentWithPrototype:card.prototype]);

  NSDictionary<NSString *, id> *const deleted =
    [self _edit:@[ @{@"op" : @"deleteComponent", @"component" : card.prototype, @"ungroupInstances" : @YES} ]
      measuringCanvas:NO];
  XCTAssertNil(deleted[@"error"], @"%@", deleted);
  XCTAssertNil([_modelController.composition documentComponentWithPrototype:card.prototype]);
  XCTAssertNil([_modelController.composition.root findPatchWithIdentifier:6000], @"the instance is gone");

  [_modelController.undoManager undo];
  XCTAssertNotNil([_modelController.composition documentComponentWithPrototype:card.prototype]);
  XCTAssertNotNil([_modelController.composition.root findPatchWithIdentifier:6000]);
}

- (void)test_editComponent_changesThePortsItsInstancesShow
{
  // A "Plus One" component, as EvaluatorTests builds it, fed by a Splitter.
  DTComposition c =
    DTComposition(1000)
      .mainComponent(
        DTMainComponent("Plus One", 5000)
          .input({.name = "Input", .tag = 101, .type = Type::FLOAT, .groupPatchID = 5001})
          .output({.name = "Output", .tag = 201, .type = Type::FLOAT, .groupPatchID = 5002})
          .child(DTBuiltinPatch(Type::FLOAT, "+", "builtin.math.add", 5004)
                   .inputByIndex(0, (Float)0.)
                   .inputByIndex(1, (Float)1.))
          .connect({.from = {.patch = 5001, .tag = DESplitterPortTagResult}, .to = {.patch = 5004, .index = 0}})
          .connect({.from = {.patch = 5004, .index = 0}, .to = {.patch = 5002, .tag = DESplitterPortTagInput}}))
      .child(DTPatchComponentInstance("Plus One", 6000))
      .child(DTSplitter(Type::FLOAT, "Feed", 7000))
      .connect({.from = {.patch = 7000, .tag = DESplitterPortTagResult}, .to = {.patch = 6000, .tag = 101}});
  [self _loadComposition:c];
  NSString *const prototype = _modelController.composition.documentComponents.anyObject.prototype;

  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{
            @"op" : @"editComponent",
            @"component" : prototype,
            @"name" : @"Plus",
            @"about" : @"Adds one.",
            @"documentation" : @"Adds one to its input.",
            @"inputs" : @ {@"Input" : @ {@"name" : @"Value", @"default" : @4}},
            @"addInputs" :
              @[ @{@"name" : @"Tint", @"type" : @"Color", @"default" : @"#FF0000", @"documentation" : @"Fill"} ],
            @"addOutputs" : @[ @{@"name" : @"Done", @"type" : @"Boolean"} ],
          } ]
      measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
  XCTAssertEqualObjects(main.name, @"Plus");
  XCTAssertEqualObjects(main.editorData.libraryInfo.about, @"Adds one.");
  XCTAssertEqualObjects(main.editorData.libraryInfo.details, @"Adds one to its input.");
  NSArray<NSString *> *const (^names)(NSArray<DEPortModel *> *) = ^NSArray<NSString *> *(NSArray<DEPortModel *> *ports)
  {
    return [ports map:^id(DEPortModel *port) {
      return port.name ?: @"";
    }];
  };
  XCTAssertEqualObjects(names(main.inputs), (@[ @"Value", @"Tint" ]));
  XCTAssertEqualObjects(names(main.outputs), (@[ @"Output", @"Done" ]));
  XCTAssertEqual(main.inputs[0].defaultValue.floatValue, 4);
  XCTAssertEqual(main.inputs[1].typeInfo.type, DEValueType::COLOR);
  XCTAssertEqualObjects(main.inputs[1].editorData.about, @"Fill");
  XCTAssertEqual(main.outputs[1].typeInfo.type, DEValueType::BOOLEAN);

  DEPatchInstance *const instance = [_modelController.composition.root findPatchWithIdentifier:6000];
  XCTAssertEqualObjects(names(instance.inputs), (@[ @"Value", @"Tint" ]), @"the instance shows the new ports");
  DEPatchGraph *const graph = _modelController.composition.root.patchGraph;
  XCTAssertEqual(
    [graph findConnectionToInputPort:instance.inputs[0].identifier].fromPatch, 7000u, @"renaming keeps the connection");

  NSDictionary<NSString *, id> *const unknownType = [self _edit:@[
    @{@"op" : @"editComponent", @"component" : prototype, @"addInputs" : @[ @{@"name" : @"X", @"type" : @"Vector"} ]}
  ]
                                                measuringCanvas:NO];
  XCTAssertTrue([DESafeString(unknownType[@"error"]) containsString:@"unknown type Vector"], @"%@", unknownType);
  NSDictionary<NSString *, id> *const unknownPort =
    [self _edit:@[ @{@"op" : @"editComponent", @"component" : prototype, @"deleteInputs" : @[ @"Size" ]} ]
      measuringCanvas:NO];
  XCTAssertTrue([DESafeString(unknownPort[@"error"]) containsString:@"inputs: Value, Tint"], @"%@", unknownPort);

  NSDictionary<NSString *, id> *const deleted =
    [self _edit:@[ @{@"op" : @"editComponent", @"component" : prototype, @"deleteInputs" : @[ @"Value" ]} ]
      measuringCanvas:NO];
  XCTAssertNil(deleted[@"error"], @"%@", deleted);
  XCTAssertEqualObjects(names([_modelController.composition documentComponentWithPrototype:prototype].inputs),
                        (@[ @"Tint" ]));
  DEPatchInstance *const after = [_modelController.composition.root findPatchWithIdentifier:6000];
  XCTAssertEqualObjects(names(after.inputs), (@[ @"Tint" ]));
  NSArray<DEConnectionModel *> *const feedConnections =
    [_modelController.composition.root.patchGraph connectionsBetweenPatches:@[ @7000, @6000 ]];
  XCTAssertEqual(feedConnections.count, 0u, @"the Feed connection went with the port");

  [_modelController.undoManager undo];
  [_modelController.undoManager undo];
  XCTAssertEqualObjects([_modelController.composition documentComponentWithPrototype:prototype].name, @"Plus One");
  XCTAssertEqualObjects(names([_modelController.composition documentComponentWithPrototype:prototype].inputs),
                        (@[ @"Input" ]));
}

- (NSString *)_loadComponentWithRepeatedPortNames
{
  DTComposition c =
    DTComposition(1000)
      .mainComponent(DTMainComponent("Repeated", 5000)
                       .input({.name = "Value", .tag = 101, .type = Type::FLOAT, .groupPatchID = 5001})
                       .input({.name = "Value", .tag = 102, .type = Type::FLOAT, .groupPatchID = 5002})
                       .output({.name = "Value", .tag = 201, .type = Type::FLOAT, .groupPatchID = 5003})
                       .output({.name = "Value", .tag = 202, .type = Type::FLOAT, .groupPatchID = 5004}))
      .child(DTPatchComponentInstance("Repeated", 6000));
  [self _loadComposition:c];
  return _modelController.composition.documentComponents.anyObject.prototype;
}

- (void)test_editComponent_renamesOnlyTheRepeatedPortReadNames
{
  for (NSNumber *side in @[ @YES, @NO ]) {
    const BOOL isInput = side.boolValue;
    NSString *const prototype = [self _loadComponentWithRepeatedPortNames];
    DEComponent *const before = [_modelController.composition documentComponentWithPrototype:prototype];
    NSArray<DEPortModel *> *const originalPorts = isInput ? before.inputs : before.outputs;
    XCTAssertEqualObjects(DEMCPPortKeys(originalPorts, isInput ? @"In" : @"Out"), (@[ @"Value", @"Value#1" ]));
    NSDictionary<NSString *, id> *const result =
      [self _edit:@[ @{
              @"op" : @"editComponent",
              @"component" : prototype,
              (isInput ? @"inputs" : @"outputs") : @ {@"Value#1" : @ {@"name" : @"Second"}},
            } ]
        measuringCanvas:NO];
    XCTAssertNil(result[@"error"], @"%@", result);
    DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
    NSArray<DEPortModel *> *const ports = isInput ? main.inputs : main.outputs;
    XCTAssertEqual(ports.count, 2u);
    XCTAssertEqualObjects(ports.firstObject.name, @"Value");
    XCTAssertEqualObjects(ports.lastObject.name, @"Second");
    XCTAssertEqual(ports.firstObject.identifier, originalPorts.firstObject.identifier);
    XCTAssertEqual(ports.lastObject.identifier, originalPorts.lastObject.identifier);
    DEPatchInstance *const instance = [_modelController.composition.root findPatchWithIdentifier:6000];
    XCTAssertEqualObjects((isInput ? instance.inputs : instance.outputs).lastObject.name, @"Second");
  }
}

- (void)test_editComponent_resolvesNamesBeforeRenamingOrDeletingPorts
{
  for (NSNumber *side in @[ @YES, @NO ]) {
    const BOOL isInput = side.boolValue;
    NSString *const prototype = [self _loadComponentWithRepeatedPortNames];
    NSString *const changesKey = isInput ? @"inputs" : @"outputs";
    NSDictionary<NSString *, id> *const changes =
      @{@"Value" : @ {@"name" : @"First"}, @"Value#1" : @ {@"name" : @"Second"}};
    NSDictionary<NSString *, id> *const renamed =
      [self _edit:@[ @{@"op" : @"editComponent", @"component" : prototype, changesKey : changes} ] measuringCanvas:NO];
    XCTAssertNil(renamed[@"error"], @"%@", renamed);
    DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
    NSArray<DEPortModel *> *const ports = isInput ? main.inputs : main.outputs;
    XCTAssertEqualObjects(ports.firstObject.name, @"First");
    XCTAssertEqualObjects(ports.lastObject.name, @"Second");

    [_modelController.undoManager undo];
    NSDictionary<NSString *, id> *const deleted =
      [self _edit:@[ @{
              @"op" : @"editComponent",
              @"component" : prototype,
              changesKey : changes,
              (isInput ? @"deleteInputs" : @"deleteOutputs") : @[ @"Value#1" ],
            } ]
        measuringCanvas:NO];
    XCTAssertNil(deleted[@"error"], @"%@", deleted);
    DEComponent *const after = [_modelController.composition documentComponentWithPrototype:prototype];
    NSArray<DEPortModel *> *const remaining = isInput ? after.inputs : after.outputs;
    XCTAssertEqual(remaining.count, 1u);
    XCTAssertEqualObjects(remaining.firstObject.name, @"First");
  }
}

- (void)test_editComponent_deletesRepeatedPortsWithoutShiftingNames
{
  for (NSNumber *side in @[ @YES, @NO ]) {
    const BOOL isInput = side.boolValue;
    NSString *const prototype = [self _loadComponentWithRepeatedPortNames];
    DEComponent *const before = [_modelController.composition documentComponentWithPrototype:prototype];
    const DEIdentifier first = (isInput ? before.inputs : before.outputs).firstObject.identifier;
    NSString *const key = isInput ? @"deleteInputs" : @"deleteOutputs";
    NSDictionary<NSString *, id> *const deleted =
      [self _edit:@[ @{@"op" : @"editComponent", @"component" : prototype, key : @[ @"Value#1" ]} ] measuringCanvas:NO];
    XCTAssertNil(deleted[@"error"], @"%@", deleted);
    DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
    NSArray<DEPortModel *> *const ports = isInput ? main.inputs : main.outputs;
    XCTAssertEqual(ports.count, 1u);
    XCTAssertEqual(ports.firstObject.identifier, first);
    XCTAssertEqualObjects(ports.firstObject.name, @"Value");

    [_modelController.undoManager undo];
    NSDictionary<NSString *, id> *const both =
      [self _edit:@[ @{@"op" : @"editComponent", @"component" : prototype, key : @[ @"Value", @"Value#1" ]} ]
        measuringCanvas:NO];
    XCTAssertNil(both[@"error"], @"%@", both);
    DEComponent *const after = [_modelController.composition documentComponentWithPrototype:prototype];
    XCTAssertEqual((isInput ? after.inputs : after.outputs).count, 0u);
  }
}

- (void)test_editComponent_unknownPortsListReadNamesFromBeforeMutations
{
  for (NSNumber *side in @[ @YES, @NO ]) {
    const BOOL isInput = side.boolValue;
    NSString *const prototype = [self _loadComponentWithRepeatedPortNames];
    NSString *const changesKey = isInput ? @"inputs" : @"outputs";
    NSString *const deleteKey = isInput ? @"deleteInputs" : @"deleteOutputs";
    NSString *const expected = isInput ? @"inputs: Value, Value#1" : @"outputs: Value, Value#1";
    NSDictionary<NSString *, id> *const unknownChange = [self _edit:@[
      @{@"op" : @"editComponent", @"component" : prototype, changesKey : @ {@"Missing" : @ {@"name" : @"Other"}}}
    ]
                                                    measuringCanvas:NO];
    XCTAssertTrue([DESafeString(unknownChange[@"error"]) containsString:expected], @"%@", unknownChange);
    NSDictionary<NSString *, id> *const unknownDelete = [self _edit:@[ @{
                                                                @"op" : @"editComponent",
                                                                @"component" : prototype,
                                                                changesKey : @ {@"Value" : @ {@"name" : @"First"}},
                                                                deleteKey : @[ @"Value#1", @"Missing" ],
                                                              } ]
                                                    measuringCanvas:NO];
    XCTAssertTrue([DESafeString(unknownDelete[@"error"]) containsString:expected], @"%@", unknownDelete);
    DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
    XCTAssertEqualObjects(DEMCPPortKeys(isInput ? main.inputs : main.outputs, isInput ? @"In" : @"Out"),
                          (@[ @"Value", @"Value#1" ]),
                          @"a failed operation does not commit its mutations");
  }
}

- (void)_loadPlusOneWithInstances:(std::initializer_list<DEIdentifier>)instances
{
  // As EvaluatorTests' "Plus One", fed by a Splitter into its first instance.
  DTComposition c =
    DTComposition(1000)
      .mainComponent(
        DTMainComponent("Plus One", 5000)
          .input({.name = "Input", .tag = 101, .type = Type::FLOAT, .groupPatchID = 5001})
          .output({.name = "Output", .tag = 201, .type = Type::FLOAT, .groupPatchID = 5002})
          .child(DTBuiltinPatch(Type::FLOAT, "+", "builtin.math.add", 5004)
                   .inputByIndex(0, (Float)0.)
                   .inputByIndex(1, (Float)1.))
          .connect({.from = {.patch = 5001, .tag = DESplitterPortTagResult}, .to = {.patch = 5004, .index = 0}})
          .connect({.from = {.patch = 5004, .index = 0}, .to = {.patch = 5002, .tag = DESplitterPortTagInput}}))
      .child(DTSplitter(Type::FLOAT, "Feed", 7000));
  for (const DEIdentifier instance : instances) {
    c.child(DTPatchComponentInstance("Plus One", instance));
  }
  c.connect({.from = {.patch = 7000, .tag = DESplitterPortTagResult}, .to = {.patch = *instances.begin(), .tag = 101}});
  [self _loadComposition:c];
}

- (void)test_unlink_givesTheInstanceItsOwnComponent_andRelinkUndoesThat
{
  [self _loadPlusOneWithInstances:{6000, 6100}];
  NSString *const original = _modelController.composition.documentComponents.anyObject.prototype;

  NSDictionary<NSString *, id> *const refused = [self _edit:@[ @{@"op" : @"unlink", @"id" : [self _idOf:7000]} ]
                                            measuringCanvas:NO];
  XCTAssertTrue([DESafeString(refused[@"error"]) containsString:@"is not a component instance"], @"%@", refused);

  NSDictionary<NSString *, id> *const unlinked =
    [self _edit:@[ @{@"op" : @"unlink", @"id" : [self _idOf:6100], @"name" : @"Plus Two", @"as" : @"two"} ]
      measuringCanvas:NO];
  XCTAssertNil(unlinked[@"error"], @"%@", unlinked);
  NSString *const copy = DESafeString(unlinked[@"components"][@"two"]) ?: @"";
  XCTAssertNotEqualObjects(copy, original);
  DEComponent *const copyMain = [_modelController.composition documentComponentWithPrototype:copy];
  XCTAssertEqualObjects(copyMain.name, @"Plus Two");
  XCTAssertEqualObjects(copyMain.editorData.unlinkedPrototype, original);
  XCTAssertEqualObjects([_modelController.composition.root findPatchWithIdentifier:6100].prototype, copy);
  XCTAssertEqualObjects([_modelController.composition.root findPatchWithIdentifier:6000].prototype,
                        original,
                        @"the other instance still follows the original");

  NSDictionary<NSString *, id> *const relinked = [self _edit:@[ @{@"op" : @"relink", @"id" : [self _idOf:6100]} ]
                                             measuringCanvas:NO];
  XCTAssertNil(relinked[@"error"], @"%@", relinked);
  XCTAssertEqualObjects([_modelController.composition.root findPatchWithIdentifier:6100].prototype, original);

  NSDictionary<NSString *, id> *const notUnlinked = [self _edit:@[ @{@"op" : @"relink", @"id" : [self _idOf:6000]} ]
                                                measuringCanvas:NO];
  XCTAssertTrue([DESafeString(notUnlinked[@"error"]) containsString:@"was not unlinked"], @"%@", notUnlinked);

  [_modelController.undoManager undo];
  [_modelController.undoManager undo];
  XCTAssertEqualObjects([_modelController.composition.root findPatchWithIdentifier:6100].prototype, original);
  XCTAssertNil([_modelController.composition documentComponentWithPrototype:copy]);
}

- (void)test_ungroupComponent_replacesTheInstanceWithItsContents
{
  [self _loadPlusOneWithInstances:{6000}];
  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{@"op" : @"ungroupComponent", @"ids" : @[ [self _idOf:6000] ]} ] measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEPatchContainer *const root = _modelController.composition.root;
  XCTAssertNil([root findPatchWithIdentifier:6000]);
  DEPatchInstance *const add =
    [root.patchGraph.patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return [patch.prototype isEqualToString:@"builtin.math.add"];
    }];
  XCTAssertNotNil(add, @"the + came out of the instance");
  XCTAssertEqual(_modelController.composition.documentComponents.count, 1u, @"the component stays");

  [_modelController.undoManager undo];
  XCTAssertNotNil([_modelController.composition.root findPatchWithIdentifier:6000]);
}

- (void)test_editComponent_setsOptionsAndLoopBehavior_asThePopoverDoes
{
  [self _loadPlusOneWithInstances:{6000}];
  NSString *const prototype = _modelController.composition.documentComponents.anyObject.prototype;
  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{
            @"op" : @"editComponent",
            @"component" : prototype,
            @"inputs" : @ {@"Input" : @ {@"loopBehavior" : @"Loop the Component"}},
            @"addInputs" : @[ @{
              @"name" : @"Mode",
              @"type" : @"Enum",
              @"options" : @[ @"Add", @"Subtract", @"Multiply" ],
              @"default" : @"Subtract",
              @"loopBehavior" : @"Pass into Component"
            } ],
          } ]
      measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEComponent *const main = [_modelController.composition documentComponentWithPrototype:prototype];
  XCTAssertEqual(main.inputs[0].loopBehavior, DEPortLoopBehavior::InputLoop);
  DEPortModel *const mode = main.inputs[1];
  XCTAssertEqualObjects(mode.editorData.enumOptions, (@[ @"Add", @"Subtract", @"Multiply" ]));
  XCTAssertEqual(mode.defaultValue.integerValue, 1, @"the default is read as one of the new options");
  XCTAssertEqual(mode.loopBehavior, DEPortLoopBehavior::InputPassthrough);

  NSDictionary<NSString *, id> *const shorter = [self _edit:@[
    @{@"op" : @"editComponent", @"component" : prototype, @"inputs" : @ {@"Mode" : @ {@"options" : @[ @"Add" ]}}}
  ]
                                            measuringCanvas:NO];
  XCTAssertNil(shorter[@"error"], @"%@", shorter);
  XCTAssertEqual(
    [_modelController.composition documentComponentWithPrototype:prototype].inputs[1].defaultValue.integerValue,
    0,
    @"as the popover's enum editor, the default moves to the last option left");

  NSDictionary<NSString *, id> *const notEnum = [self _edit:@[
    @{@"op" : @"editComponent", @"component" : prototype, @"inputs" : @ {@"Input" : @ {@"options" : @[ @"A" ]}}}
  ]
                                            measuringCanvas:NO];
  XCTAssertTrue([DESafeString(notEnum[@"error"]) containsString:@"are for Enum ports"], @"%@", notEnum);
  NSDictionary<NSString *, id> *const onOutput =
    [self _edit:@[ @{
            @"op" : @"editComponent",
            @"component" : prototype,
            @"outputs" : @ {@"Output" : @ {@"loopBehavior" : @"Loop the Component"}}
          } ]
      measuringCanvas:NO];
  XCTAssertTrue([DESafeString(onOutput[@"error"]) containsString:@"only a component's inputs"], @"%@", onOutput);
}

- (void)test_editComponent_categoriesGroupALayerComponentsPorts
{
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTBasicLayerComponent("Card", 5000, 5010)
                                       .sublayer(DTRectangle(5100).size(DTSize(50, 50)))
                                       .input({.name = "A", .tag = 5001, .type = Type::FLOAT}, Value(1))
                                       .input({.name = "B", .tag = 5002, .type = Type::FLOAT}, Value(2))
                                       .input({.name = "C", .tag = 5003, .type = Type::FLOAT}, Value(3)))
                      .child(DTScreen(2000).child(DTLayerComponentInstance("Card", 6000)));
  [self _loadComposition:c];
  NSString *const prototype = _modelController.composition.documentComponents.anyObject.prototype;

  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{
            @"op" : @"editComponent",
            @"component" : prototype,
            @"inputs" : @ {@"A" : @ {@"category" : @"layout"}, @"C" : @ {@"category" : @"Style"}},
          } ]
      measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSArray<DEPortModel *> *const inputs = [_modelController.composition documentComponentWithPrototype:prototype].inputs;
  NSArray<NSString *> *const order = [[inputs map:^id(DEPortModel *port) {
    return port.name ?: @"";
  }] filter:^BOOL(NSString *name) {
    return [@[ @"A", @"B", @"C" ] containsObject:name];
  }];
  XCTAssertEqualObjects(
    order, (@[ @"B", @"A", @"C" ]), @"uncategorized first, then each category in the order it first appeared");
  DEPortModel *const a = [inputs de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return [port.name isEqualToString:@"A"];
  }];
  XCTAssertEqualObjects(a.editorData.category, @"Layout", @"capitalized, as the popover does");
}

/// A whole layer component in one call: Create Component around a Group, its ports, three rectangles colored by an Option
/// Picker driven by an Enum input, and a Sine / Cosine chain into an output. `as` on the new ports lets later operations
/// connect to the patches that publish them.
- (void)test_editComponent_buildsAWholeComponentInOneCall
{
  DTComposition c = DTComposition(1000).child(
    DTScreen(2000).child(DTGroup(3000).position(DTAbsolute(105, 171)).size(DTSize(134, 149))));
  [self _loadComposition:c];
  NSString *const group = [self _idOf:3000];

  NSArray<NSDictionary<NSString *, id> *> *const operations = @[
    @{@"op" : @"createComponent", @"ids" : @[ group ], @"name" : @"component1", @"as" : @"comp"},
    @{
      @"op" : @"editComponent",
      @"component" : @"$comp",
      @"addInputs" : @[
        @{
          @"name" : @"Style",
          @"type" : @"Enum",
          @"options" : @[ @"Grey", @"Red", @"Green", @"Blue", @"Cyan", @"Black" ],
          @"default" : @"Grey",
          @"category" : @"Extra",
          @"as" : @"style"
        },
        @{@"name" : @"Val", @"type" : @"Number", @"default" : @0, @"category" : @"Extra", @"as" : @"val"},
      ],
      @"addOutputs" : @[ @{@"name" : @"Salida", @"type" : @"Number", @"as" : @"salida"} ]
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : group,
      @"index" : @0,
      @"as" : @"r1"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : group,
      @"index" : @1,
      @"as" : @"r2"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : group,
      @"index" : @2,
      @"as" : @"r3"
    },
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.multiplexer", @"as" : @"picker"},
    @{@"op" : @"setType", @"container" : @"$comp", @"id" : @"$picker", @"type" : @"Color"},
    @{@"op" : @"setPortCount", @"container" : @"$comp", @"id" : @"$picker", @"inputs" : @7},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.sin", @"as" : @"sin"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.cos", @"as" : @"cos"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.div", @"as" : @"div"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.mul", @"as" : @"mul"},
    @{@"op" : @"setType", @"container" : @"$comp", @"id" : @"$div", @"type" : @"Number"},
    @{@"op" : @"setType", @"container" : @"$comp", @"id" : @"$mul", @"type" : @"Number"},
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$picker",
      @"inputs" : @ {
        @"Option" : @ {@"from" : @"$style.Out[0]"},
        @"In[1]" : @"#808080",
        @"In[2]" : @"#FF0000",
        @"In[3]" : @"#00FF00",
        @"In[4]" : @"#0000FF",
        @"In[5]" : @"#00FFFF",
        @"In[6]" : @"#000000"
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$sin",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$cos",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$div",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$sin.Out[0]"}, @"In[1]" : @ {@"from" : @"$cos.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$mul",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$div.Out[0]"}, @"In[1]" : @1000}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$salida",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r1",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @8, @"Y" : @107},
        @"Size" : @ {@"W" : @124, @"H" : @42},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r2",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @82, @"Y" : @0},
        @"Size" : @ {@"W" : @52, @"H" : @90},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r3",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @0, @"Y" : @0},
        @"Size" : @ {@"W" : @71, @"H" : @95},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
  ];
  NSDictionary<NSString *, id> *const result = [self _edit:operations measuringCanvas:YES];
  XCTAssertNil(result[@"error"], @"%@", result);

  DEComponent *const main =
    [_modelController.composition documentComponentWithPrototype:DESafeString(result[@"components"][@"comp"]) ?: @""];
  XCTAssertEqualObjects(main.name, @"component1");
  XCTAssertTrue(main.isLayer);
  NSArray<NSString *> * (^const names)(NSArray<DEPortModel *> *) = ^NSArray<NSString *> *(NSArray<DEPortModel *> *ports)
  {
    return [ports map:^id(DEPortModel *port) {
      return port.name ?: @"";
    }];
  };
  NSArray<NSString *> *const inputNames = names(main.inputs);
  XCTAssertEqualObjects([inputNames subarrayWithRange:NSMakeRange(inputNames.count - 2, 2)], (@[ @"Style", @"Val" ]));
  XCTAssertTrue([inputNames containsObject:@"Position"], @"Create Component's own ports stay");
  DEPortModel *const style = main.inputs[inputNames.count - 2];
  XCTAssertEqualObjects(style.editorData.enumOptions, (@[ @"Grey", @"Red", @"Green", @"Blue", @"Cyan", @"Black" ]));
  XCTAssertEqualObjects(style.editorData.category, @"Extra");
  XCTAssertEqualObjects(names(main.outputs), (@[ @"Salida" ]));

  DEPatchInstance * (^const patchFor)(NSString *) = ^DEPatchInstance *(NSString *name) {
    return [main findPatchWithIdentifier:[self _identifierOf:DESafeString(result[@"created"][name]) ?: @""
                                                 inContainer:main]];
  };
  DEPatchGraph *const graph = main.patchGraph;
  DEPatchInstance *const picker = patchFor(@"picker");
  XCTAssertEqual([graph findConnectionToInputPort:picker.inputs[0].identifier].fromPatch,
                 patchFor(@"style").identifier,
                 @"the Style input's patch drives the Option Picker");
  XCTAssertEqual([graph findConnectionToInputPort:patchFor(@"salida").inputs[0].identifier].fromPatch,
                 patchFor(@"mul").identifier,
                 @"× feeds the Salida output's patch");
  XCTAssertEqual([graph findConnectionToInputPort:patchFor(@"sin").inputs[0].identifier].fromPatch,
                 patchFor(@"val").identifier);
  XCTAssertEqual([graph findConnectionsFromOutputPort:picker.outputs[0].identifier].count,
                 3u,
                 @"the picker colors all three rectangles");
  XCTAssertEqual([main.layerHierarchy find:3000].sublayers.count, 3u);
}

/// component1 from an empty layer component: one call, no canvas, nothing measured.
- (void)test_groupingInsideAComponent_withoutTheCanvas_measuresTheRealSize
{
  DTComposition c = DTComposition(1000).child(DTScreen(2000));
  [self _loadComposition:c];

  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{
      @"op" : @"createComponent",
      @"kind" : @"layer",
      @"name" : @"Card",
      @"size" : @ {@"W" : @200, @"H" : @200},
      @"as" : @"card"
    },
    @{
      @"op" : @"add",
      @"container" : @"$card",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$card",
      @"index" : @0,
      @"as" : @"r"
    },
    @{
      @"op" : @"set",
      @"container" : @"$card",
      @"id" : @"$r",
      @"inputs" : @ {@"Position" : @ {@"X" : @20, @"Y" : @30}, @"Size" : @ {@"W" : @70, @"H" : @45}}
    },
    @{@"op" : @"groupLayers", @"container" : @"$card", @"ids" : @[ @"$r" ], @"as" : @"g"},
  ]
                                           measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertNil(result[@"notes"], @"the engine lays out the component's main, with what this call made: %@", result);
  DEComponent *const main =
    [_modelController.composition documentComponentWithPrototype:DESafeString(result[@"components"][@"card"]) ?: @""];
  DEPatchInstance *const group =
    [main findPatchWithIdentifier:[self _identifierOf:DESafeString(result[@"created"][@"g"]) ?: @"" inContainer:main]];
  XCTAssertNotNil(group, @"%@", result);
  DEValue *const size = _modelController.portValuesManager
                          .staticPortValues[@([group findInputPortWithTag:DELayerPortTag::Size].identifier)];
  XCTAssertEqualWithAccuracy(size.dimensionVec2Value.x.value, 70, 0.001);
  XCTAssertEqualWithAccuracy(size.dimensionVec2Value.y.value, 45, 0.001);
}

- (void)test_createComponent_withoutIds_buildsAWholeLayerComponentInOneCall_withoutTheCanvas
{
  DTComposition c = DTComposition(1000).child(DTScreen(2000));
  [self _loadComposition:c];

  NSArray<NSDictionary<NSString *, id> *> *const operations = @[
    @{
      @"op" : @"createComponent",
      @"kind" : @"layer",
      @"name" : @"component1",
      @"size" : @ {@"W" : @134, @"H" : @149},
      @"as" : @"comp"
    },
    @{
      @"op" : @"editComponent",
      @"component" : @"$comp",
      @"addInputs" : @[
        @{
          @"name" : @"Style",
          @"type" : @"Enum",
          @"options" : @[ @"Grey", @"Red", @"Green", @"Blue", @"Cyan", @"Black" ],
          @"default" : @"Grey",
          @"category" : @"Extra",
          @"as" : @"style"
        },
        @{@"name" : @"Val", @"type" : @"Number", @"default" : @0, @"category" : @"Extra", @"as" : @"val"},
      ],
      @"addOutputs" : @[ @{@"name" : @"Salida", @"type" : @"Number", @"as" : @"salida"} ]
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$comp",
      @"index" : @0,
      @"as" : @"r1"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$comp",
      @"index" : @1,
      @"as" : @"r2"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$comp",
      @"index" : @2,
      @"as" : @"r3"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.multiplexer",
      @"type" : @"Color",
      @"as" : @"picker"
    },
    @{@"op" : @"setPortCount", @"container" : @"$comp", @"id" : @"$picker", @"inputs" : @7},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.sin", @"as" : @"sin"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.cos", @"as" : @"cos"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.div", @"as" : @"div"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.mul", @"as" : @"mul"},
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$picker",
      @"inputs" : @ {
        @"Option" : @ {@"from" : @"$style.Out[0]"},
        @"In[1]" : @"#808080",
        @"In[2]" : @"#FF0000",
        @"In[3]" : @"#00FF00",
        @"In[4]" : @"#0000FF",
        @"In[5]" : @"#00FFFF",
        @"In[6]" : @"#000000"
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$sin",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$cos",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$div",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$sin.Out[0]"}, @"In[1]" : @ {@"from" : @"$cos.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$mul",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$div.Out[0]"}, @"In[1]" : @1000}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$salida",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r1",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @8, @"Y" : @107},
        @"Size" : @ {@"W" : @124, @"H" : @42},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r2",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @82, @"Y" : @0},
        @"Size" : @ {@"W" : @52, @"H" : @90},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r3",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @0, @"Y" : @0},
        @"Size" : @ {@"W" : @71, @"H" : @95},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
  ];
  NSDictionary<NSString *, id> *const result = [self _edit:operations measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertEqual(_modelController.composition.root.patchGraph.patches.count,
                 1u,
                 @"an empty component places no instance: only the Screen");

  DEComponent *const main =
    [_modelController.composition documentComponentWithPrototype:DESafeString(result[@"components"][@"comp"]) ?: @""];
  XCTAssertEqualObjects(main.name, @"component1");
  XCTAssertTrue(main.isLayer);
  NSArray<NSString *> *const inputNames = [main.inputs map:^id(DEPortModel *port) {
    return port.name ?: @"";
  }];
  XCTAssertEqualObjects(inputNames,
                        (@[ @"Enable", @"Position", @"Position Type", @"Anchor", @"Style", @"Val" ]),
                        @"the ports Create Component publishes, then the new ones");
  XCTAssertEqual(main.outputs.count, 1u);
  DELayer *const top = main.layerHierarchy.root.sublayers.firstObject;
  XCTAssertEqual(main.layerHierarchy.root.sublayers.count, 1u, @"one top Group");
  XCTAssertEqual(top.sublayers.count, 3u, @"the rectangles went in the top Group");
  DEPatchInstance *const group = [main findPatchWithIdentifier:top.identifier];
  XCTAssertEqualObjects(
    DESafeString(result[@"created"][@"comp"]),
    [[_modelController compactIdentifierRegistryForContainer:main] compactStringForIdentifier:top.identifier],
    @"inside the component, $comp is its top Group");
  XCTAssertEqualObjects(group.prototype, @"builtin.layer.layer");
  DEPortModel *const size = [group findInputPortWithTag:DELayerPortTag::Size];
  DEValue *const sizeValue = _modelController.portValuesManager.staticPortValues[@(size.identifier)];
  XCTAssertEqualWithAccuracy(sizeValue.dimensionVec2Value.x.value, 134, 0.001);
  XCTAssertEqualWithAccuracy(sizeValue.dimensionVec2Value.y.value, 149, 0.001);
  DEPatchInstance *const picker = [main
    findPatchWithIdentifier:[self _identifierOf:DESafeString(result[@"created"][@"picker"]) ?: @"" inContainer:main]];
  XCTAssertEqual(picker.typeVariant, DEValueType::COLOR);
  XCTAssertEqual([main.patchGraph findConnectionsFromOutputPort:picker.outputs[0].identifier].count, 3u);

  [_modelController.undoManager undo];
  XCTAssertEqual(_modelController.composition.documentComponents.count, 0u, @"one undo step removes it all");
}

/// An empty patch component, built in a call that is not stale while the user edits the root.
- (void)test_createComponent_withoutIds_isNotStaleAgainstTheRoot
{
  DTComposition c = DTComposition(1000).child(DTSplitter(Type::FLOAT, "Speed", 2000));
  [self _loadComposition:c];
  const uint64_t revision = _modelController.revision;
  NSDictionary<NSString *, id> *const userEdit =
    [self _edit:@[ @{@"op" : @"rename", @"id" : [self _idOf:2000], @"name" : @"Velocity"} ] measuringCanvas:NO];
  XCTAssertNil(userEdit[@"error"], @"%@", userEdit);

  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{
    @"revision" : @(revision),
    @"operations" : @[
      @{@"op" : @"createComponent", @"kind" : @"patch", @"name" : @"Doubler", @"as" : @"d"},
      @{
        @"op" : @"editComponent",
        @"component" : @"$d",
        @"addInputs" : @[ @{@"name" : @"In", @"as" : @"in"} ],
        @"addOutputs" : @[ @{@"name" : @"Out", @"as" : @"out"} ]
      },
      @{@"op" : @"add", @"container" : @"$d", @"prototype" : @"builtin.math.mul", @"as" : @"mul"},
      @{
        @"op" : @"set",
        @"container" : @"$d",
        @"id" : @"$mul",
        @"inputs" : @ {@"In[0]" : @ {@"from" : @"$in.Out[0]"}, @"In[1]" : @2}
      },
      @{@"op" : @"set", @"container" : @"$d", @"id" : @"$out", @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}}},
    ]
  }
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  XCTAssertNil(answer[@"error"], @"the root changed, but this call only builds a new component: %@", answer);
  DEComponent *const doubler =
    [_modelController.composition documentComponentWithPrototype:DESafeString(answer[@"components"][@"d"]) ?: @""];
  XCTAssertFalse(doubler.isLayer);
  XCTAssertEqual(doubler.inputs.count, 1u);
  XCTAssertEqual(doubler.outputs.count, 1u);
  NSDictionary<NSString *, id> *const noKind = [self _edit:@[ @{@"op" : @"createComponent", @"name" : @"X"} ]
                                           measuringCanvas:NO];
  XCTAssertTrue([DESafeString(noKind[@"error"]) containsString:@"needs `kind`"], @"%@", noKind);
}

/// Components built in a call are placed by `add` in the same call, as the picker places Document Components.
- (void)test_add_placesInstancesOfTheDocumentsComponents
{
  DTComposition c = DTComposition(1000).child(DTScreen(2000)).child(DTSplitter(Type::FLOAT, "Feed", 7000));
  [self _loadComposition:c];
  NSString *const screen = [self _idOf:2000];
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"createComponent", @"kind" : @"patch", @"name" : @"Doubler", @"as" : @"d"},
    @{
      @"op" : @"editComponent",
      @"component" : @"$d",
      @"addInputs" : @[ @{@"name" : @"In", @"as" : @"in"} ],
      @"addOutputs" : @[ @{@"name" : @"Out", @"as" : @"out"} ]
    },
    @{@"op" : @"add", @"container" : @"$d", @"prototype" : @"builtin.math.mul", @"as" : @"mul"},
    @{
      @"op" : @"set",
      @"container" : @"$d",
      @"id" : @"$mul",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$in.Out[0]"}, @"In[1]" : @2}
    },
    @{@"op" : @"set", @"container" : @"$d", @"id" : @"$out", @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}}},
    @{
      @"op" : @"createComponent",
      @"kind" : @"layer",
      @"name" : @"Card",
      @"size" : @ {@"W" : @100, @"H" : @60},
      @"as" : @"card"
    },
    @{@"op" : @"add", @"prototype" : @"$d", @"as" : @"doubler"},
    @{
      @"op" : @"set",
      @"id" : @"$doubler",
      @"inputs" : @ {@"In" : @ {@"from" : [[self _idOf:7000] stringByAppendingString:@".Out[0]"]}}
    },
    @{@"op" : @"add", @"prototype" : @"$card", @"parent" : screen, @"index" : @0, @"as" : @"card1"},
    @{@"op" : @"add", @"prototype" : @"$card", @"parent" : screen, @"index" : @1, @"as" : @"card2"},
    @{@"op" : @"set", @"id" : @"$card2", @"inputs" : @ {@"Position" : @ {@"X" : @20, @"Y" : @90}}},
  ]
                                           measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEComposition *const composition = _modelController.composition;
  NSString *const doublerPrototype = DESafeString(result[@"components"][@"d"]) ?: @"";
  NSString *const cardPrototype = DESafeString(result[@"components"][@"card"]) ?: @"";
  DEPatchInstance *const doubler = [self _rootPatchWithShortID:DESafeString(result[@"created"][@"doubler"]) ?: @""];
  XCTAssertEqualObjects(doubler.prototype, doublerPrototype);
  XCTAssertEqualObjects(doubler.inputs.firstObject.name, @"In");
  XCTAssertEqual(
    [composition.root.patchGraph findConnectionToInputPort:doubler.inputs.firstObject.identifier].fromPatch,
    7000u,
    @"Feed feeds it");
  DEPatchInstance *const card2 = [self _rootPatchWithShortID:DESafeString(result[@"created"][@"card2"]) ?: @""];
  XCTAssertEqualObjects(card2.prototype, cardPrototype);
  XCTAssertTrue(card2.isLayer);
  XCTAssertEqual([composition.root.layerHierarchy find:2000].sublayers.count, 2u, @"both cards are in the Screen");

  NSDictionary<NSString *, id> *const cycle =
    [self _edit:@[ @{@"op" : @"add", @"container" : doublerPrototype, @"prototype" : doublerPrototype} ]
      measuringCanvas:NO];
  XCTAssertTrue(
    [DESafeString(cycle[@"error"]) containsString:@"cannot go in"], @"a component cannot hold itself: %@", cycle);
  NSDictionary<NSString *, id> *const typed =
    [self _edit:@[ @{@"op" : @"add", @"prototype" : doublerPrototype, @"type" : @"Number"} ] measuringCanvas:NO];
  XCTAssertTrue([DESafeString(typed[@"error"]) containsString:@"leave out `type`"], @"%@", typed);
}

/// A single Group becomes the component's top layer as it is, so nothing is measured: no canvas, even right after `add`.
- (void)test_createComponent_ofOneGroup_needsNoCanvas
{
  DTComposition c =
    DTComposition(1000).child(DTScreen(2000).child(DTGroup(3000).size(DTSize(134, 149)).child(DTRectangle(3100))));
  [self _loadComposition:c];
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"add", @"prototype" : @"builtin.layer.rectangle", @"parent" : [self _idOf:3000], @"index" : @0},
    @{@"op" : @"createComponent", @"ids" : @[ [self _idOf:3000] ], @"name" : @"Card", @"as" : @"card"},
  ]
                                           measuringCanvas:NO];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEComponent *const main =
    [_modelController.composition documentComponentWithPrototype:DESafeString(result[@"components"][@"card"]) ?: @""];
  DELayer *const top = main.layerHierarchy.root.sublayers.firstObject;
  XCTAssertEqual(top.identifier, 3000u, @"the Group itself is the top layer, not a new group around it");
  XCTAssertEqual(top.sublayers.count, 2u);
}

@end

NS_ASSUME_NONNULL_END
