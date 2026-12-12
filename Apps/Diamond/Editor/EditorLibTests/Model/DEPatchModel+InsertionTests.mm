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

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEInsertionModel+LayerGroupingMutations.h>
#import <EditorLib/DEInsertionModel+LocalComponents.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorModel/DEModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Engine/builtins/BouncyPatch.h>
#import <Engine/builtins/ClassicAnimationPatch.h>
#import <Engine/builtins/splitter.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchInstance+JS.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchPrototypeNameLookup.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEResourceInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtin_to_prototype.h>
#import <diamond/foundation/builtins_generated.h>
#import <diamond/foundation/layer_ports.h>

using namespace diamond::engine;

@interface PatchInsertionTestsWithLibrary : DERealBuiltinTestCase {
  DEDeviceInfo *_device;
  DEPortBindingsState *_mockBindingState;
  DEEditorConnectionManager *_mockConnectionManager;
  id<DEMainLookup> _mockMainLookup;
}
@end

@implementation PatchInsertionTestsWithLibrary

- (void)setUp
{
  [super setUp];
  _device = [DEDeviceInfo genericDeviceWithName:@"TestDevice"
                                          scale:1
                                     screenSize:CGSizeMake(375, 667)
                               deviceIdentifier:nil];

  _mockBindingState = OCMClassMock([DEPortBindingsState class]);
  DEPortValuesManager *pvm = OCMClassMock([DEPortValuesManager class]);
  _mockConnectionManager = [[DEEditorConnectionManager alloc] initWithPortValuesManager:pvm];
  _mockMainLookup = OCMProtocolMock(@protocol(DEMainLookup));
}

#pragma mark - Grouping

#pragma mark - Tests: patchAndValuesForRoot:afterGroupingNormalPatchIdentifiers:group: Tests

- (void)testGroupNormalPatchesGroupOnlyPatchInRoot
{
  // ( [1000] ) => ( [GROUP] )
  // ^
  // [1000]

  NSDictionary *patchConfig = @{
    @1000 : @ {},
  };
  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:patchConfig]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(group);

  DERoot *expectedPatch = [DERoot _fakeRoot:@{@(group.identifier) : @ {@"subpatches" : patchConfig}}];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupAllPatchesInRoot
{
  // ( [1000]  [2000]  [3000] ) => ( [GROUP] )
  // ^
  // [1000]  [2000]  [3000]

  NSDictionary *patchConfig = @{
    @1000 : @ {},
    @2000 : @ {},
    @3000 : @ {},
  };
  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:patchConfig]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000, @2000, @3000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);

  DERoot *expectedPatch = [DERoot _fakeRoot:@{@(group.identifier) : @ {@"subpatches" : patchConfig}}];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupOnePatchOfManyInRoot
{
  // ( [1000] )  [2000]  [3000] => ( [GROUP] )  [2000]  [3000]
  // ^
  // [1000]
  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                                               @1000 : @ {},
                                               @2000 : @ {},
                                               @3000 : @ {},
                                             }]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @(group.identifier) : @ {
      @"subpatches" : @ {
        @1000 : @ {},
      },
    },
    @2000 : @ {},
    @3000 : @ {},
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupSomePatchesOfManyInRoot
{
  // ( [1000]  [2000] )  [3000] => ( [GROUP] )  [3000]
  // ^
  // [1000]  [2000]

  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                                               @1000 : @ {},
                                               @2000 : @ {},
                                               @3000 : @ {},
                                             }]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000, @2000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @(group.identifier) : @ {
      @"subpatches" : @ {@1000 : @ {}, @2000 : @ {}},
    },
    @3000 : @ {},
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupPatchWithIncomingConnection
{
  // [1000]--( [2000] ) => [1000]--( [GROUP] )
  // ^
  // [2000]

  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                                               @1000 : @ {
                                                 @"outputs" : @[
                                                   @1101,
                                                 ],
                                               },
                                               @2000 : @ {
                                                 @"inputs" : @[
                                                   @2001,
                                                 ],
                                               },
                                               @"conns" : @ {
                                                 @2001 : @1101,
                                               },
                                             }]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @2000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(group);

  XCTAssertEqual(group.inputs.count, 1);
  DEIdentifier groupInput = ([group.inputs firstObject]).identifier;

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @(group.identifier) : @ {
      @"inputs" : @[
        @(groupInput),
      ],
      @"subpatches" : @ {
        @2000 : @ {
          @"inputs" : @[ @2001 ],
        },
        @"conns" : @ {
          @2001 : @(groupInput),
        },
      },
    },
    @1000 : @ {
      @"outputs" : @[
        @1101,
      ],
    },
    @"conns" : @ {
      @(groupInput) : @1101,
    },
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupPatchWithCircularDependency
{
  // Output from 2000 gets piped back into the input to 1000
  // +---------------+      +----------+
  // [1000]--( [2000] )-+ => [1000]--( [GROUP] )
  // ^
  // [2000]

  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                                               @1000 : @ {
                                                 @"inputs" : @[
                                                   @1101,
                                                 ],
                                                 @"outputs" : @[
                                                   @1102,
                                                 ],
                                               },
                                               @2000 : @ {
                                                 @"inputs" : @[
                                                   @2001,
                                                 ],
                                                 @"outputs" : @[
                                                   @2002,
                                                 ],
                                               },
                                               @"conns" : @ {
                                                 @2001 : @1102,
                                                 @1101 : @2002,
                                               },
                                             }]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @2000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(group);

  XCTAssertEqual(group.inputs.count, 1);
  XCTAssertEqual(group.outputs.count, 1);
  DEIdentifier groupInput = ([group.inputs firstObject]).identifier;
  DEIdentifier groupOutput = ([group.outputs firstObject]).identifier;

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @(group.identifier) : @ {
      @"inputs" : @[
        @(groupInput),
      ],
      @"outputs" : @[
        @(groupOutput),
      ],
      @"subpatches" : @ {
        @2000 : @ {
          @"inputs" : @[ @2001 ],
          @"outputs" : @[ @2002 ],
        },
        @"conns" : @ {@2001 : @(groupInput), @(groupOutput) : @2002},
      },
    },
    @1000 : @ {
      @"inputs" : @[
        @1101,
      ],
      @"outputs" : @[
        @1102,
      ],
    },
    @"conns" : @ {@(groupInput) : @1102, @1101 : @(groupOutput)},
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupPatchWithOutgoingConnection
{
  // ( [1000] )--[2000] => ( [GROUP] )--[2000]
  // ^
  // [1000]

  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                                               @1000 : @ {
                                                 @"outputs" : @[
                                                   @1101,
                                                 ],
                                               },
                                               @2000 : @ {
                                                 @"inputs" : @[
                                                   @2001,
                                                 ],
                                               },
                                               @"conns" : @ {
                                                 @2001 : @1101,
                                               },
                                             }]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(group);

  XCTAssertEqual(group.outputs.count, 1);
  DEIdentifier groupOutput = ([group.outputs firstObject]).identifier;

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @(group.identifier) : @ {
      @"outputs" : @[
        @(groupOutput),
      ],
      @"subpatches" : @ {
        @1000 : @ {
          @"outputs" : @[ @1101 ],
        },
        @"conns" : @ {
          @(groupOutput) : @1101,
        },
      },
    },
    @2000 : @ {
      @"inputs" : @[
        @2001,
      ],
    },
    @"conns" : @ {
      @2001 : @(groupOutput),
    },
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupPatchWithIncomingAndOutgoingConnections
{
  // [1000]--( [2000] )--[3000] => [1000]--( [GROUP] )--[3000]
  // ^
  // [2000]

  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                                               @1000 : @ {
                                                 @"outputs" : @[
                                                   @1101,
                                                 ],
                                               },
                                               @2000 : @ {
                                                 @"inputs" : @[ @2001 ],
                                                 @"outputs" : @[
                                                   @2101,
                                                 ],
                                               },
                                               @3000 : @ {
                                                 @"inputs" : @[ @3001 ],
                                               },
                                               @"conns" : @ {
                                                 @2001 : @1101,
                                                 @3001 : @2101,
                                               },
                                             }]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @2000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(group);

  XCTAssertEqual(group.inputs.count, 1);
  DEIdentifier groupInput = ([group.inputs firstObject]).identifier;

  XCTAssertEqual(group.outputs.count, 1);
  DEIdentifier groupOutput = ([group.outputs firstObject]).identifier;

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"outputs" : @[ @1101 ],
    },
    @(group.identifier) : @ {
      @"inputs" : @[
        @(groupInput),
      ],
      @"outputs" : @[
        @(groupOutput),
      ],
      @"subpatches" : @ {
        @2000 : @ {
          @"inputs" : @[ @2001 ],
          @"outputs" : @[ @2101 ],
        },
        @"conns" : @ {
          @2001 : @(groupInput),
          @(groupOutput) : @2101,
        },
      },
    },
    @3000 : @ {
      @"inputs" : @[
        @3001,
      ],
    },
    @"conns" : @ {
      @(groupInput) : @1101,
      @3001 : @(groupOutput),
    },
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

