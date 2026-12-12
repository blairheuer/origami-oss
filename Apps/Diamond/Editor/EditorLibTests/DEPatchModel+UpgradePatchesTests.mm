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

#import <EditorLib/DEInsertionModel+UpgradePatches.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorModel/DEModel.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins_generated.h>

@interface DEPatchModelUpgradeTests : XCTestCase
@end

@implementation DEPatchModelUpgradeTests

static DEPatchLibraryMain *libraryMainForBuiltin(DEBuiltin *builtinMain, DIdentifierDictionary *values = nil)
{
  DEPatchLibraryInfo *libraryInfo = [DEPatchLibraryInfo infoForPatch:builtinMain
                                                            metadata:@{ }
                                                          fromSource:nil
                                                     specialBehavior:DEPatchLibraryInfoSpecialBehavior::None];

  return [[DEPatchLibraryMain alloc] initWithBuiltin:builtinMain
                              instanceOverrideValues:values ?: [DIdentifierDictionary new]
                                         libraryInfo:libraryInfo];
}

static DEPatchLibraryMain *libraryMainForComponent(DEComponent *componentMain, DIdentifierDictionary *values = nil)
{
  DEComponentAndValues *componentAndValues =
    [[DEComponentAndValues alloc] initWithMain:componentMain
                                  staticValues:values ?: [DIdentifierDictionary new]
                                     resources:[DIdentifierDictionary new]];

  return [[DEPatchLibraryMain alloc] initWithDocumentComponent:componentAndValues];
}

#pragma mark - Basic Upgrade

- (DEPatchLibraryMain *)basicPatch1Port
{
  DEBuiltin *builtinMain =
    [DEBuiltin modelWithIdentifier:10
                           builtin:0
                         prototype:@"test"
                componentReference:[DComponentReference emptyBecauseNotAComponent]
                              type:DEPatchTypeNormal
                              name:@"Old Version"
                            inputs:@[
                              [[DEPortModel alloc] initWithName:@"Old Input"
                                                     identifier:101
                                                            tag:1
                                                       typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                   defaultValue:[DEValue valueWithString:@"abcd"]
                                                     editorData:[DEPortEditorData defaultEditorData]
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid],
                            ]
                           outputs:@[
                             [[DEPortModel alloc] initWithName:@"Old Output"
                                                    identifier:111
                                                           tag:21
                                                      typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                  defaultValue:[DEValue valueWithString:@"abcd"]
                                                    editorData:[DEPortEditorData defaultEditorData]
                                                  loopBehavior:DEPortLoopBehavior::Default
                                                 virtualPortID:DEIdentifierInvalid],

                           ]
                        patchGraph:[DEPatchGraph empty]
                    layerHierarchy:nil
                        editorData:nil
               replaceableBuiltins:nil
                  isPatchEphemeral:NO];
  return libraryMainForBuiltin(builtinMain);
}

- (DEPatchLibraryMain *)basicPatch2Ports
{
  DEBuiltin *builtinMain =
    [DEBuiltin modelWithIdentifier:1010
                           builtin:0
                         prototype:@"test"
                componentReference:[DComponentReference emptyBecauseNotAComponent]
                              type:DEPatchTypeNormal
                              name:@"New Version"
                            inputs:@[
                              [[DEPortModel alloc] initWithName:@"Old Input"
                                                     identifier:10102
                                                            tag:1
                                                       typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                   defaultValue:[DEValue valueWithString:@"abcd"]
                                                     editorData:[DEPortEditorData defaultEditorData]
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid],
                              [[DEPortModel alloc] initWithName:@"New Input"
                                                     identifier:10101
                                                            tag:2
                                                       typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                   defaultValue:[DEValue valueWithString:@"abcd"]
                                                     editorData:[DEPortEditorData defaultEditorData]
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid],
                            ]
                           outputs:@[
                             [[DEPortModel alloc] initWithName:@"Old Output"
                                                    identifier:21321
                                                           tag:21
                                                      typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                  defaultValue:[DEValue valueWithString:@"abcd"]
                                                    editorData:[DEPortEditorData defaultEditorData]
                                                  loopBehavior:DEPortLoopBehavior::Default
                                                 virtualPortID:DEIdentifierInvalid],
                             [[DEPortModel alloc] initWithName:@"New Output"
                                                    identifier:10112
                                                           tag:22
                                                      typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                  defaultValue:[DEValue valueWithString:@"abcd"]
                                                    editorData:[DEPortEditorData defaultEditorData]
                                                  loopBehavior:DEPortLoopBehavior::Default
                                                 virtualPortID:DEIdentifierInvalid],

                           ]
                        patchGraph:[DEPatchGraph empty]
                    layerHierarchy:nil
                        editorData:nil
               replaceableBuiltins:nil
                  isPatchEphemeral:NO];
  return libraryMainForBuiltin(builtinMain);
}

