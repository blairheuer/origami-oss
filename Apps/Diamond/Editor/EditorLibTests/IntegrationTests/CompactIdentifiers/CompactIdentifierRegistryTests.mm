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
#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+LocalComponents.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompactIdentifierEntry.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DECompactIdentifierResolution.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

using namespace diamond::engine;

@interface CompactIdentifierRegistryTests : XCTestCase
@end

@implementation CompactIdentifierRegistryTests

- (void)_assertIdentifier:(DEIdentifier)identifier
               resolvesTo:(DECompactIdentifierEntry *)expectedEntry
                 registry:(DECompactIdentifierRegistry *)registry
{
  NSString *compactString = [registry compactStringForIdentifier:identifier];
  XCTAssertNotNil(compactString, @"%@ is not registered", expectedEntry);
  if (compactString) {
    XCTAssertEqualObjects([registry resolveCompactString:compactString],
                          [DECompactIdentifierResolution resolvedWithEntry:expectedEntry]);
  }
}

- (void)_assertPatch:(DEPatchInstance *)patch
      isRegisteredIn:(DECompactIdentifierRegistry *)registry
           container:(DEIdentifier)containerIdentifier
{
  XCTAssertNotNil(patch);
  [self _assertIdentifier:patch.identifier
               resolvesTo:[DECompactIdentifierEntry patchWithIdentifier:patch.identifier container:containerIdentifier]
                 registry:registry];
  XCTAssertGreaterThan(patch.inputs.count, 0, @"Expected the patch to have ports to check");
  for (DEPortModel *port in [patch.inputs arrayByAddingObjectsFromArray:patch.outputs]) {
    [self _assertIdentifier:port.identifier
                 resolvesTo:[DECompactIdentifierEntry portWithIdentifier:port.identifier owner:patch.identifier]
                   registry:registry];
  }
}

- (void)_assertPatchAndPorts:(DEPatchInstance *)patch areNotRegisteredIn:(DECompactIdentifierRegistry *)registry
{
  XCTAssertNil([registry entryForIdentifier:patch.identifier]);
  for (DEPortModel *port in [patch.inputs arrayByAddingObjectsFromArray:patch.outputs]) {
    XCTAssertNil([registry entryForIdentifier:port.identifier]);
  }
}

- (void)test_insertingAPatch_registersThePatchAndItsPorts_untilItIsUndone
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;

  // E1: The registry is cached while the root does not change.
  DECompactIdentifierRegistry *initialRegistry =
    [modelController compactIdentifierRegistryForContainer:modelController.composition.root];
  XCTAssertEqual(initialRegistry, [modelController compactIdentifierRegistryForContainerID:1000]);
  XCTAssertEqualObjects([initialRegistry entryForIdentifier:1000],
                        [DECompactIdentifierEntry containerWithIdentifier:1000]);
  XCTAssertNil([initialRegistry entryForIdentifier:3000]);

  // 1. Insert a Rectangle inside the Screen.
  [editor setFocus:[DEEditorFocus layerPatch:2000]];
  DEInsertionModel *im = [editor rootInsertionModel];
  im = [im insertInstanceFromLibrary:DTPatchConvertToLibraryInstance(testEditor.patchLibrary, DTRectangle(3000))
                          mainLookup:modelController.mainLookup];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // E2: A new registry has the Rectangle and all its ports.
  DEPatchInstance *rectangle = [modelController.composition.root findPatchWithIdentifier:3000];
  DECompactIdentifierRegistry *registry = [modelController compactIdentifierRegistryForContainerID:1000];
  XCTAssertNotEqual(initialRegistry, registry);
  [self _assertPatch:rectangle isRegisteredIn:registry container:1000];

  // 2. Undo
  [editor.undoManager undo];

  // E3: The Rectangle and its ports are gone.
  [self _assertPatchAndPorts:rectangle
          areNotRegisteredIn:[modelController compactIdentifierRegistryForContainerID:1000]];

  // 3. Redo
  [editor.undoManager redo];

  // E4: The Rectangle and its ports are back.
  [self _assertPatch:rectangle
      isRegisteredIn:[modelController compactIdentifierRegistryForContainerID:1000]
           container:1000];
}