- (void)testGroupNormalPatchesGroupPatchWithInternalConnections
{
  // ( [1000]--[2000] ) => ( [GROUP] )
  // ^
  // [1000]--[2000]

  NSDictionary *patchConfig = @{
    @1000 : @ {
      @"outputs" : @[
        @1101,
      ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
    },
    @"conns" : @ {
      @2001 : @1101,
    },
  };
  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:patchConfig]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000, @2000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *group = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(group);

  DERoot *expectedPatch = [DERoot _fakeRoot:@{
    @(group.identifier) : @ {
      @"subpatches" : patchConfig,
    },
  }];

  DEInsertionModel *expected = [DEInsertionModel modelWithPatch:expectedPatch
                                                         values:nil
                                            focusAfterInsertion:[DEEditorFocus graphPatch:group.identifier]];
  XCTAssertTrue([DEInsertionModel _insertionModel:result.insertionModel isEqualToInsertionModel:expected]);
}

#pragma mark - Tests: patchAndValuesForRoot:afterGroupingLayerPatchIdentifiers:usingPatchLibrary:defaultGroupLayerPortValues:graphPortValues:group: Tests

#pragma mark - Layer Grouping Helper

- (DEBuiltinInstance *)fillLayerWithIdentifier:(DEIdentifier)identifier
{
  return [DEBuiltinInstance modelWithIdentifier:identifier
                                        builtin:7004 /* COLOR_FILL_LAYER */
                                      prototype:@"builtin.layer.fill"
                             componentReference:[DComponentReference emptyBecauseNotAComponent]
                                           type:DEPatchTypeLayer
                                           name:[NSString stringWithFormat:@"Fill Layer %llu", identifier]
                                         inputs:@[]
                                        outputs:@[]
                                     patchGraph:[DEPatchGraph empty]
                                 layerHierarchy:nil
                                     editorData:nil
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

- (DEInsertionModel *)groupLayersInModel:(DEInsertionModel *)model layerIds:(NSArray<NSNumber *> *)layerIds
{
  // NOLINTNEXTLINE(clang-analyzer-nullability.NullPassedToNonnull)
  return [model groupLayers:layerIds
                     device:_device
               patchLibrary:self.patchLibrary
            graphPortValues:@{}
              bindingsState:_mockBindingState
          rendererInspector:nil
             fitToContainer:NO
          skipRepositioning:YES
               enableLayout:NO
                 mainLookup:_mockMainLookup];
}

- (void)testGroupLayerPatchesGroupOnlyLayer
{
  // L[0]          =>   L[0]
  // ( L[1000] )        L[GROUP]
  // ^                    L[1000]
  // Group the only layer in the document

  DEBuiltinInstance *fillLayer = [self fillLayerWithIdentifier:1000];

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                               sublayers:@[ [DELayer modelWithIdentifier:1000
                                                                               sublayers:@[]
                                                                            maskedLayers:@[]] ]
                                            maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                   patchGraph:[DEPatchGraph patchGraphWithPatches:@[ fillLayer ] connections:@[]]
                               layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  DEInsertionModel *result = [self groupLayersInModel:root layerIds:@[ @1000 ]];

  XCTAssertNotNil(result, @"Grouping should return a valid model");

  // The layer hierarchy should have 1 sublayer at the root level (the new group)
  XCTAssertEqual(result.patch.layerHierarchy.root.sublayers.count, 1, @"Root should have 1 sublayer (the group)");

  DELayer *groupLayer = result.patch.layerHierarchy.root.sublayers.firstObject;
  XCTAssertNotEqual(groupLayer.identifier, 1000, @"The group layer should have a new identifier");

  // The group should contain the original layer
  XCTAssertEqual(groupLayer.sublayers.count, 1, @"Group should contain 1 sublayer");
  XCTAssertEqual(groupLayer.sublayers.firstObject.identifier, 1000, @"Group should contain the original layer");

  // Verify the patch graph still contains the original layer
  DEPatchInstance *layerPatch = [result.patch findPatchWithIdentifier:1000];
  XCTAssertNotNil(layerPatch, @"Original layer patch should still exist");
}

- (void)testGroupLayerPatchesGroupAllLayers
{
  // L[0]                =>   L[0]
  // ( L[1000]                L[GROUP]
  //   L[2000]                  L[1000]
  //   L[3000] )                L[2000]
  // ^                          L[3000]
  // Group all layers together

  DEBuiltinInstance *fillLayer1 = [self fillLayerWithIdentifier:1000];
  DEBuiltinInstance *fillLayer2 = [self fillLayerWithIdentifier:2000];
  DEBuiltinInstance *fillLayer3 = [self fillLayerWithIdentifier:3000];

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                               sublayers:@[
                                                 [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:3000 sublayers:@[] maskedLayers:@[]]
                                               ]
                                            maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot
                     rootWithIdentifier:DEIdentifierInvalid
                             patchGraph:[DEPatchGraph patchGraphWithPatches:@[ fillLayer1, fillLayer2, fillLayer3 ]
                                                                connections:@[]]
                         layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  DEInsertionModel *result = [self groupLayersInModel:root layerIds:@[ @1000, @2000, @3000 ]];

  XCTAssertNotNil(result, @"Grouping should return a valid model");

  // The layer hierarchy should have 1 sublayer at the root level (the new group)
  XCTAssertEqual(result.patch.layerHierarchy.root.sublayers.count, 1, @"Root should have 1 sublayer (the group)");

  DELayer *groupLayer = result.patch.layerHierarchy.root.sublayers.firstObject;

  // The group should contain all 3 original layers
  XCTAssertEqual(groupLayer.sublayers.count, 3, @"Group should contain 3 sublayers");

  NSSet<NSNumber *> *expectedIdentifiers = [NSSet setWithArray:@[ @1000, @2000, @3000 ]];
  NSMutableSet<NSNumber *> *actualIdentifiers = [NSMutableSet set];
  for (DELayer *sublayer in groupLayer.sublayers) {
    [actualIdentifiers addObject:@(sublayer.identifier)];
  }
  XCTAssertEqualObjects(actualIdentifiers, expectedIdentifiers, @"Group should contain all original layers");
}

- (void)testGroupLayerPatchesGroupOneLayerOfMany
{
  // L[0]                =>   L[0]
  // ( L[1000] )              L[GROUP]
  //   L[2000]                  L[1000]
  //   L[3000]                L[2000]
  // ^                        L[3000]
  // Group only one layer, leave others as siblings

  DEBuiltinInstance *fillLayer1 = [self fillLayerWithIdentifier:1000];
  DEBuiltinInstance *fillLayer2 = [self fillLayerWithIdentifier:2000];
  DEBuiltinInstance *fillLayer3 = [self fillLayerWithIdentifier:3000];

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                               sublayers:@[
                                                 [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:3000 sublayers:@[] maskedLayers:@[]]
                                               ]
                                            maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot
                     rootWithIdentifier:DEIdentifierInvalid
                             patchGraph:[DEPatchGraph patchGraphWithPatches:@[ fillLayer1, fillLayer2, fillLayer3 ]
                                                                connections:@[]]
                         layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  DEInsertionModel *result = [self groupLayersInModel:root layerIds:@[ @1000 ]];

  XCTAssertNotNil(result, @"Grouping should return a valid model");

  // The layer hierarchy should have 3 sublayers at the root level (1 group + 2 ungrouped layers)
  XCTAssertEqual(
    result.patch.layerHierarchy.root.sublayers.count, 3, @"Root should have 3 sublayers (group + 2 remaining layers)");

  // Find the group layer (the one that contains layer 1000)
  DELayer *groupLayer = nil;
  for (DELayer *sublayer in result.patch.layerHierarchy.root.sublayers) {
    if (sublayer.sublayers.count > 0 && sublayer.sublayers.firstObject.identifier == 1000) {
      groupLayer = sublayer;
      break;
    }
  }
  XCTAssertNotNil(groupLayer, @"Should find the group containing layer 1000");
  XCTAssertEqual(groupLayer.sublayers.count, 1, @"Group should contain only 1 sublayer");

  // Verify layers 2000 and 3000 are still at root level (as siblings to the group)
  BOOL found2000 = NO;
  BOOL found3000 = NO;
  for (DELayer *sublayer in result.patch.layerHierarchy.root.sublayers) {
    if (sublayer.identifier == 2000) {
      found2000 = YES;
    }
    if (sublayer.identifier == 3000) {
      found3000 = YES;
    }
  }
  XCTAssertTrue(found2000, @"Layer 2000 should remain at root level");
  XCTAssertTrue(found3000, @"Layer 3000 should remain at root level");
}

- (void)testGroupLayerPatchesGroupSomeLayersOfMany
{
  // L[0]                     =>   L[0]
  // ( L[1000]                     L[GROUP]
  //   L[2000] )                     L[1000]
  //   L[3000]                       L[2000]
  //   L[4000]                     L[3000]
  // ^                             L[4000]
  // Group some layers, leave others as siblings

  DEBuiltinInstance *fillLayer1 = [self fillLayerWithIdentifier:1000];
  DEBuiltinInstance *fillLayer2 = [self fillLayerWithIdentifier:2000];
  DEBuiltinInstance *fillLayer3 = [self fillLayerWithIdentifier:3000];
  DEBuiltinInstance *fillLayer4 = [self fillLayerWithIdentifier:4000];

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                               sublayers:@[
                                                 [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:3000 sublayers:@[] maskedLayers:@[]],
                                                 [DELayer modelWithIdentifier:4000 sublayers:@[] maskedLayers:@[]]
                                               ]
                                            maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot
                     rootWithIdentifier:DEIdentifierInvalid
                             patchGraph:[DEPatchGraph
                                          patchGraphWithPatches:@[ fillLayer1, fillLayer2, fillLayer3, fillLayer4 ]
                                                    connections:@[]]
                         layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  DEInsertionModel *result = [self groupLayersInModel:root layerIds:@[ @1000, @2000 ]];

  XCTAssertNotNil(result, @"Grouping should return a valid model");

  // The layer hierarchy should have 3 sublayers at the root level (1 group + 2 ungrouped layers)
  XCTAssertEqual(
    result.patch.layerHierarchy.root.sublayers.count, 3, @"Root should have 3 sublayers (group + 2 remaining layers)");

  // Find the group layer (the one that contains layers 1000 and 2000)
  DELayer *groupLayer = nil;
  for (DELayer *sublayer in result.patch.layerHierarchy.root.sublayers) {
    if (sublayer.sublayers.count == 2) {
      NSSet<NSNumber *> *sublayerIds =
        [NSSet setWithArray:@[ @(sublayer.sublayers[0].identifier), @(sublayer.sublayers[1].identifier) ]];
      if ([sublayerIds isEqualToSet:[NSSet setWithArray:@[ @1000, @2000 ]]]) {
        groupLayer = sublayer;
        break;
      }
    }
  }
  XCTAssertNotNil(groupLayer, @"Should find the group containing layers 1000 and 2000");
  XCTAssertEqual(groupLayer.sublayers.count, 2, @"Group should contain 2 sublayers");

  // Verify layers 3000 and 4000 are still at root level
  BOOL found3000 = NO;
  BOOL found4000 = NO;
  for (DELayer *sublayer in result.patch.layerHierarchy.root.sublayers) {
    if (sublayer.identifier == 3000) {
      found3000 = YES;
    }
    if (sublayer.identifier == 4000) {
      found4000 = YES;
    }
  }
  XCTAssertTrue(found3000, @"Layer 3000 should remain at root level");
  XCTAssertTrue(found4000, @"Layer 4000 should remain at root level");
}

- (void)testGroupLayerPatchesWithinExistingGroup
{
  // L[0]                        =>   L[0]
  //   L[GROUP_1]                       L[GROUP_1]
  //     ( L[1000]                        L[GROUP_2]
  //       L[2000] )                        L[1000]
  //       L[3000]                          L[2000]
  // ^                                    L[3000]
  // Group layers that are already inside an existing group

  DEBuiltinInstance *fillLayer1 = [self fillLayerWithIdentifier:1000];
  DEBuiltinInstance *fillLayer2 = [self fillLayerWithIdentifier:2000];
  DEBuiltinInstance *fillLayer3 = [self fillLayerWithIdentifier:3000];
  DEBuiltinInstance *groupLayer = [DEBuiltinInstance modelWithIdentifier:500
                                                                 builtin:7000 /* LAYER */
                                                               prototype:@"builtin.layer"
                                                      componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                                    type:DEPatchTypeLayer
                                                                    name:@"Group 1"
                                                                  inputs:@[]
                                                                 outputs:@[]
                                                              patchGraph:[DEPatchGraph empty]
                                                          layerHierarchy:nil
                                                              editorData:nil
                                                     replaceableBuiltins:nil
                                                        isPatchEphemeral:NO];

  DELayer *hierarchyModel = [DELayer
    modelWithIdentifier:0
              sublayers:@[ [DELayer modelWithIdentifier:500
                                              sublayers:@[
                                                [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                                [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                                                [DELayer modelWithIdentifier:3000 sublayers:@[] maskedLayers:@[]]
                                              ]
                                           maskedLayers:@[]] ]
           maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot
                     rootWithIdentifier:DEIdentifierInvalid
                             patchGraph:[DEPatchGraph
                                          patchGraphWithPatches:@[ fillLayer1, fillLayer2, fillLayer3, groupLayer ]
                                                    connections:@[]]
                         layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  DEInsertionModel *result = [self groupLayersInModel:root layerIds:@[ @1000, @2000 ]];

  XCTAssertNotNil(result, @"Grouping should return a valid model");

  // The root should still have 1 sublayer (the original group 500)
  XCTAssertEqual(result.patch.layerHierarchy.root.sublayers.count, 1, @"Root should still have 1 sublayer");
  XCTAssertEqual(
    result.patch.layerHierarchy.root.sublayers.firstObject.identifier, 500, @"Original group should still be at root");

  // The original group should now have 2 sublayers (new nested group + layer 3000)
  DELayer *originalGroup = result.patch.layerHierarchy.root.sublayers.firstObject;
  XCTAssertEqual(
    originalGroup.sublayers.count, 2, @"Original group should have 2 sublayers (nested group + layer 3000)");

  // Find layer 3000 - it should still be a direct child of group 500
  BOOL found3000 = NO;
  for (DELayer *sublayer in originalGroup.sublayers) {
    if (sublayer.identifier == 3000) {
      found3000 = YES;
      break;
    }
  }
  XCTAssertTrue(found3000, @"Layer 3000 should still be a direct child of original group");

  // Find the nested group containing 1000 and 2000
  DELayer *nestedGroup = nil;
  for (DELayer *sublayer in originalGroup.sublayers) {
    if (sublayer.sublayers.count == 2) {
      nestedGroup = sublayer;
      break;
    }
  }
  XCTAssertNotNil(nestedGroup, @"Should find nested group with 2 sublayers");
  XCTAssertNotEqual(nestedGroup.identifier, 500, @"Nested group should have a different identifier than original");

  // Verify nested group contains layers 1000 and 2000
  NSSet<NSNumber *> *expectedNested = [NSSet setWithArray:@[ @1000, @2000 ]];
  NSMutableSet<NSNumber *> *actualNested = [NSMutableSet set];
  for (DELayer *sublayer in nestedGroup.sublayers) {
    [actualNested addObject:@(sublayer.identifier)];
  }
  XCTAssertEqualObjects(actualNested, expectedNested, @"Nested group should contain layers 1000 and 2000");
}

- (void)testGroupLayerPatchesAcrossExistingGroups
{
  // L[0]                        =>   L[0]
  //   L[GROUP_A]                       L[NEW_GROUP]
  //     ( L[1000] )                      L[1000]
  //   L[GROUP_B]                         L[2000]
  //     ( L[2000] )                    L[GROUP_A] (empty or removed)
  // ^                                  L[GROUP_B] (empty or removed)
  // Group layers from different parent groups - creates new group at common ancestor

  DEBuiltinInstance *fillLayer1 = [self fillLayerWithIdentifier:1000];
  DEBuiltinInstance *fillLayer2 = [self fillLayerWithIdentifier:2000];
  DEBuiltinInstance *groupLayerA =
    [DEBuiltinInstance modelWithIdentifier:500
                                   builtin:7000 /* LAYER */
                                 prototype:@"builtin.layer"
                        componentReference:[DComponentReference emptyBecauseNotAComponent]
                                      type:DEPatchTypeLayer
                                      name:@"Group A"
                                    inputs:@[]
                                   outputs:@[]
                                patchGraph:[DEPatchGraph empty]
                            layerHierarchy:nil
                                editorData:nil
                       replaceableBuiltins:nil
                          isPatchEphemeral:NO];
  DEBuiltinInstance *groupLayerB =
    [DEBuiltinInstance modelWithIdentifier:600
                                   builtin:7000 /* LAYER */
                                 prototype:@"builtin.layer"
                        componentReference:[DComponentReference emptyBecauseNotAComponent]
                                      type:DEPatchTypeLayer
                                      name:@"Group B"
                                    inputs:@[]
                                   outputs:@[]
                                patchGraph:[DEPatchGraph empty]
                            layerHierarchy:nil
                                editorData:nil
                       replaceableBuiltins:nil
                          isPatchEphemeral:NO];

  DELayer *hierarchyModel = [DELayer
    modelWithIdentifier:0
              sublayers:@[
                [DELayer modelWithIdentifier:500
                                   sublayers:@[ [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]] ]
                                maskedLayers:@[]],
                [DELayer modelWithIdentifier:600
                                   sublayers:@[ [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]] ]
                                maskedLayers:@[]]
              ]
           maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot
                     rootWithIdentifier:DEIdentifierInvalid
                             patchGraph:[DEPatchGraph
                                          patchGraphWithPatches:@[ fillLayer1, fillLayer2, groupLayerA, groupLayerB ]
                                                    connections:@[]]
                         layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  DEInsertionModel *result = [self groupLayersInModel:root layerIds:@[ @1000, @2000 ]];

  XCTAssertNotNil(result, @"Grouping should return a valid model");

  // Use the proper pattern to find the group containing the grouped layers
  // Find the parent group of layer 1000 after grouping
  DELayer *layer1000InHierarchy = [result.patch.layerHierarchy find:1000];
  XCTAssertNotNil(layer1000InHierarchy, @"Layer 1000 should exist in hierarchy");

  DELayer *newGroup = [result.patch.layerHierarchy findParentOfLayerWithIdentifier:1000];
  XCTAssertNotNil(newGroup, @"Should find parent group containing layer 1000");

  // Verify both layers are now in the same parent group
  DELayer *parent2000 = [result.patch.layerHierarchy findParentOfLayerWithIdentifier:2000];
  XCTAssertNotNil(parent2000, @"Should find parent group containing layer 2000");
  XCTAssertEqual(newGroup.identifier, parent2000.identifier, @"Both layers should have the same parent group");

  // Verify both layers are now siblings in the new group
  NSSet<NSNumber *> *expectedLayers = [NSSet setWithArray:@[ @1000, @2000 ]];
  NSMutableSet<NSNumber *> *actualLayers = [NSMutableSet set];
  for (DELayer *sublayer in newGroup.sublayers) {
    if (sublayer.identifier == 1000 || sublayer.identifier == 2000) {
      [actualLayers addObject:@(sublayer.identifier)];
    }
  }
  XCTAssertEqualObjects(actualLayers, expectedLayers, @"New group should contain both layers 1000 and 2000");

  // Verify both layer patches still exist
  DEPatchInstance *layer1000 = [result.patch findPatchWithIdentifier:1000];
  DEPatchInstance *layer2000 = [result.patch findPatchWithIdentifier:2000];
  XCTAssertNotNil(layer1000, @"Layer 1000 patch should still exist");
  XCTAssertNotNil(layer2000, @"Layer 2000 patch should still exist");
}

#pragma mark - Tests: rootModelByCreatingComponent:currentRoot:usingPatchLibrary:defaultGroupLayerPortValues:graphPortValues:group:

- (DEBuiltinInstance *)layerGroupPrototype
{
  return [DEBuiltinInstance modelWithIdentifier:123456
                                        builtin:7000 /* LAYER */
                                      prototype:@"builtin.layer"
                             componentReference:[DComponentReference emptyBecauseNotAComponent]
                                           type:DEPatchTypeLayer
                                           name:@"Group Layer"
                                         inputs:@[]
                                        outputs:@[]
                                     patchGraph:[DEPatchGraph empty]
                                 layerHierarchy:nil
                                     editorData:nil
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

- (void)testCreateSymbolSingleLayer
{
  // L[0]          =>   L[0]
  // ( L[1000] )         L[GROUP]
  // ^
  // L[GROUP]
  // L[1000]

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                               sublayers:@[ [DELayer modelWithIdentifier:1000
                                                                               sublayers:@[]
                                                                            maskedLayers:@[]] ]
                                            maskedLayers:@[]];

  DEBuiltinInstance *fillLayer = [DEBuiltinInstance modelWithIdentifier:1000
                                                                builtin:7004 /* COLOR_FILL_LAYER */
                                                              prototype:@"builtin.layer.fill"
                                                     componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                                   type:DEPatchTypeLayer
                                                                   name:@"Fill Layer"
                                                                 inputs:@[]
                                                                outputs:@[]
                                                             patchGraph:[DEPatchGraph empty]
                                                         layerHierarchy:nil
                                                             editorData:nil
                                                    replaceableBuiltins:nil
                                                       isPatchEphemeral:NO];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                   patchGraph:[DEPatchGraph patchGraphWithPatches:@[ fillLayer ] connections:@[]]
                               layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *symbol = result.insertedInstance;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(symbol);

  XCTAssertNotEqual(DEIdentifierInvalid, symbol.identifier, @"Symbol not the same");
  XCTAssert(result.insertionModel.patch.layerHierarchy.root.sublayers.count == 1,
            @"Should have 1 sublayer, the new symbol");
  DELayer *externalLH = result.insertionModel.patch.layerHierarchy.root.sublayers[0];
  XCTAssert(externalLH.identifier == symbol.identifier, @"Should have 1 sublayer, the new symbol");
}

- (void)testCreateSymbolWithLayerGroupAndPatch
{
  // L[0]          =>   L[0]
  // ( L[1000] )         L[GROUP]
  // L[5000]             ^
  // L[GROUP]
  // ([ 2000 ])               L[1000]
  // L[5000]
  // [2000]

  DERoot *before = DTComposition(1)
                     .child(DTGroup(1000).child(DTRectangle(5000)))
                     .buildCompositionAndValues(self.patchLibrary)
                     .composition.root;

  DEBuiltinInstance *otherPatch = [DEBuiltinInstance _fakeInstance:2000 withInputs:@[] andOutputs:@[]];

  DEBuiltinInstance *fillLayer = [DEBuiltinInstance modelWithIdentifier:5000
                                                                builtin:7004 /* COLOR_FILL_LAYER */
                                                              prototype:@"builtin.layer.fill"
                                                     componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                                   type:DEPatchTypeLayer
                                                                   name:@"Fill Layer"
                                                                 inputs:@[]
                                                                outputs:@[]
                                                             patchGraph:[DEPatchGraph empty]
                                                         layerHierarchy:nil
                                                             editorData:nil
                                                    replaceableBuiltins:nil
                                                       isPatchEphemeral:NO];

  DEBuiltinInstance *groupLayer = [self.layerGroupPrototype copyByChangingAllIdentifiersRecursively];
  // Set group layer id to 1000
  groupLayer = [groupLayer copyByApplyingIdentifierMap:^DEIdentifier(DEIdentifier ident) {
    return 1000;
  }];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                   patchGraph:[DEPatchGraph patchGraphWithPatches:@[ groupLayer, fillLayer, otherPatch ]
                                                                      connections:@[]]
                               layerHierarchy:before.layerHierarchy]];

  auto result =
    [root createDocumentComponentWithPatches:@[ @1000, @2000 ]
                                        name:@""
                             uniquePrototype:[DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()]
                                  portValues:[DIdentifierDictionary new]
                                patchLibrary:self.patchLibrary
                               bindingsState:_mockBindingState
                           connectionManager:_mockConnectionManager
                                      device:_device
                           rendererInspector:nil
                                  mainLookup:_mockMainLookup
                                patchLayouts:nil
                    patchPrototypeNameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])];

  DEPatchInstance *symbol = result.insertedInstance;
  DEComponent *mainComponent = result.main.component;
  XCTAssertNotNil(result.insertionModel);
  XCTAssertNotNil(symbol);
  XCTAssertNotNil(mainComponent);

  XCTAssertNotEqual(DEIdentifierInvalid, symbol.identifier, @"Symbol not the same");
  XCTAssert(result.insertionModel.patch.layerHierarchy.root.sublayers.count == 1,
            @"Should have 1 sublayer, the new symbol");
  DELayer *externalLH = result.insertionModel.patch.layerHierarchy.root.sublayers[0];
  XCTAssert(externalLH.identifier == symbol.identifier, @"Should have 1 sublayer, the new symbol");

  DELayer *internalLH = mainComponent.layerHierarchy.root;
  DEIdentifier topGroupId = mainComponent.layerHierarchy.root.sublayers[0].identifier;
  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@(mainComponent.identifier), @(topGroupId), @1000, @5000, nil];
  XCTAssert(expected.count == 4, @"Top group should be unique identifier");
  XCTAssertEqualObjects([internalLH identifiersInModel], expected, @"Not the right internal hierarchy");

  XCTAssertEqual(mainComponent.layerHierarchy.identifierSet.count, 4, @"Not the right internal hierarchy");

  XCTAssertTrue([mainComponent.patchGraph.patches containsObject:otherPatch], @"Should have otherpatch as as subitem");
}