static DERoot *rootWithInstances(NSArray<DEPatchInstance *> *instances)
{
  DEPatchGraph *const patchGraph = [DEPatchGraph patchGraphWithPatches:instances connections:@[]];
  return [DERoot rootWithIdentifier:DEIdentifierInvalid patchGraph:patchGraph layerHierarchy:nil];
}

static DERoot *rootWithInstancesOfMains(NSArray<DEPatchLibraryMain *> *libraryMains)
{
  NSArray<DEPatchInstance *> *instances = [libraryMains map:^DEPatchInstance *(DEPatchLibraryMain *libraryMain) {
    DELibraryInstance libraryInstance = [libraryMain newUniqueInstance];
    return libraryInstance.instance;
  }];

  return rootWithInstances(instances);
}

static DERoot *rootWithInstanceOfMain(DEPatchLibraryMain *libraryMain)
{
  return rootWithInstancesOfMains(@[ libraryMain ]);
}

static DEInsertionModel *upgradeRootWithMain(DERoot *root, DEPatchLibraryMain *libraryMain)
{
  return upgradeRootWithMains(root, @[ libraryMain ]);
}

static DEInsertionModel *upgradeRootWithMains(DERoot *root, NSArray<DEPatchLibraryMain *> *libraryMains)
{
  DEPatchLibrary *testLibrary = [[DEPatchLibrary alloc] initAndLoadBuiltins:NO];
  for (DEPatchLibraryMain *libraryMain in libraryMains) {
    [testLibrary registerLibraryMain:libraryMain system:nil];
  }

  if (DEInsertionModel *upgradedModel = [DEInsertionModel upgradeContainer:root
                                                          staticPortValues:[DIdentifierDictionary new]
                                                              patchLibrary:testLibrary
                                                            upgradedStyles:@{ }
                                                      outUpgradeReferences:nil]) {
    // Result is non-nil if an upgrade happened.
    return upgradedModel;
  } else {
    // Tests expect the model to be returned as is if no upgrade.
    return [DEInsertionModel modelWithPatch:root];
  }
}

- (void)testNoUpgrade
{
  DERoot *originalRoot = rootWithInstanceOfMain(self.basicPatch1Port);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, self.basicPatch1Port).patch;
  XCTAssertEqual(upgradedRoot, originalRoot, @"Should not need upgrade");
}

- (void)testAddInput
{
  DERoot *originalRoot = rootWithInstanceOfMain(self.basicPatch1Port);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, self.basicPatch2Ports).patch;
  XCTAssertNotEqual(upgradedRoot, originalRoot, @"Needs upgrade to add input");

  // Before upgrade the only subpatch should have one input
  DEPatchInstance *originalSubpatch = originalRoot.patchGraph.patches.firstObject;
  XCTAssertTrue(originalSubpatch.inputs.count == 1);

  // After upgrade the only subpatch should have two inputs
  DEPatchInstance *upgradedSubpatch = upgradedRoot.patchGraph.patches.firstObject;
  XCTAssertTrue(upgradedSubpatch.inputs.count == 2);

  // Check that the previous input retains its identifier
  DEPortModel *oldFirstInput = originalSubpatch.inputs[0];
  DEPortModel *newFirstInput = upgradedSubpatch.inputs[0];
  XCTAssertEqual(oldFirstInput.identifier, newFirstInput.identifier);
}

- (void)testRemoveInput
{
  DERoot *originalRoot = rootWithInstanceOfMain(self.basicPatch2Ports);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, self.basicPatch1Port).patch;
  XCTAssertNotEqual(upgradedRoot, originalRoot, @"Needs upgrade to remove input");

  // Before upgrade the only subpatch should have two inputs
  DEPatchInstance *originalSubpatch = originalRoot.patchGraph.patches.firstObject;
  XCTAssertTrue(originalSubpatch.inputs.count == 2);

  // After upgrade the only subpatch should have one input
  DEPatchInstance *upgradedSubpatch = upgradedRoot.patchGraph.patches.firstObject;
  XCTAssertTrue(upgradedSubpatch.inputs.count == 1);

  // Check that the previous input retains its identifier
  DEPortModel *oldFirstInput = originalSubpatch.inputs[0];
  DEPortModel *newFirstInput = upgradedSubpatch.inputs[0];
  XCTAssertEqual(oldFirstInput.identifier, newFirstInput.identifier);
}