- (void)test_creatingAComponent_registersItsInternalsInItsOwnRegistry_andTheInstanceInTheRoot
{
  // 0. Create the initial data.
  DTComposition c = DTComposition(1000).child(DTScreen(2000).child(DTRectangle(3000)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEModelController *modelController = editor.modelController;
  DEPatchInstance *rectangle = [modelController.composition.root findPatchWithIdentifier:3000];

  // 1. Group the Rectangle into a component named T1.
  [editor setFocus:[DEEditorFocus layerPatch:3000]];
  DEEditorConnectionManager *manager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:modelController.portValuesManager];
  DEInsertionModel *im =
    [[editor rootInsertionModel] createComponentWithName:@"T1"
                                     withSelectedPatches:editor.focus.selectedPatches
                                              portValues:modelController.portValuesManager.staticPortValues
                                                  device:modelController.device
                                            patchLibrary:testEditor.patchLibrary
                                       connectionManager:manager
                                            bindingState:testEditor.bindingsState
                                       rendererInspector:testEditor.rendererInspector
                                              mainLookup:modelController.mainLookup
                                            patchLayouts:nil
                                patchPrototypeNameLookup:modelController.prototypeNameLookup];
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  DEPatchInstance *instanceT1 = [modelController.composition.root findPatchWithIdentifier:editor.focus.selectedPatch];
  DEComponent *componentT1 = [modelController.composition documentComponentWithPrototype:instanceT1.prototype];
  XCTAssertNotNil(componentT1);
  const DEIdentifier componentIdentifier = componentT1.identifier;

  // E1: The component registry has the component, its ports and every internal patch and port.
  DECompactIdentifierRegistry *componentRegistry =
    [modelController compactIdentifierRegistryForContainerID:componentIdentifier];
  XCTAssertEqualObjects([componentRegistry entryForIdentifier:componentIdentifier],
                        [DECompactIdentifierEntry containerWithIdentifier:componentIdentifier]);
  for (DEPortModel *port in [componentT1.inputs arrayByAddingObjectsFromArray:componentT1.outputs]) {
    [self _assertIdentifier:port.identifier
                 resolvesTo:[DECompactIdentifierEntry portWithIdentifier:port.identifier owner:componentIdentifier]
                   registry:componentRegistry];
  }
  XCTAssertGreaterThan(componentT1.patchGraph.patches.count, 0);
  for (DEPatchInstance *patch in componentT1.patchGraph.patches) {
    [self _assertPatch:patch isRegisteredIn:componentRegistry container:componentIdentifier];
  }

  // E2: The root registry has the instance with its ports, and no longer the Rectangle.
  DECompactIdentifierRegistry *rootRegistry = [modelController compactIdentifierRegistryForContainerID:1000];
  [self _assertPatch:instanceT1 isRegisteredIn:rootRegistry container:1000];
  [self _assertPatchAndPorts:rectangle areNotRegisteredIn:rootRegistry];

  // 2. Undo
  [editor.undoManager undo];

  // E3: The component is gone and the Rectangle is back in the root.
  XCTAssertNil([modelController compactIdentifierRegistryForContainerID:componentIdentifier]);
  rootRegistry = [modelController compactIdentifierRegistryForContainerID:1000];
  [self _assertPatch:rectangle isRegisteredIn:rootRegistry container:1000];
  [self _assertPatchAndPorts:instanceT1 areNotRegisteredIn:rootRegistry];
}

- (void)test_resourcesSetOnPorts_getCompactIdentifiers_andTheRegistryOnlyChangesForNewResources
{
  // 0. Create the initial data.
  const DEIdentifier splitterA = 4000;
  const DEIdentifier splitterB = 4001;
  DTComposition c = DTComposition(1000)
                      .child(DTScreen(2000))
                      .child(DTSplitter(Type::IMAGE, "A", splitterA))
                      .child(DTSplitter(Type::IMAGE, "B", splitterB));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEModelController *modelController = testEditor.editor.modelController;
  const DEIdentifier portA =
    [modelController.composition.root findPatchWithIdentifier:splitterA].inputs.firstObject.identifier;
  const DEIdentifier portB =
    [modelController.composition.root findPatchWithIdentifier:splitterB].inputs.firstObject.identifier;
  const DEIdentifier oculus = 0x2D44B8C9E481034E;
  const DEIdentifier gradient = 0x7A11B8C9E481034E;
  XCTAssertNil([[modelController compactIdentifierRegistryForResources] compactStringForIdentifier:oculus]);

  // 1. Set an image on splitter A.
  [modelController.portValuesManager writeValue:[DEValue valueWithImage:oculus] forPort:portA];

  // E1: The image has a compact identifier with the resource prefix that resolves back to it.
  DECompactIdentifierRegistry *const withOculus = [modelController compactIdentifierRegistryForResources];
  NSString *const oculusCompactString = [withOculus compactStringForIdentifier:oculus];
  XCTAssertTrue([oculusCompactString hasPrefix:kDECompactIdentifierResourcePrefix], @"%@", oculusCompactString);
  XCTAssertEqualObjects(
    [withOculus resolveCompactString:oculusCompactString],
    [DECompactIdentifierResolution resolvedWithEntry:[DECompactIdentifierEntry resourceWithIdentifier:oculus]]);

  // 2. Set the same image on splitter B.
  [modelController.portValuesManager writeValue:[DEValue valueWithImage:oculus] forPort:portB];

  // E2: No new resource, so the registry is the same.
  XCTAssertEqual([modelController compactIdentifierRegistryForResources], withOculus);

  // 3. Replace the image on splitter A with another one.
  [modelController.portValuesManager writeValue:[DEValue valueWithImage:gradient] forPort:portA];

  // E3: A new registry has both images.
  DECompactIdentifierRegistry *const withBoth = [modelController compactIdentifierRegistryForResources];
  XCTAssertNotEqual(withBoth, withOculus);
  XCTAssertNotNil([withBoth compactStringForIdentifier:gradient]);
  XCTAssertNotNil([withBoth compactStringForIdentifier:oculus]);

  // 4. Replace the image on splitter B too, so no port references the first image anymore.
  [modelController.portValuesManager writeValue:[DEValue valueWithImage:gradient] forPort:portB];

  // E4: The first image keeps its compact identifier and the registry is the same.
  XCTAssertEqual([modelController compactIdentifierRegistryForResources], withBoth);
}

- (void)test_resourcesInTheLoadedValues_getCompactIdentifiers
{
  // 0. Create the initial data.
  const DEIdentifier splitter = 4000;
  DTComposition c = DTComposition(1000).child(DTScreen(2000)).child(DTSplitter(Type::IMAGE, "A", splitter));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEModelController *modelController = testEditor.editor.modelController;
  const DEIdentifier port =
    [modelController.composition.root findPatchWithIdentifier:splitter].inputs.firstObject.identifier;
  const DEIdentifier oculus = 0x2D44B8C9E481034E;
  XCTAssertNil([[modelController compactIdentifierRegistryForResources] compactStringForIdentifier:oculus]);

  // 1. Load the composition with an image set on the splitter.
  NSMutableDictionary<NSNumber *, DEValue *> *const values =
    [modelController.portValuesManager.staticPortValues mutableCopy];
  values[@(port)] = [DEValue valueWithImage:oculus];
  [modelController loadFromComposition:modelController.composition andValues:values];

  // E1: The image has a compact identifier.
  XCTAssertNotNil([[modelController compactIdentifierRegistryForResources] compactStringForIdentifier:oculus]);
}

@end