#pragma mark - Modifying Patches

- (void)testPreserveValuesOnTypeChange
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[
        @{
          @"identifier" : @1001,
          @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
          @"default_value" : [DEValue valueWithFloat:0]
        },
        @{
          @"identifier" : @1002,
          @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
          @"default_value" : [DEValue valueWithFloat:0]
        },
        @{
          @"identifier" : @1003,
          @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
          @"default_value" : [DEValue valueWithFloat:0]
        }
      ],
      @"outputs" : @[
        @1101,
      ],
      @"prototype" : @"builtin.math.add"
    }
  }];
  DEInsertionModel *currentInsertionModel = [DEInsertionModel modelWithPatch:root];

  NSDictionary *portValues =
    @{@1001 : [DEValue valueWithFloat:1], @1002 : [DEValue valueWithFloat:2], @1003 : [DEValue valueWithFloat:3]};

  DETypeInfo *info = [DETypeInfo typeInfoWithType:DEValueType::VEC3];

  DEInsertionModel *result = [currentInsertionModel changeTypeInfo:info
                                                          forPatch:1000
                                                      patchLibrary:self.patchLibrary
                                                        portValues:portValues];

  DEPatchInstance *updatedModel = result.patch.patchGraph.patches.firstObject;
  XCTAssertNotNil(updatedModel, @"Model Couldn't be found");
  XCTAssertEqual(updatedModel.inputs.count, 3, @"Bad Input count");
  for (DEPortModel *port in updatedModel.inputs) {
    XCTAssertTrue([port.typeInfo isEqual:info], @"Incorrect Port Type");
  }

  for (NSNumber *key in portValues) {
    BOOL foundValue = NO;
    DEValue *currentVal = portValues[key];
    for (NSNumber *num in result.values) {
      if ([currentVal isEqualToDEValue:result.values[num]]) {
        XCTAssertTrue([key deIdentifierValue] != [num deIdentifierValue],
                      @"New Values should have different identifier");
        foundValue = YES;
        break;
      }
    }
    XCTAssertTrue(foundValue, @"Values were not preserved");
  }

  for (DEPortModel *portModel in updatedModel.inputs) {
    BOOL foundValue = NO;
    DEIdentifier currentIdentifier = portModel.identifier;
    for (NSNumber *num in result.values) {
      if ([num deIdentifierValue] == currentIdentifier) {
        foundValue = YES;
        break;
      }
    }
    XCTAssertTrue(foundValue, @"Values were not preserved");
  }
}