- (void)testRemoveInputRemovesExternalConnection_FIXME
{
  // [A] - 1st -> [A]    =>   [A] -> [B]
  // [ ] - 2nd -> [ ]    =>    X      X

  DEPatchInstance *patchA = [self.basicPatch2Ports newUniqueInstance].instance;
  DEPatchInstance *patchB = [self.basicPatch2Ports newUniqueInstance].instance;

  DERoot *originalRoot = rootWithInstances(@[ patchA, patchB ]);

  // Now connect patches
  originalRoot = [originalRoot
    modelByAddingConnection:[DEConnectionModel modelWithFromPortIdentifier:[patchA findOutputPortWithTag:21].identifier
                                                         ofPatchIdentifier:patchA.identifier
                                                          toPortIdentifier:[patchB findInputPortWithTag:1].identifier
                                                         ofPatchIdentifier:patchB.identifier]];
  originalRoot = [originalRoot
    modelByAddingConnection:[DEConnectionModel modelWithFromPortIdentifier:[patchA findOutputPortWithTag:22].identifier
                                                         ofPatchIdentifier:patchA.identifier
                                                          toPortIdentifier:[patchB findInputPortWithTag:2].identifier
                                                         ofPatchIdentifier:patchB.identifier]];

  XCTAssert(originalRoot.patchGraph.connections.count == 2);

  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, self.basicPatch1Port).patch;
  XCTAssertNotEqual(upgradedRoot, originalRoot, @"Does need upgrade");

  XCTAssert(upgradedRoot.patchGraph.patches.count == 2);
  DEPatchInstance *upgradedFirst = upgradedRoot.patchGraph.patches[0];
  DEPatchInstance *upgradedSecond = upgradedRoot.patchGraph.patches[1];
  XCTAssert(upgradedFirst.identifier == patchA.identifier);
  XCTAssert(upgradedSecond.identifier == patchB.identifier);

  // Should have removed the other connection
  XCTAssert(upgradedRoot.patchGraph.connections.count == 1);
  DEConnectionModel *firstConnection = [upgradedRoot findConnectionToInputPort:patchB.firstInputPortID];
  // Make sure the first connection still exists
  XCTAssertNotNil(firstConnection, @"First connection no longer exists");
}

#pragma mark - Subpatches

