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

#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEInsertionModel+LocalComponents.h>
#import <EditorLib/DEInsertionModel+WirelessMutations.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEComposition+GlobalVariables.h>
#import <Model/DEGlobalBroadcasterToReceiversState.h>
#import <Model/DEGlobalVariableSyncer.h>
#import <Model/DEWirelessReceiver.h>

using namespace diamond::engine;

@interface DECompositionTests : XCTestCase

@end

@interface DEComposition (Tests)
- (NSDictionary<NSString *, NSMutableArray<NSString *> *> *)findParentsOfEachContainer;
- (NSArray<DEWirelessReceiverOrigin *> *)findGlobalWirelessBroadcastersInContainer:(DEPatchContainer *)container;
- (NSArray<DEWirelessReceiverOrigin *> *)
  findAvailableGlobalWirelessBroadcastersForContainer:(DEPatchContainer *)container
                                              parents:(NSDictionary<NSString *, NSMutableArray<NSString *> *> *)
                                                        parentDictionary;
@end

@implementation DECompositionTests

- (void)testDocumentComponentsDependency
{
  DTComposition c =
    DTComposition(75121)
      .mainComponent(DTBasicLayerComponent("unrelatedComp", 65754, 15080))
      .mainComponent(
        DTBasicLayerComponent("outerComp", 62176, 17312).sublayer(DTLayerComponentInstance("innerComp", 13351)))
      .mainComponent(
        DTBasicLayerComponent("innerComp", 11188, 14648).sublayer(DTRectangle(84502).size(DTSize(81.00, 73.00))))
      .child(DTScreen(86857)
               .child(DTLayerComponentInstance("innerComp", 54957).position(DTAbsolute(97.50, 17.00)))
               .child(DTLayerComponentInstance("unrelatedComp", 87388).position(DTAbsolute(165.00, 246.00)))
               .child(DTLayerComponentInstance("outerComp", 11020).position(DTAbsolute(57.00, 150.00))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEComponent *unrelatedComp = [testEditor.modelController.composition componentByTestName:@"unrelatedComp"];
  XCTAssertNotNil(unrelatedComp);

  DEComponent *outerComp = [testEditor.modelController.composition componentByTestName:@"outerComp"];
  XCTAssertNotNil(outerComp);

  DEComponent *innerComp = [testEditor.modelController.composition componentByTestName:@"innerComp"];
  XCTAssertNotNil(innerComp);

  XCTAssertTrue([testEditor.modelController.composition component:outerComp hasDependencyOnComponent:innerComp],
                @"outerComp has an instance of innerComp, there's a dependency there.");
  XCTAssertFalse([testEditor.modelController.composition component:innerComp hasDependencyOnComponent:outerComp],
                 @"innerComp does not have any dependencies.");
  XCTAssertTrue([testEditor.modelController.composition component:innerComp hasDependencyOnComponent:innerComp],
                @"There's always a dependency onto a component itself");

  XCTAssertFalse([testEditor.modelController.composition component:innerComp hasDependencyOnComponent:unrelatedComp],
                 @"There are no dependencies from and to unrelatedComp");
  XCTAssertFalse([testEditor.modelController.composition component:outerComp hasDependencyOnComponent:unrelatedComp],
                 @"There are no dependencies from and to unrelatedComp");

  // Check ordering
  NSArray<NSString *> *orderedPrototypes =
    [testEditor.modelController.composition componentPrototypesInDependencyOrder];
  XCTAssertEqual(4,
                 orderedPrototypes.count,
                 @"Should have all three document components and one system component in ordered prototypes.");

  const NSInteger screenIndex = [orderedPrototypes indexOfObject:DEPatchPrototypeScreenTest];
  XCTAssertNotEqual(NSNotFound, screenIndex, @"Screen not found in ordered prototypes.");
  const NSInteger unrelatedCompIndex = [orderedPrototypes indexOfObject:unrelatedComp.prototype];
  XCTAssertNotEqual(NSNotFound, unrelatedCompIndex, @"unrelatedComp not found in ordered prototypes.");
  const NSInteger outerCompIndex = [orderedPrototypes indexOfObject:outerComp.prototype];
  XCTAssertNotEqual(NSNotFound, outerCompIndex, @"outerComp not found in ordered prototypes.");
  const NSInteger innerCompIndex = [orderedPrototypes indexOfObject:innerComp.prototype];
  XCTAssertNotEqual(NSNotFound, innerCompIndex, @"innerComp not found in ordered prototypes.");

  XCTAssertLessThan(innerCompIndex, outerCompIndex, @"innerComp should come before outerComp in ordered prototypes.");
}

- (void)test_mainVirtualSublayerForComponent
{
  // Build a composition with three components, two of which have virtual sublayer components.
  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponent1").sublayerContainer())
                      .mainComponent(DTBasicLayerComponent("MyComponent2").sublayerContainer())
                      .mainComponent(DTBasicLayerComponent("MyComponent3"));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEComposition *composition = testEditor.modelController.composition;

  // MyComponent1 and MyComponent1VirtualSublayer
  {
    DEComponent *myComponent1 =
      [composition documentComponentWithPrototype:DEDocumentComponentPrototypeWithName(@"MyComponent1")];
    XCTAssertNotNil(myComponent1, @"Could not find MyComponent1 component.");
    DEComponent *myComponent1VirtualSublayer =
      [composition virtualSublayerMainForComponentPrototype:myComponent1.prototype];
    XCTAssertNotNil(myComponent1VirtualSublayer, @"Could not find virtual sublayer main for MyComponent1.");
    NSString *expectedVirtualSublayerPrototype =
      [NSString stringWithFormat:@"%@.%@", DEPatchPrototypeVirtualSublayerPrefix, @"MyComponent1VirtualSublayer"];
    XCTAssertEqualObjects(myComponent1VirtualSublayer.prototype,
                          expectedVirtualSublayerPrototype,
                          @"Returned the wrong main for virtual sublayer for MyComponent1.");
  }

  // MyComponent2 and MyComponent2VirtualSublayer
  {
    DEComponent *myComponent2 =
      [composition documentComponentWithPrototype:DEDocumentComponentPrototypeWithName(@"MyComponent2")];
    XCTAssertNotNil(myComponent2, @"Could not find MyComponent2 component.");
    DEComponent *myComponent2VirtualSublayer =
      [composition virtualSublayerMainForComponentPrototype:myComponent2.prototype];
    XCTAssertNotNil(myComponent2VirtualSublayer, @"Could not find virtual sublayer main for MyComponent2.");
    NSString *expectedVirtualSublayerPrototype =
      [NSString stringWithFormat:@"%@.%@", DEPatchPrototypeVirtualSublayerPrefix, @"MyComponent2VirtualSublayer"];
    XCTAssertEqualObjects(myComponent2VirtualSublayer.prototype,
                          expectedVirtualSublayerPrototype,
                          @"Returned the wrong main for virtual sublayer for MyComponent2.");
  }

  // MyComponent3 and no virtual sublayer
  {
    DEComponent *myComponent3 =
      [composition documentComponentWithPrototype:DEDocumentComponentPrototypeWithName(@"MyComponent3")];
    XCTAssertNotNil(myComponent3, @"Could not find MyComponent3 component.");
    DEComponent *myComponent2VirtualSublayer =
      [composition virtualSublayerMainForComponentPrototype:myComponent3.prototype];
    XCTAssertNil(myComponent2VirtualSublayer, @"Should not have been able to find virtual sublayer for MyComponent3.");
  }
}

- (void)test_ItFindsParentsOfEveryContainerInComposition
{
  // Create a composition with nested components.
  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A", 30001).child(DTPatchComponentInstance("Component B", 30002)))
      .mainComponent(DTMainComponent("Component B", 30002).child(DTPatchComponentInstance("Component C", 30003)))
      .mainComponent(DTMainComponent("Component C", 30003))
      .child(DTPatchComponentInstance("Component A", 30001));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];

  DEComposition *composition = testEditor.modelController.composition;
  NSString *const componentAprototype = [composition componentByTestName:@"Component A"].prototype;
  NSString *const componentBprototype = [composition componentByTestName:@"Component B"].prototype;
  NSString *const componentCprototype = [composition componentByTestName:@"Component C"].prototype;

  NSDictionary<NSString *, NSMutableArray<NSString *> *> *parentsOfEachContainer =
    [composition findParentsOfEachContainer];
  NSMutableDictionary<NSString *, NSMutableArray<NSString *> *> *correctParents = [NSMutableDictionary new];
  correctParents[componentAprototype] = [@[ @"root" ] mutableCopy];
  correctParents[componentBprototype] = [@[ componentAprototype ] mutableCopy];
  correctParents[componentCprototype] = [@[ componentBprototype ] mutableCopy];

  // Confirm the correct parents were found
  XCTAssertTrue([parentsOfEachContainer isEqual:[correctParents copy]]);
}

- (void)test_ItFindsAvailableGlobalWirelessBroadcastersForAGivenContainer
{
  // Create a composition with nested components and global wireless broadcasters
  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A", 12352)
                       .child(DTWirelessBroadcasterPatch(
                         Type::FLOAT, "globalBroadcasterA1", 5001, DEPatchEditorDataVariableScope::Global))
                       .child(DTPatchComponentInstance("Component B")))
      .mainComponent(DTMainComponent("Component B", 30002)
                       .child(DTWirelessBroadcasterPatch(
                         Type::FLOAT, "globalBroadcasterA2", 5002, DEPatchEditorDataVariableScope::Global)))
      .child(DTPatchComponentInstance("Component A"))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcasterRoot1", 5003, DEPatchEditorDataVariableScope::Global));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];

  DEComposition *composition = testEditor.modelController.composition;
  DEComponent *componentB = [composition componentByTestName:@"Component B"];

  NSDictionary<NSString *, NSMutableArray<NSString *> *> *parentDictionary = [composition findParentsOfEachContainer];

  NSArray<DEWirelessReceiverOrigin *> *availableGlobalWirelessBroadcasters =
    [composition findAvailableGlobalWirelessBroadcastersForContainer:componentB parents:parentDictionary];
  // Method should find the correct global wireless broadcasters in Component A and Component B that a receiver in Component B can use
  XCTAssertEqual(
    availableGlobalWirelessBroadcasters.count,
    3,
    @"Did not find the correct number of available global wireless broadcasters for the receiver in Component B.");
}