- (void)testReplacePatchPrototype
{
  DEPatchEditorData *patchEditorData =
    [[[DEPatchEditorData emptyRootEditorData] withInputCountMin:2] withInputCountMax:30];

  DEInsertionModel *currentInsertionModel =
    [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{
                        @1000 : @ {
                          @"inputs" : @[
                            @{
                              @"identifier" : @1001,
                              @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
                              @"default_value" : [DEValue valueWithFloat:0]
                            },
                            @{
                              @"identifier" : @1002,
                              @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
                              @"default_value" : [DEValue valueWithFloat:0]
                            },
                            @{
                              @"identifier" : @1003,
                              @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
                              @"default_value" : [DEValue valueWithFloat:0]
                            }
                          ],
                          @"outputs" : @[
                            @1101,
                          ],
                          @"prototype" : @"builtin.math.add",
                          @"editorData" : patchEditorData,
                        },
                        @2000 : @ {
                          @"inputs" : @[
                            @{
                              @"identifier" : @2001,
                              @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
                              @"default_value" : [DEValue valueWithFloat:0]
                            },
                            @{
                              @"identifier" : @2002,
                              @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
                              @"default_value" : [DEValue valueWithFloat:0]
                            },
                            @{
                              @"identifier" : @2003,
                              @"type_info" : [DETypeInfo typeInfoWithType:DEValueType::FLOAT],
                              @"default_value" : [DEValue valueWithFloat:0]
                            }
                          ],
                          @"outputs" : @[
                            @2101,
                          ],
                          @"prototype" : @"builtin.math.mul",
                          @"editorData" : patchEditorData,
                        },
                      }]];

  NSDictionary<NSNumber *, DEValue *> *portValues = @{
    @1001 : [DEValue valueWithFloat:1],
    @1002 : [DEValue valueWithFloat:2],
    @1003 : [DEValue valueWithFloat:3],
    @2001 : [DEValue valueWithFloat:4],
    @2002 : [DEValue valueWithFloat:5],
    @2003 : [DEValue valueWithFloat:20],
  };

  DEPatchInstance *const patchInstance = [currentInsertionModel.patch findPatchWithIdentifier:1000];

  DEPatchLibraryMain *const main = [self.patchLibrary variantPatchForPrototype:@"builtin.math.sub"
                                                                  withPortType:patchInstance.typeVariant
                                                             preferPortSubtype:patchInstance.subtypeVariant];

  DEInsertionModel *result = [currentInsertionModel changeMain:main
                                                    forPatches:@[ @1000, @2000 ]
                                                    nameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])
                                                    portValues:portValues
                                               replacedPatches:nil
                                          outNewPatchInstances:nil
                                           brokeAnyConnections:nil];

  for (DEPatchInstance *updatedInstance in result.patch.patchGraph.patches) {
    XCTAssertEqual(updatedInstance.inputs.count, 3, @"Bad Input count");
    XCTAssertTrue([updatedInstance.prototype isEqualToString:@"builtin.math.sub"], @"Incorrect Prototype");
    for (NSNumber *key in portValues) {
      BOOL foundValue = NO;
      DEValue *currentVal = portValues[key];
      for (NSNumber *num in result.values) {
        if ([currentVal isEqualToDEValue:result.values[num]]) {
          XCTAssertTrue([key deIdentifierValue] != [num deIdentifierValue],
                        @"New Values should have different identifier");
          foundValue = YES;
          break;
        }
      }
      XCTAssertTrue(foundValue, @"Values were not preserved");
    }

    for (DEPortModel *portModel in updatedInstance.inputs) {
      BOOL foundValue = NO;
      DEIdentifier currentIdentifier = portModel.identifier;
      for (NSNumber *num in result.values) {
        if ([num deIdentifierValue] == currentIdentifier) {
          foundValue = YES;
          break;
        }
      }
      XCTAssertTrue(foundValue, @"Values were not preserved");
    }
  }
}