- (DEPatchLibraryMain *)containerPatch
{
  DEBuiltinInstance *subpatch = [DEBuiltinInstance
    modelWithIdentifier:123
                builtin:1
              prototype:@"fake.splitter"
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Splitter"
                 inputs:@[
                   [[DEPortModel alloc] initWithName:@"subin"
                                          identifier:50123
                                                 tag:1
                                            typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                        defaultValue:[DEValue valueWithString:@"snoo-snoo"]
                                          editorData:[DEPortEditorData defaultEditorData]
                                        loopBehavior:DEPortLoopBehavior::Default
                                       virtualPortID:DEIdentifierInvalid],
                 ]
                outputs:@[
                  [[DEPortModel alloc] initWithName:@"subout"
                                         identifier:70123
                                                tag:22
                                           typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                       defaultValue:[DEValue valueWithString:@"snoo-snoo"]
                                         editorData:[DEPortEditorData defaultEditorData]
                                       loopBehavior:DEPortLoopBehavior::Default
                                      virtualPortID:DEIdentifierInvalid],

                ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:nil
             editorData:nil
    replaceableBuiltins:nil
       isPatchEphemeral:NO];

  NSArray *connections = @[
    [DEConnectionModel modelWithFromPortIdentifier:101
                                 ofPatchIdentifier:10
                                  toPortIdentifier:subpatch.firstInputPortID
                                 ofPatchIdentifier:subpatch.identifier],

    [DEConnectionModel modelWithFromPortIdentifier:subpatch.firstOutputPortID
                                 ofPatchIdentifier:subpatch.identifier
                                  toPortIdentifier:111
                                 ofPatchIdentifier:10]

  ];

  DEComponent *componentMain = [DEComponent
    modelWithIdentifier:10
                builtin:0
              prototype:@"containerProto"
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Old Version"
                 inputs:@[ [[DEPortModel alloc] initWithName:@"Old Input"
                                                  identifier:101
                                                         tag:1
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                defaultValue:[DEValue valueWithString:@"abcd"]
                                                  editorData:[DEPortEditorData defaultEditorData]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:@"Old Output"
                                                  identifier:111
                                                         tag:21
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                defaultValue:[DEValue valueWithString:@"abcd"]
                                                  editorData:[DEPortEditorData defaultEditorData]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph patchGraphWithPatches:@[ subpatch ] connections:connections]
         layerHierarchy:nil
             editorData:nil
    replaceableBuiltins:nil
       isPatchEphemeral:NO];
  return libraryMainForComponent(componentMain);
}

- (DEPatchLibraryMain *)containerWithInternalUpgrade
{
  DEBuiltinInstance *subpatch = [DEBuiltinInstance
    modelWithIdentifier:123
                builtin:0
              prototype:@"fake.reverser"
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Reverser Pro"
                 inputs:@[
                   [[DEPortModel alloc] initWithName:@"subin"
                                          identifier:DEIdentifierCreate()
                                                 tag:1
                                            typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                        defaultValue:[DEValue valueWithString:@"Some other sting"]
                                          editorData:[DEPortEditorData defaultEditorData]
                                        loopBehavior:DEPortLoopBehavior::Default
                                       virtualPortID:DEIdentifierInvalid],
                 ]
                outputs:@[
                  [[DEPortModel alloc] initWithName:@"subout"
                                         identifier:DEIdentifierCreate()
                                                tag:22
                                           typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                       defaultValue:[DEValue valueWithString:@"gnits rehto emoS"]
                                         editorData:[DEPortEditorData defaultEditorData]
                                       loopBehavior:DEPortLoopBehavior::Default
                                      virtualPortID:DEIdentifierInvalid],

                ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:nil
             editorData:nil
    replaceableBuiltins:nil
       isPatchEphemeral:NO];

  NSArray *connections = @[
    [DEConnectionModel modelWithFromPortIdentifier:101
                                 ofPatchIdentifier:10
                                  toPortIdentifier:subpatch.firstInputPortID
                                 ofPatchIdentifier:subpatch.identifier],

    [DEConnectionModel modelWithFromPortIdentifier:subpatch.firstOutputPortID
                                 ofPatchIdentifier:subpatch.identifier
                                  toPortIdentifier:111
                                 ofPatchIdentifier:10]

  ];

  DEComponent *componentMain = [DEComponent
    modelWithIdentifier:10
                builtin:0
              prototype:@"containerProto"
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Old Version"
                 inputs:@[ [[DEPortModel alloc] initWithName:@"Old Input"
                                                  identifier:101
                                                         tag:1
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                defaultValue:[DEValue valueWithString:@"abcd"]
                                                  editorData:[DEPortEditorData defaultEditorData]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
                outputs:@[ [[DEPortModel alloc] initWithName:@"Old Output"
                                                  identifier:111
                                                         tag:21
                                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::STRING]
                                                defaultValue:[DEValue valueWithString:@"abcd"]
                                                  editorData:[DEPortEditorData defaultEditorData]
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid] ]
             patchGraph:[DEPatchGraph patchGraphWithPatches:@[ subpatch ] connections:connections]
         layerHierarchy:nil
             editorData:nil
    replaceableBuiltins:nil
       isPatchEphemeral:NO];
  return libraryMainForComponent(componentMain);
}

- (void)testNoUpgradeMacro
{
  DERoot *originalRoot = rootWithInstanceOfMain(self.containerPatch);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, self.containerPatch).patch;
  XCTAssertEqual(upgradedRoot, originalRoot, @"Should not need upgrade");
}

static DEPatchLibraryMain *basicPatchWithPortValue(DEValue *portValue, DIdentifierDictionary *values = nil)
{
  DEPortModel *port = [[DEPortModel alloc] initWithName:@"Some Input"
                                             identifier:20200609
                                                    tag:1
                                               typeInfo:[DETypeInfo typeInfoWithType:DEValueType::INTEGER]
                                           defaultValue:portValue
                                             editorData:[DEPortEditorData defaultEditorData]
                                           loopBehavior:DEPortLoopBehavior::Default
                                          virtualPortID:DEIdentifierInvalid];

  DEBuiltin *builtinMain = [DEBuiltin modelWithIdentifier:20200608
                                                  builtin:0
                                                prototype:@"me.blah"
                                       componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                     type:DEPatchTypeNormal
                                                     name:@"Boring Patch"
                                                   inputs:@[ port ]
                                                  outputs:@[]
                                               patchGraph:[DEPatchGraph empty]
                                           layerHierarchy:nil
                                               editorData:nil
                                      replaceableBuiltins:nil
                                         isPatchEphemeral:NO];

  return libraryMainForBuiltin(builtinMain, values);
}

- (void)testValuesPreservedOnInputPorts
{
  // Assert that the result doesn't contain values for the patch's input ports, which would
  // defeat the upgrade by overwriting the existing values. We're going to alter this port
  // to force the upgrade, and make sure that the value doesn't get bubbled out from inside.
  DEValue *originalPortValue = [DEValue valueWithInteger:12];
  DEPatchLibraryMain *originalMain = basicPatchWithPortValue(originalPortValue);
  DEPatchLibraryMain *upgradedMain =
    basicPatchWithPortValue([DEValue valueWithInteger:42],
                            [DIdentifierDictionary newWithSingleValue:[DEValue valueWithInteger:512]
                                                        forIdentifier:20200609]);

  DERoot *originalRoot = rootWithInstanceOfMain(originalMain);
  DEInsertionModel *upgradedRootIM = upgradeRootWithMain(originalRoot, upgradedMain);
  XCTAssertNotEqual(originalRoot, upgradedRootIM.patch);

  // Now it should preserve the old default value in the values dictionary
  BOOL foundValue = NO;
  for (DEValue *value in upgradedRootIM.values.allValues) {
    if ([value isEqualTo:originalPortValue]) {
      // This must be us setting the old default value on the new port, to preserve old
      // behavior after the upgrade.
      foundValue = YES;
    }
  }
  XCTAssert(foundValue, @"Should contain the old default value");
}

#pragma mark - Test variable input ports

static DEPortEditorData *_variantPortEditorData(void)
{
  return [[DEPortEditorData defaultEditorData] withIsVariant:YES];
}

- (DEPatchLibraryMain *)varibleInputsPatchWithType:(DEValueType)type
{
  DEBuiltin *builtinMain =
    [DEBuiltin modelWithIdentifier:DEIdentifierCreate()
                           builtin:0
                         prototype:@"builtin.addition"
                componentReference:[DComponentReference emptyBecauseNotAComponent]
                              type:DEPatchTypeNormal
                              name:@"+"
                            inputs:@[
                              [[DEPortModel alloc] initWithName:@""
                                                     identifier:101
                                                            tag:0
                                                       typeInfo:[DETypeInfo typeInfoWithType:type]
                                                   defaultValue:[DEValue valueWithFloat:0.]
                                                     editorData:_variantPortEditorData()
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid],
                              [[DEPortModel alloc] initWithName:@""
                                                     identifier:102
                                                            tag:0
                                                       typeInfo:[DETypeInfo typeInfoWithType:type]
                                                   defaultValue:[DEValue valueWithFloat:0.]
                                                     editorData:_variantPortEditorData()
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid],
                            ]
                           outputs:@[ [[DEPortModel alloc] initWithName:@""
                                                             identifier:1001
                                                                    tag:1
                                                               typeInfo:[DETypeInfo typeInfoWithType:type]
                                                           defaultValue:[DEValue valueWithFloat:1.]
                                                             editorData:[DEPortEditorData defaultEditorData]
                                                           loopBehavior:DEPortLoopBehavior::Default
                                                          virtualPortID:DEIdentifierInvalid] ]
                        patchGraph:[DEPatchGraph empty]
                    layerHierarchy:nil
                        editorData:nil
               replaceableBuiltins:nil
                  isPatchEphemeral:NO];
  return libraryMainForBuiltin(builtinMain);
}

- (void)testOnlyVariableUpgrade
{
  DEPatchLibraryMain *mathPatch = [self varibleInputsPatchWithType:DEValueType::VEC2];

  NSArray<NSNumber *> *mathTypes = @[
    @((NSUInteger)DEValueType::FLOAT),
    @((NSUInteger)DEValueType::VEC2),
    @((NSUInteger)DEValueType::VEC3),
    @((NSUInteger)DEValueType::VEC4),
    @((NSUInteger)DEValueType::INTEGER),
  ];

  NSArray<DEPatchLibraryMain *> *upgrades = [mathTypes map:^DEPatchLibraryMain *(NSNumber *n) {
    return [self varibleInputsPatchWithType:(DEValueType)[n integerValue]];
  }];

  DERoot *originalRoot = rootWithInstanceOfMain(mathPatch);
  DERoot *upgradedRoot = upgradeRootWithMains(originalRoot, upgrades).patch;
  XCTAssertEqual(originalRoot, upgradedRoot, @"Should not need upgrade");
}

- (void)testDifferingVariableInputPortsUpgrade
{
  DEPatchLibraryMain *mainWithTwoPorts = [self varibleInputsPatchWithType:DEValueType::VEC2];
  DEPatchInstance *instanceWithTenPorts =
    [[mainWithTwoPorts newUniqueInstance].instance modelByChangingInputPortCountTo:10];

  DERoot *originalRoot = rootWithInstances(@[ instanceWithTenPorts ]);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, mainWithTwoPorts).patch;
  XCTAssertEqual(upgradedRoot, originalRoot, @"Should not need upgrade");
}

#pragma mark - Test variable output ports

- (DEPatchLibraryMain *)varibleOutputsPatchWithType:(DEValueType)type
{
  DEBuiltin *builtinMain =
    [DEBuiltin modelWithIdentifier:DEIdentifierCreate()
                           builtin:0
                         prototype:DEPatchPrototypeOptionSender
                componentReference:[DComponentReference emptyBecauseNotAComponent]
                              type:DEPatchTypeNormal
                              name:@"Option Sender"
                            inputs:@[ [[DEPortModel alloc] initWithName:@""
                                                             identifier:101
                                                                    tag:1
                                                               typeInfo:[DETypeInfo typeInfoWithType:type]
                                                           defaultValue:[DEValue valueWithFloat:1.]
                                                             editorData:[DEPortEditorData defaultEditorData]
                                                           loopBehavior:DEPortLoopBehavior::Default
                                                          virtualPortID:DEIdentifierInvalid] ]
                           outputs:@[
                             [[DEPortModel alloc] initWithName:@""
                                                    identifier:1001
                                                           tag:0
                                                      typeInfo:[DETypeInfo typeInfoWithType:type]
                                                  defaultValue:[DEValue valueWithFloat:0.]
                                                    editorData:_variantPortEditorData()
                                                  loopBehavior:DEPortLoopBehavior::Default
                                                 virtualPortID:DEIdentifierInvalid],
                             [[DEPortModel alloc] initWithName:@""
                                                    identifier:1002
                                                           tag:0
                                                      typeInfo:[DETypeInfo typeInfoWithType:type]
                                                  defaultValue:[DEValue valueWithFloat:0.]
                                                    editorData:_variantPortEditorData()
                                                  loopBehavior:DEPortLoopBehavior::Default
                                                 virtualPortID:DEIdentifierInvalid],
                           ]
                        patchGraph:[DEPatchGraph empty]
                    layerHierarchy:nil
                        editorData:nil
               replaceableBuiltins:nil
                  isPatchEphemeral:NO];
  return libraryMainForBuiltin(builtinMain);
}

- (void)testOnlyVariableOutputUpgrade
{
  DEPatchLibraryMain *optionSenderPatch = [self varibleOutputsPatchWithType:DEValueType::VEC2];

  NSArray<NSNumber *> *optionSenderTypes = @[
    @((NSUInteger)DEValueType::FLOAT),
    @((NSUInteger)DEValueType::VEC2),
    @((NSUInteger)DEValueType::VEC3),
    @((NSUInteger)DEValueType::VEC4),
    @((NSUInteger)DEValueType::INTEGER),
  ];
  NSArray<DEPatchLibraryMain *> *upgrades = [optionSenderTypes map:^DEPatchLibraryMain *(NSNumber *n) {
    return [self varibleOutputsPatchWithType:(DEValueType)[n integerValue]];
  }];

  DERoot *originalRoot = rootWithInstanceOfMain(optionSenderPatch);
  DERoot *upgradedRoot = upgradeRootWithMains(originalRoot, upgrades).patch;
  XCTAssertEqual(originalRoot, upgradedRoot, @"Should not need upgrade");
}

- (void)testDifferingVariableOutputPortsUpgrade
{
  DEPatchLibraryMain *mainWithTwoPorts = [self varibleOutputsPatchWithType:DEValueType::VEC2];
  DEPatchInstance *instanceWithTenPorts =
    [[mainWithTwoPorts newUniqueInstance].instance modelByChangingOutputPortCountTo:10];

  DERoot *originalRoot = rootWithInstances(@[ instanceWithTenPorts ]);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, mainWithTwoPorts).patch;
  XCTAssertEqual(upgradedRoot, originalRoot, @"Should not need upgrade");
}

- (DEPatchLibraryMain *)patchModelWithInputPorts:(NSArray<DEPortModel *> *)inputs
{
  DEBuiltin *builtinMain = [DEBuiltin modelWithIdentifier:DEIdentifierCreate()
                                                  builtin:0
                                                prototype:@"test"
                                       componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                     type:DEPatchTypeNormal
                                                     name:@"Test Patch"
                                                   inputs:inputs
                                                  outputs:@[]
                                               patchGraph:[DEPatchGraph empty]
                                           layerHierarchy:nil
                                               editorData:nil
                                      replaceableBuiltins:nil
                                         isPatchEphemeral:NO];
  return libraryMainForBuiltin(builtinMain);
}

- (DEPortModel *)portModelWithTag:(DEIdentifier)tag name:(NSString *)name
{
  return [[DEPortModel alloc] initWithName:name
                                identifier:DEIdentifierCreate()
                                       tag:tag
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (void)testDuplicatePortsWithTagDifferentName
{
  // Sets up a situation where ports 1 and 2 SHARE A TAG but have DIFFERENT names, confirming
  // that we do not accidentally update them to the same port reusing the identifier.
  const DEIdentifier firstPortTag = 1;
  NSString *const firstPortName = @"Port 1 Name";
  const DEIdentifier secondPortTag = firstPortTag;
  NSString *const secondPortName = @"Port 2 Name";
  const DEIdentifier thirdPortTag = 2;
  NSString *const thirdPortName = @"Port 3 Name";

  DEPatchLibraryMain *current = [self patchModelWithInputPorts:@[
    [self portModelWithTag:firstPortTag name:firstPortName],
    [self portModelWithTag:secondPortTag name:secondPortName],
  ]];
  DEPatchLibraryMain *updated = [self patchModelWithInputPorts:@[
    [self portModelWithTag:firstPortTag name:firstPortName],
    [self portModelWithTag:secondPortTag name:secondPortName],
    [self portModelWithTag:thirdPortTag name:thirdPortName],
  ]];

  DERoot *originalRoot = rootWithInstanceOfMain(current);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, updated).patch;
  XCTAssertNotEqual(upgradedRoot, originalRoot, @"Should need upgrade");

  NSArray<DEPortModel *> *upgradedPorts = upgradedRoot.patchGraph.patches.firstObject.inputs;
  XCTAssertTrue(upgradedPorts.count == 3, @"Should have upgraded ports to include new port");

  DEPortModel *firstPort = upgradedPorts[0];
  DEPortModel *secondPort = upgradedPorts[1];
  DEPortModel *thirdPort = upgradedPorts[2];
  XCTAssertTrue(firstPort.tag == firstPortTag, @"First port should keep tag.");
  XCTAssertTrue([firstPort.name isEqualToString:firstPortName], @"First port should keep name.");
  XCTAssertTrue(secondPort.tag == secondPortTag, @"Second port should keep tag.");
  XCTAssertTrue([secondPort.name isEqualToString:secondPortName], @"Second port should keep name.");
  XCTAssertTrue(thirdPort.tag == thirdPortTag, @"Third port should keep tag.");
  XCTAssertTrue([thirdPort.name isEqualToString:thirdPortName], @"Third port should keep name.");
  XCTAssertTrue(firstPort.identifier != secondPort.identifier,
                @"First port identifier should not match second port identifier.");
  XCTAssertTrue(secondPort.identifier != thirdPort.identifier,
                @"Second port identifier should not match third port identifier.");
}

- (void)testDuplicatePortsWithTagSameName
{
  // Sets up a situation where ports 1 and 2 SHARE A TAG and have the SAME name, confirming
  // that we do not accidentally update them to the same port reusing the identifier.
  const DEIdentifier firstPortTag = 1;
  NSString *const firstPortName = @"Shared Port Name";
  const DEIdentifier secondPortTag = firstPortTag;
  NSString *const secondPortName = firstPortName;
  const DEIdentifier thirdPortTag = 2;
  NSString *const thirdPortName = @"Port 3 Name";

  DEPatchLibraryMain *current = [self patchModelWithInputPorts:@[
    [self portModelWithTag:firstPortTag name:firstPortName],
    [self portModelWithTag:secondPortTag name:secondPortName],
  ]];
  DEPatchLibraryMain *updated = [self patchModelWithInputPorts:@[
    [self portModelWithTag:firstPortTag name:firstPortName],
    [self portModelWithTag:secondPortTag name:secondPortName],
    [self portModelWithTag:thirdPortTag name:thirdPortName],
  ]];

  DERoot *originalRoot = rootWithInstanceOfMain(current);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, updated).patch;
  XCTAssertNotEqual(upgradedRoot, originalRoot, @"Should need upgrade");

  NSArray<DEPortModel *> *upgradedPorts = upgradedRoot.patchGraph.patches.firstObject.inputs;
  XCTAssertTrue(upgradedPorts.count == 3, @"Should have upgraded ports to include new port");

  DEPortModel *firstPort = upgradedPorts[0];
  DEPortModel *secondPort = upgradedPorts[1];
  DEPortModel *thirdPort = upgradedPorts[2];
  XCTAssertTrue(firstPort.tag == firstPortTag, @"First port should keep tag.");
  XCTAssertTrue([firstPort.name isEqualToString:firstPortName], @"First port should keep name.");
  XCTAssertTrue(secondPort.tag == secondPortTag, @"Second port should keep tag.");
  XCTAssertTrue([secondPort.name isEqualToString:secondPortName], @"Second port should keep name.");
  XCTAssertTrue(thirdPort.tag == thirdPortTag, @"Third port should keep tag.");
  XCTAssertTrue([thirdPort.name isEqualToString:thirdPortName], @"Third port should keep name.");
  XCTAssertTrue(firstPort.identifier != secondPort.identifier,
                @"First port identifier should not match second port identifier.");
  XCTAssertTrue(secondPort.identifier != thirdPort.identifier,
                @"Second port identifier should not match third port identifier.");
}

- (void)testDuplicatePortsWithNoTagSameName
{
  // Sets up a situation where ports 1 and 2 have NO TAG and have the SAME name, confirming
  // that we do not accidentally update them to the same port reusing the identifier.
  const DEIdentifier firstPortTag = DEIdentifierInvalid;
  NSString *const firstPortName = @"Shared Port Name";
  const DEIdentifier secondPortTag = DEIdentifierInvalid;
  NSString *const secondPortName = firstPortName;
  const DEIdentifier thirdPortTag = 2;
  NSString *const thirdPortName = @"Port 3 Name";

  DEPatchLibraryMain *current = [self patchModelWithInputPorts:@[
    [self portModelWithTag:firstPortTag name:firstPortName],
    [self portModelWithTag:secondPortTag name:secondPortName],
  ]];
  DEPatchLibraryMain *updated = [self patchModelWithInputPorts:@[
    [self portModelWithTag:firstPortTag name:firstPortName],
    [self portModelWithTag:secondPortTag name:secondPortName],
    [self portModelWithTag:thirdPortTag name:thirdPortName],
  ]];

  DERoot *originalRoot = rootWithInstanceOfMain(current);
  DERoot *upgradedRoot = upgradeRootWithMain(originalRoot, updated).patch;
  XCTAssertNotEqual(upgradedRoot, originalRoot, @"Should need upgrade");

  NSArray<DEPortModel *> *upgradedPorts = upgradedRoot.patchGraph.patches.firstObject.inputs;
  XCTAssertTrue(upgradedPorts.count == 3, @"Should have upgraded ports to include new port");

  DEPortModel *firstPort = upgradedPorts[0];
  DEPortModel *secondPort = upgradedPorts[1];
  DEPortModel *thirdPort = upgradedPorts[2];
  XCTAssertTrue(firstPort.tag == firstPortTag, @"First port should keep tag.");
  XCTAssertTrue([firstPort.name isEqualToString:firstPortName], @"First port should keep name.");
  XCTAssertTrue(secondPort.tag == secondPortTag, @"Second port should keep tag.");
  XCTAssertTrue([secondPort.name isEqualToString:secondPortName], @"Second port should keep name.");
  XCTAssertTrue(thirdPort.tag == thirdPortTag, @"Third port should keep tag.");
  XCTAssertTrue([thirdPort.name isEqualToString:thirdPortName], @"Third port should keep name.");
  XCTAssertTrue(firstPort.identifier != secondPort.identifier,
                @"First port identifier should not match second port identifier.");
  XCTAssertTrue(secondPort.identifier != thirdPort.identifier,
                @"Second port identifier should not match third port identifier.");
}

@end