- (void)test_ItFindsAllGlobalWirelessBroadcastersInGivenContainer
{
  // Create a composition with global wireless broadcasters
  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A", 12352)
                       .child(DTWirelessBroadcasterPatch(
                         Type::FLOAT, "globalBroadcasterA1", 5001, DEPatchEditorDataVariableScope::Global))
                       .child(DTWirelessBroadcasterPatch(
                         Type::FLOAT, "globalBroadcasterA2", 5002, DEPatchEditorDataVariableScope::Global)))
      .child(DTPatchComponentInstance("Component A"))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcasterRoot1", 5003, DEPatchEditorDataVariableScope::Global));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];

  DEComposition *composition = testEditor.modelController.composition;
  DEComponent *componentA = [composition componentByTestName:@"Component A"];

  NSArray<DEWirelessReceiverOrigin *> *globalWirelessBroadcastersInCurrentContainer =
    [composition findGlobalWirelessBroadcastersInContainer:componentA];
  // Method should find the global wireless broadcaster in Component A
  XCTAssertEqual(globalWirelessBroadcastersInCurrentContainer.count,
                 2,
                 @"Did not find the correct number of global wireless broadcasters in the root.");
}

- (void)test_ItCreatesCascadingGlobalVariableState
{
  // Create a composition with nested components and global wireless broadcasters
  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A", 12352)
                       .child(DTWirelessBroadcasterPatch(
                         Type::FLOAT, "globalBroadcasterA1", 5001, DEPatchEditorDataVariableScope::Global))
                       .child(DTPatchComponentInstance("Component B")))
      .mainComponent(DTMainComponent("Component B", 30002)
                       .child(DTWirelessBroadcasterPatch(
                         Type::FLOAT, "globalBroadcasterA2", 5002, DEPatchEditorDataVariableScope::Global)))
      .child(DTPatchComponentInstance("Component A"))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcasterRoot1", 5003, DEPatchEditorDataVariableScope::Global));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];

  DEComposition *composition = testEditor.modelController.composition;
  DECascadingGlobalVariableState *cascadingGlobalVariableState = [composition cascadingGlobalVariableState];

  // Create the correct global variable state
  NSMutableDictionary<NSString *, DEContainerGlobalVariableState *> *correctContainerState = [NSMutableDictionary new];
  NSDictionary<NSString *, NSMutableArray<NSString *> *> *parentDictionary = [composition findParentsOfEachContainer];
  for (DEPatchContainer *subcomponent in composition.documentComponents) {
    NSArray<DEWirelessReceiverOrigin *> *availableGlobalBroadcasters =
      [composition findAvailableGlobalWirelessBroadcastersForContainer:subcomponent parents:parentDictionary];
    DEContainerGlobalVariableState *singleContainerState =
      [[DEContainerGlobalVariableState alloc] initWithAvailableGlobalWirelessBroadcasters:availableGlobalBroadcasters];
    correctContainerState[subcomponent.prototype] = singleContainerState;
  }
  NSArray<DEWirelessReceiverOrigin *> *availableGlobalWirelessBroadcastersForRoot =
    [composition findAvailableGlobalWirelessBroadcastersForContainer:composition.root parents:parentDictionary];

  DEContainerGlobalVariableState *containerGlobalVariableStateForRoot = [[DEContainerGlobalVariableState alloc]
    initWithAvailableGlobalWirelessBroadcasters:availableGlobalWirelessBroadcastersForRoot];

  correctContainerState[@"root"] = containerGlobalVariableStateForRoot;

  // Confirm that the method returned the correct cascading global variable state
  XCTAssertTrue([correctContainerState isEqual:cascadingGlobalVariableState.containerGlobalVariableStates]);
}