- (void)testReplaceDisconnectedPatch
{
  // Create an insertion model with a rectangle layer
  NSString *rectPrototype = diamond::toNSString(builtinToPrototype(Builtin::RECTANGLE_LAYER));
  DEPatchLibrary *library = [DEPatchLibrary loadTestPatchLibrary];
  DEPatchInstance *rectLayer = [library defaultNewInstanceForPrototype:rectPrototype].instance;
  DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                               sublayers:@[ [DELayer modelWithIdentifier:1000
                                                                               sublayers:@[]
                                                                            maskedLayers:@[]] ]
                                            maskedLayers:@[]];

  DEInsertionModel *const root = [DEInsertionModel
    modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                   patchGraph:[DEPatchGraph patchGraphWithPatches:@[ rectLayer ] connections:@[]]
                               layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

  // Set some port values
  const auto inputsByTag = [rectLayer inputsByTag];
  DEValue *const rectOpacity = [DEValue valueWithFloat:0.7];
  DEValue *const rectColor = [DEValue valueWithFloatVec4:DEFloatVec4 {50., 100., 150., 1.}];
  NSDictionary *portValues = @{
    @(inputsByTag[@(LayerPorts::LayerPortTag::Opacity)].firstObject.identifier) : rectOpacity,
    @(inputsByTag[@(LayerPorts::LayerPortTag::BackgroundColor)].firstObject.identifier) : rectColor
  };

  // Replace rectangle with a ellipse layer
  NSString *ellipsePrototype = diamond::toNSString(builtinToPrototype(Builtin::ELLIPSE_LAYER));
  NSArray<DEPatchInstance *> *replacedPatches = [NSArray new];
  NSArray<DEPatchInstance *> *newPatchInstances = [NSArray new];

  DEPatchInstance *const patchInstance = [root.patch findPatchWithIdentifier:rectLayer.identifier];

  DEPatchLibraryMain *const main = [self.patchLibrary variantPatchForPrototype:ellipsePrototype
                                                                  withPortType:patchInstance.typeVariant
                                                             preferPortSubtype:patchInstance.subtypeVariant];

  BOOL brokeAnyConnections = NO;
  DEInsertionModel *result = [root changeMain:main
                                   forPatches:@[ @(rectLayer.identifier) ]
                                   nameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])
                                   portValues:portValues
                              replacedPatches:&replacedPatches
                         outNewPatchInstances:&newPatchInstances
                          brokeAnyConnections:&brokeAnyConnections];

  // Test
  DEPatchInstance *resultLayer = result.patch.patchGraph.patches.firstObject; // We only have one layer.
  const auto resultInputsByTag = [resultLayer inputsByTag];

  XCTAssertEqualObjects(resultLayer.prototype, ellipsePrototype, @"Incorrect Prototype");
  XCTAssertTrue(resultLayer.builtin == (DEIdentifier)Builtin::ELLIPSE_LAYER, @"Incorrect Builtin");
  XCTAssertTrue(replacedPatches.firstObject.identifier == rectLayer.identifier,
                @"Did not return the rectangle as replaced");
  XCTAssertTrue(newPatchInstances.firstObject.identifier == resultLayer.identifier,
                @"Did not return the new ellipse as new instance");
  XCTAssertFalse(brokeAnyConnections, @"Should have not broken any connections");
  XCTAssertTrue(result.values[@(resultInputsByTag[@(LayerPorts::LayerPortTag::Opacity)].firstObject.identifier)] ==
                  rectOpacity,
                @"Opacity value should be the same");
  XCTAssertTrue(
    result.values[@(resultInputsByTag[@(LayerPorts::LayerPortTag::BackgroundColor)].firstObject.identifier)] ==
      rectColor,
    @"BG Color value should be the same");
}