- (void)test_ItFindsAllReceiversAndPortsWithTheirAssociatedBroadcaster
{
  const DEIdentifier globalBroadcaster1ID = 5001;
  const DEIdentifier globalBroadcaster2ID = 5002;
  const DEIdentifier wirelessReceiver1ID = 5003;
  const DEIdentifier wirelessReceiver2ID = 5004;
  const DEIdentifier mainComponentAID = 123987;
  const DEIdentifier instanceComponentAID = 56789;
  const DEIdentifier mainComponentBID = 246810;
  const DEIdentifier instanceComponentBID = 13579;

  // Create a composition with nested components and global wireless broadcasters
  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A", mainComponentAID)
                       .child(DTWirelessReceiverPatch(
                         Type::FLOAT, "globalBroadcaster", wirelessReceiver1ID, DEPatchEditorDataVariableScope::Local))
                       .child(DTPatchComponentInstance("Component B", instanceComponentBID)))
      .mainComponent(
        DTMainComponent("Component B", mainComponentBID)
          .child(DTWirelessBroadcasterPatch(
            Type::FLOAT, "globalBroadcaster", globalBroadcaster2ID, DEPatchEditorDataVariableScope::Global))
          .child(DTWirelessReceiverPatch(
            Type::FLOAT, "globalBroadcaster", wirelessReceiver2ID, DEPatchEditorDataVariableScope::Local)))
      .child(DTPatchComponentInstance("Component A", instanceComponentAID))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcaster", globalBroadcaster1ID, DEPatchEditorDataVariableScope::Global));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;

  DEComposition *composition = editor.modelController.composition;
  // Find the broadcaster, components,  and receivers
  DEPatchInstance *broadcaster = [composition.root findPatchWithIdentifier:globalBroadcaster1ID];
  XCTAssertNotNil(broadcaster, @"Unable to find the global broadcaster in the root.");
  DEPatchContainer *componentA = [editor.modelController.composition componentByTestName:@"Component A"];
  XCTAssertNotNil(componentA, @"Unable to find ComponentA.");
  DEPatchContainer *componentB = [editor.modelController.composition componentByTestName:@"Component B"];
  XCTAssertNotNil(componentB, @"Unable to find ComponentB.");

  // Sync the global variables on each container in the correct order
  // Enter main componentA
  [editor editMainComponentAndPushOnStack:componentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the wireless receiver in componentA
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiver1ID
                                connectedToGlobalBroadcasterWithType:broadcaster.inputs[0].typeInfo
                                                             andName:broadcaster.name
                                                    withPatchLibrary:testEditor.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Get the receiver from the updated instance of A
  DEPatchInstance *receiverA = [testEditor.editor.currentContainer findPatchWithIdentifier:wirelessReceiver1ID];
  XCTAssertNotNil(receiverA, @"Unable to find the wireless receiver in Component A.");

  // Go back to the root
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Enter main componentB
  DEPatchContainer *mainComponentB = [editor.modelController.composition componentByTestName:@"Component B"];
  XCTAssertNotNil(mainComponentB, @"Unable to find main Component B.");
  [editor editMainComponentAndPushOnStack:mainComponentB observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the wireless receiver in componentB
  DEInsertionModel *im2 =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiver2ID
                                connectedToGlobalBroadcasterWithType:broadcaster.inputs[0].typeInfo
                                                             andName:broadcaster.name
                                                    withPatchLibrary:testEditor.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables
  XCTAssert([editor insertInsertionModel:im2 priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Get the receiver from the updated instance of B
  DEPatchInstance *receiverB = [testEditor.editor.currentContainer findPatchWithIdentifier:wirelessReceiver2ID];
  XCTAssertNotNil(receiverB, @"Unable to find the wireless receiver in Component B.");

  // Go back to the root
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];
  // Update the composition
  composition = editor.modelController.composition;
  // Grab the newly exposed global proxy port
  DEPortModel *proxyPort = [composition.root findPatchWithIdentifier:instanceComponentAID].inputs[0];
  XCTAssertNotNil(proxyPort, @"Unable to find the global proxy port on Component A.");

  DECascadingGlobalVariableState *cascadingGlobalVariableState = [composition cascadingGlobalVariableState];

  // Create the correct map of global broadcaster to associated global wireless receivers
  DEWirelessReceiverOrigin *broadcaster1 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:broadcaster.name
                                               broadcasterPatchTypeInfo:broadcaster.outputs[0].typeInfo
                                                              container:@"root"];
  DEWirelessReceiverOrigin *broadcaster2 =
    [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:broadcaster.name
                                               broadcasterPatchTypeInfo:broadcaster.outputs[0].typeInfo
                                                              container:componentB.prototype];

  NSArray<DEWirelessReceiver *> *receivers1 =
    [NSArray arrayWithObject:[[DEWirelessReceiver alloc] initWithReceiverName:receiverA.name
                                                             receiverTypeInfo:receiverA.inputs[0].typeInfo
                                                              receiverPatchID:wirelessReceiver1ID
                                                               receiverPortID:receiverA.inputs[0].identifier
                                                                    container:componentA.prototype]];
  NSArray<DEWirelessReceiver *> *receivers2 =
    [NSArray arrayWithObject:[[DEWirelessReceiver alloc] initWithReceiverName:receiverB.name
                                                             receiverTypeInfo:receiverB.inputs[0].typeInfo
                                                              receiverPatchID:wirelessReceiver2ID
                                                               receiverPortID:receiverB.inputs[0].identifier
                                                                    container:componentB.prototype]];

  NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *broadcasterToReceivers =
    @{broadcaster1 : receivers1, broadcaster2 : receivers2};

  // Confirm that the list of receivers is correct
  XCTAssertEqualObjects(broadcasterToReceivers,
                        cascadingGlobalVariableState.globalBroadcasterToReceiversState.globalBroadcasterToAllReceivers);

  // Create the correct map of global broadcaster to associated global proxy ports
  NSArray<DEWirelessReceiver *> *ports1 =
    [NSArray arrayWithObject:[[DEWirelessReceiver alloc] initWithReceiverName:proxyPort.name
                                                             receiverTypeInfo:proxyPort.typeInfo
                                                              receiverPatchID:instanceComponentAID
                                                               receiverPortID:proxyPort.identifier
                                                                    container:@"root"]];
  NSDictionary<DEWirelessReceiverOrigin *, NSArray<DEWirelessReceiver *> *> *broadcasterToProxyPorts = @{
    broadcaster1 : ports1,
  };

  // Confirm that the list of proxy ports is correct
  XCTAssertEqualObjects(broadcasterToProxyPorts,
                        cascadingGlobalVariableState.globalBroadcasterToReceiversState.globalBroadcasterToProxyPorts);
}

- (void)test_SetComponentSourceUUID
{
  auto *const componentSourceUUID = [DComponentReferenceSourceUUID generate];

  // Create a composition with nested components and global wireless broadcasters
  DTComposition c = DTComposition().componentSourceUUID(
    diamond::engine::ComponentReference::SourceUUID(diamond::fromNSString(componentSourceUUID.UUID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;

  auto *const composition = editor.modelController.composition;
  XCTAssertEqualObjects(composition.componentSourceUUID, componentSourceUUID);

  DComponentReferenceSourceUUID *const updatedComponentSourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const updatedComposition = [composition compositionWithComponentSourceUUID:updatedComponentSourceUUID];
  XCTAssertEqualObjects(composition.root, updatedComposition.root);
  XCTAssertEqualObjects(composition.legacyDocumentComponents, updatedComposition.legacyDocumentComponents);
  XCTAssertEqualObjects(composition.legacyExternalComponents, updatedComposition.legacyExternalComponents);
  XCTAssertNotEqualObjects(composition.componentSourceUUID, updatedComposition.componentSourceUUID);
  XCTAssertEqualObjects(updatedComposition.componentSourceUUID, updatedComponentSourceUUID);
}

- (void)test_KeepsComponentSourceUUID
{
  DTComposition c = DTComposition().child(
    DTScreen().child(DTRectangle(3000).position(DTAbsolute(117.5, 263.5)).size(DTSize(140, 140))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;

  DComponentReferenceSourceUUID *const componentSourceUUID = editor.modelController.composition.componentSourceUUID;
  XCTAssertTrue(componentSourceUUID.UUID.length > 0, @"Document should have a componentSourceUUID.");

  DEInsertionModel *im = [[editor rootInsertionModel]
     createComponentWithName:@"Component"
         withSelectedPatches:@[ @3000 ]
                  portValues:editor.modelController.portValuesManager.staticPortValues
                      device:editor.modelController.device
                patchLibrary:testEditor.patchLibrary
           connectionManager:[[DEEditorConnectionManager alloc]
                               initWithPortValuesManager:editor.modelController.portValuesManager]
                bindingState:testEditor.bindingsState
           rendererInspector:testEditor.rendererInspector
                  mainLookup:editor.modelController.mainLookup
                patchLayouts:nil
    patchPrototypeNameLookup:editor.modelController.prototypeNameLookup];

  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  XCTAssertEqualObjects(editor.modelController.composition.componentSourceUUID,
                        componentSourceUUID,
                        @"Document should have the same componentSourceUUID after inserting component.");
}

- (void)test_externalComponentWithSameMainComponentReference
{
  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  const DEIdentifier root_componentX_id = DEIdentifierCreate();

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name));

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c =
    DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                            .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c systems:{s} settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *composition = testEditor.modelController.composition;

  // External main
  auto *const externalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
  auto *const externalComponentReference = externalComponentMain.component.componentReference;
  XCTAssertTrue(externalComponentReference.isExternalComponent);

  {
    // Test loading main with same component reference.
    XCTAssertEqualObjects(externalComponentMain,
                          [composition externalComponentWithSameMainComponentReference:externalComponentReference]);
  }

  {
    // Test loading main with different version.
    auto *const otherExternalComponentReference =
      [externalComponentReference withVersionUUID:[DComponentReferenceVersionUUID generate]];
    XCTAssertEqualObjects(
      externalComponentMain,
      [composition externalComponentWithSameMainComponentReference:otherExternalComponentReference]);
  }

  {
    // Test loading main with different legacy prototype.
    auto *const otherExternalComponentReference =
      [externalComponentReference withLegacyPrototype:@"fake.legacy.prototype"];
    XCTAssertEqualObjects(
      externalComponentMain,
      [composition externalComponentWithSameMainComponentReference:otherExternalComponentReference]);
  }

  {
    // Test loading main with different version and legacy prototype.
    auto *const otherExternalComponentReference = [[externalComponentReference
      withVersionUUID:[DComponentReferenceVersionUUID generate]] withLegacyPrototype:@"fake.legacy.prototype"];
    XCTAssertEqualObjects(
      externalComponentMain,
      [composition externalComponentWithSameMainComponentReference:otherExternalComponentReference]);
  }

  {
    // Test loading main with different source.
    auto *const otherExternalComponentReference =
      [externalComponentReference withSourceUUID:[DComponentReferenceSourceUUID generate]];
    XCTAssertNil([composition externalComponentWithSameMainComponentReference:otherExternalComponentReference]);
  }

  {
    // Test loading main with different main.
    auto *const otherExternalComponentReference =
      [externalComponentReference withMainUUID:[DComponentReferenceMainUUID generate]];
    XCTAssertNil([composition externalComponentWithSameMainComponentReference:otherExternalComponentReference]);
  }
}

@end