- (void)testReplaceConnectedPatch
{
  // Some common declarations.
  NSString *splitterPrototype = diamond::toNSString(builtinToPrototype(Builtin::SPLITTER));
  NSString *classicAnimationPrototype = diamond::toNSString(builtinToPrototype(Builtin::CLASSIC_ANIMATION));
  DEPatchLibrary *library = [DEPatchLibrary loadTestPatchLibrary];
  NSString *popAnimationPrototype = diamond::toNSString(builtinToPrototype(Builtin::BOUNCY));

  // 1. The connection does not get broken
  {
    // Create an insertion model with a Splitter connected to the Number port of a Classic Animation patch
    DEPatchInstance *splitter = [library defaultNewInstanceForPrototype:splitterPrototype].instance;
    DEPatchInstance *classicAnimation = [library defaultNewInstanceForPrototype:classicAnimationPrototype].instance;
    DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                                 sublayers:@[ [DELayer modelWithIdentifier:1000
                                                                                 sublayers:@[]
                                                                              maskedLayers:@[]] ]
                                              maskedLayers:@[]];
    const auto splitterOutputsByTag = [splitter outputsByTag];
    const auto classicAnimationInputsByTag = [classicAnimation inputsByTag];
    const DEIdentifier splitterResultPortId =
      splitterOutputsByTag[@(SplitterPatch::Ports::RESULT)].firstObject.identifier;
    const DEIdentifier classicAnimationNumberPortId =
      classicAnimationInputsByTag[@(ClassicAnimationPatch::Ports::Number)].firstObject.identifier;
    NSArray<DEConnectionModel *> *connections =
      @[ [DEConnectionModel modelWithFromPortIdentifier:splitterResultPortId
                                      ofPatchIdentifier:splitter.identifier
                                       toPortIdentifier:classicAnimationNumberPortId
                                      ofPatchIdentifier:classicAnimation.identifier] ];
    DEInsertionModel *const root = [DEInsertionModel
      modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                     patchGraph:[DEPatchGraph patchGraphWithPatches:@[ splitter, classicAnimation ]
                                                                        connections:connections]
                                 layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

    // Replace the Classic Animation with a Pop Animation
    NSArray<DEPatchInstance *> *replacedPatches = [NSArray new];
    NSArray<DEPatchInstance *> *newPatchInstances = [NSArray new];

    DEPatchInstance *const patchInstance = [root.patch findPatchWithIdentifier:classicAnimation.identifier];

    DEPatchLibraryMain *const main = [self.patchLibrary variantPatchForPrototype:popAnimationPrototype
                                                                    withPortType:patchInstance.typeVariant
                                                               preferPortSubtype:patchInstance.subtypeVariant];

    BOOL brokeAnyConnections = NO;
    DEInsertionModel *result = [root changeMain:main
                                     forPatches:@[ @(classicAnimation.identifier) ]
                                     nameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])
                                     portValues:@{ }
                                replacedPatches:&replacedPatches
                           outNewPatchInstances:&newPatchInstances
                            brokeAnyConnections:&brokeAnyConnections];

    // Test
    DEPatchInstance *resultPatch = nil;
    for (DEPatchInstance *instance in result.patch.patchGraph.patches) {
      if ([instance.prototype isEqualToString:popAnimationPrototype]) {
        resultPatch = instance;
        break;
      }
    }
    XCTAssertNotNil(resultPatch, @"Result patch of expected prototype not found");
    const auto resultInputsByTag = [resultPatch inputsByTag];
    const DEIdentifier popAnimationValuePortId = resultInputsByTag[@(BouncyPatch::Ports::VALUE)].firstObject.identifier;
    DEConnectionModel *expectedConnection = [DEConnectionModel modelWithFromPortIdentifier:splitterResultPortId
                                                                         ofPatchIdentifier:splitter.identifier
                                                                          toPortIdentifier:popAnimationValuePortId
                                                                         ofPatchIdentifier:resultPatch.identifier];

    XCTAssertTrue(resultPatch.builtin == (DEIdentifier)Builtin::BOUNCY, @"Incorrect Builtin");
    XCTAssertTrue(replacedPatches.firstObject.identifier == classicAnimation.identifier,
                  @"Did not return the Classic Animation as replaced");
    XCTAssertTrue(newPatchInstances.firstObject.identifier == resultPatch.identifier,
                  @"Did not return the new Pop Animation as new instance");
    XCTAssertFalse(brokeAnyConnections, @"Should have not broken any connections");
    XCTAssertEqualObjects(
      expectedConnection, result.patch.patchGraph.connections.firstObject, @"Connections should be maintained");
  }

  // 2. The connection gets broken
  {
    // Create an insertion model with a Splitter connected to to the Curve port of a Classic Animation patch.
    // After replacing the animation patch the connection should not persist as the Pop animation does not have a Curve port
    // or a similar one of the same tag.
    DEPatchInstance *splitter = [library defaultNewInstanceForPrototype:splitterPrototype].instance;
    DEPatchInstance *classicAnimation = [library defaultNewInstanceForPrototype:classicAnimationPrototype].instance;
    DELayer *hierarchyModel = [DELayer modelWithIdentifier:0
                                                 sublayers:@[ [DELayer modelWithIdentifier:1000
                                                                                 sublayers:@[]
                                                                              maskedLayers:@[]] ]
                                              maskedLayers:@[]];
    const auto splitterOutputsByTag = [splitter outputsByTag];
    const auto classicAnimationInputsByTag = [classicAnimation inputsByTag];
    const DEIdentifier splitterResultPortId =
      splitterOutputsByTag[@(SplitterPatch::Ports::RESULT)].firstObject.identifier;
    const DEIdentifier classicAnimationCurvePortId =
      classicAnimationInputsByTag[@(ClassicAnimationPatch::Ports::Curve)].firstObject.identifier;
    NSArray<DEConnectionModel *> *connections =
      @[ [DEConnectionModel modelWithFromPortIdentifier:splitterResultPortId
                                      ofPatchIdentifier:splitter.identifier
                                       toPortIdentifier:classicAnimationCurvePortId
                                      ofPatchIdentifier:classicAnimation.identifier] ];

    DEInsertionModel *const root = [DEInsertionModel
      modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                     patchGraph:[DEPatchGraph patchGraphWithPatches:@[ splitter, classicAnimation ]
                                                                        connections:connections]
                                 layerHierarchy:[DELayerHierarchy newWithRoot:hierarchyModel]]];

    // Replace the Classic Animation with a Pop Animation
    NSArray<DEPatchInstance *> *replacedPatches = [NSArray new];
    NSArray<DEPatchInstance *> *newPatchInstances = [NSArray new];

    DEPatchInstance *const patchInstance = [root.patch findPatchWithIdentifier:classicAnimation.identifier];

    DEPatchLibraryMain *const main = [self.patchLibrary variantPatchForPrototype:popAnimationPrototype
                                                                    withPortType:patchInstance.typeVariant
                                                               preferPortSubtype:patchInstance.subtypeVariant];

    BOOL brokeAnyConnections = NO;
    DEInsertionModel *result = [root changeMain:main
                                     forPatches:@[ @(classicAnimation.identifier) ]
                                     nameLookup:OCMClassMock([DEPatchPrototypeNameLookup class])
                                     portValues:@{ }
                                replacedPatches:&replacedPatches
                           outNewPatchInstances:&newPatchInstances
                            brokeAnyConnections:&brokeAnyConnections];

    // Test
    DEPatchInstance *resultPatch = nil;
    for (DEPatchInstance *instance in result.patch.patchGraph.patches) {
      if ([instance.prototype isEqualToString:popAnimationPrototype]) {
        resultPatch = instance;
        break;
      }
    }
    XCTAssertNotNil(resultPatch, @"Result patch of expected prototype not found");
    XCTAssertTrue(resultPatch.builtin == (DEIdentifier)Builtin::BOUNCY, @"Incorrect Builtin");
    XCTAssertTrue(replacedPatches.firstObject.identifier == classicAnimation.identifier,
                  @"Did not return the Classic Animation as replaced");
    XCTAssertTrue(newPatchInstances.firstObject.identifier == resultPatch.identifier,
                  @"Did not return the new Pop Animation as new instance");
    XCTAssertTrue(brokeAnyConnections, @"Should have broke the connection");
    XCTAssertTrue(result.patch.patchGraph.connections.count == 0, @"Shouldn't be any connection");
  }
}

- (void)testJavaScriptPatchModelWithPortsFromScriptMarksVariantPorts
{
  DELibraryInstance libraryInstance = [self.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript];
  DEPatchInstance *instance = libraryInstance.instance;
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                      "patch.variants = [types.STRING, types.NUMBER];\n"
                      "return patch;";

  NSString *error = nil;
  DEPatchInstance *updated = [instance modelWithPortsFromScript:script error:&error];

  XCTAssertNotNil(updated);
  XCTAssertNil(error);
  XCTAssertEqual(updated.inputs.count, 2);
  XCTAssertEqual(updated.outputs.count, 1);
  XCTAssertEqual(updated.inputs.firstObject.identifier, instance.inputs.firstObject.identifier);
  XCTAssertFalse(updated.inputs.firstObject.editorData.isVariant);
  XCTAssertTrue(updated.inputs[1].editorData.isVariant);
  XCTAssertTrue(updated.outputs.firstObject.editorData.isVariant);
  XCTAssertEqual(updated.inputs[1].typeInfo.type, DEValueType::STRING);
  XCTAssertEqual(updated.outputs.firstObject.typeInfo.type, DEValueType::STRING);
}

- (void)testJavaScriptPatchModelWithPortsFromScriptPrefersExistingConcreteVariantType
{
  DELibraryInstance libraryInstance = [self.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript];
  DEPatchInstance *instance = libraryInstance.instance;
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                      "patch.variants = [types.STRING, types.NUMBER];\n"
                      "return patch;";

  NSString *error = nil;
  DEPatchInstance *updated = [instance modelWithPortsFromScript:script
                                              preferredTypeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                                          error:&error];

  XCTAssertNotNil(updated);
  XCTAssertNil(error);
  XCTAssertEqual(updated.inputs[1].typeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(updated.outputs.firstObject.typeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(updated.javaScriptSelectedVariantTypeInfo.type, DEValueType::FLOAT);
}

- (void)testChangeTypeInfoRebuildsJavaScriptPatchPorts
{
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                      "patch.variants = [types.STRING, types.NUMBER];\n"
                      "return patch;";

  NSString *error = nil;
  DELibraryInstance libraryInstance = [self.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript];
  DEPatchInstance *instance = [libraryInstance.instance modelWithPortsFromScript:script error:&error];
  XCTAssertNotNil(instance);
  XCTAssertNil(error);
  XCTAssertEqual(instance.inputs.count, 2);
  XCTAssertEqual(instance.outputs.count, 1);
  XCTAssertEqual(instance.inputs[1].typeInfo.type, DEValueType::STRING);

  DEInsertionModel *root = [DEInsertionModel modelWithPatch:[DERoot _fakeRoot:@{}]];
  root = [root insertionModelWithPatch:[root.patch modelByAddingPatch:instance]];

  DEIdentifier resourceOpaque = 42;
  DEResourceInfo *resourceInfo = [[DEResourceInfo alloc] initWithOpaque:resourceOpaque
                                                                   type:DEResourceTypeScript
                                                          containerType:0
                                                                   size:CGSizeZero
                                                                  scale:0
                                                               duration:0
                                                                   name:@"variant.js"
                                                                    key:nil
                                                           documentType:nil
                                                            urlsForType:@{}
                                                               fileSize:@(script.length)
                                                             fileUTType:@"public.javascript"];
  NSData *scriptData = [script dataUsingEncoding:NSUTF8StringEncoding];

  id resourceManager = OCMClassMock([DEResourceManager class]);
  OCMStub([resourceManager resourceInfoForOpaque:resourceOpaque]).andReturn(resourceInfo);
  OCMStub([resourceManager readDataFromCacheForID:resourceOpaque extension:@"js"]).andReturn(scriptData);

  DEValue *scriptValue = [DEValue valueWithScriptForOpaque:resourceOpaque];
  root = [root addValues:@{@(instance.inputs.firstObject.identifier) : scriptValue}];

  DEInsertionModel *changed = [root changeTypeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                          forPatch:instance.identifier
                                      patchLibrary:self.patchLibrary
                                        portValues:root.values
                                   resourceManager:resourceManager];

  DEPatchInstance *updated = [changed.patch findPatchWithIdentifier:instance.identifier];
  XCTAssertNotNil(updated);
  XCTAssertEqual(updated.inputs.count, 2);
  XCTAssertEqual(updated.outputs.count, 1);
  XCTAssertEqual(updated.inputs[1].typeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(updated.outputs.firstObject.typeInfo.type, DEValueType::FLOAT);
  XCTAssertTrue(updated.inputs[1].editorData.isVariant);
  XCTAssertTrue(updated.outputs.firstObject.editorData.isVariant);
  XCTAssertEqualObjects(changed.values[@(updated.inputs.firstObject.identifier)], scriptValue);
}

@end
