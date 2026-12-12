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

#import <EditorLib/DELayerToPatchesStateManager.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DELayerPatchAssociationModel.h>
#import <Model/DELayerToPatchesState.h>

@interface DELayerToPatchesStateManagerTests : XCTestCase
@end

@implementation DELayerToPatchesStateManagerTests

#pragma mark - Helpers

static DELayerToPatchesStateManager *managerForEditor(DEEditor *const editor)
{
  auto *const container = editor.currentContainer;
  if (!container) {
    return nil;
  }
  return [[DELayerToPatchesStateManager alloc] initWithCurrentContainer:container
                                                      portValuesManager:editor.modelController.portValuesManager];
}

#pragma mark - Init with empty container

- (void)testInitWithEmptyContainer_ReturnsEmptyState
{
  DTComposition composition = DTComposition();

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);
  XCTAssertNotNil(manager, @"Manager should not be nil");

  auto *const state = manager.layerToPatchesState;
  XCTAssertNotNil(state, @"State should not be nil after init");
  XCTAssertEqual(
    state.invalidLayerAssociationModels.count, (NSUInteger)0, @"Empty container should have no invalid associations");
}

#pragma mark - updateWithInsertedPatches

- (void)testUpdateWithInsertedPatches_WithBindingPatch_AddsAssociation
{
  const DEIdentifier rectId = DEIdentifierCreate();
  const DEIdentifier bindingId = DEIdentifierCreate();

  DTComposition composition = DTComposition()
                                .child(DTRectangle(rectId))
                                .child(DTBinding({.patch = rectId, .tag = DELayerPortTag::Scale}, bindingId));

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);
  auto *const container = testEditor.editor.currentContainer;

  DEPatchInstance *bindingPatch = [container findPatchWithIdentifier:bindingId];
  XCTAssertNotNil(bindingPatch, @"Binding patch should exist");

  // Remove the binding first so we can test re-insertion
  [manager updateWithDeletedPatches:[NSSet setWithObject:bindingPatch]];
  NSSet<NSNumber *> *const patchIdsAfterDelete = [manager.layerToPatchesState associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIdsAfterDelete.count, (NSUInteger)0, @"Layer should have no associations after deletion");

  // Re-insert the same binding patch from the same container
  BOOL changed = [manager updateWithInsertedPatches:[NSSet setWithObject:bindingPatch]];
  XCTAssertTrue(changed, @"Re-inserting a previously deleted binding patch should return YES");

  NSSet<NSNumber *> *const patchIdsAfterInsert = [manager.layerToPatchesState associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(
    patchIdsAfterInsert.count, (NSUInteger)1, @"Layer should have one association after re-inserting binding");
}

- (void)testUpdateWithInsertedPatches_DuplicateInsertion_DoesNotDuplicate
{
  const DEIdentifier rectId = DEIdentifierCreate();
  const DEIdentifier bindingId = DEIdentifierCreate();

  DTComposition composition = DTComposition()
                                .child(DTRectangle(rectId))
                                .child(DTBinding({.patch = rectId, .tag = DELayerPortTag::Scale}, bindingId));

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);

  // The binding is already registered during init
  DEPatchInstance *bindingPatch = [testEditor.editor.currentContainer findPatchWithIdentifier:bindingId];
  XCTAssertNotNil(bindingPatch, @"Binding patch should exist");

  // Inserting the same patch again should not change state
  BOOL changed = [manager updateWithInsertedPatches:[NSSet setWithObject:bindingPatch]];
  XCTAssertFalse(changed, @"Re-inserting an already registered patch should return NO");

  auto *const state = manager.layerToPatchesState;
  NSSet<NSNumber *> *const patchIds = [state associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIds.count, (NSUInteger)1, @"Should still have exactly one association, not duplicated");
}

#pragma mark - updateWithDeletedPatches with layer patch

- (void)testUpdateWithDeletedPatches_DeletingLayerPatch_RemovesAllAssociations
{
  const DEIdentifier rectId = DEIdentifierCreate();
  const DEIdentifier bindingA = DEIdentifierCreate();
  const DEIdentifier bindingB = DEIdentifierCreate();

  DTComposition composition = DTComposition()
                                .child(DTRectangle(rectId))
                                .child(DTBinding({.patch = rectId, .tag = DELayerPortTag::Scale}, bindingA))
                                .child(DTBinding({.patch = rectId, .tag = DELayerPortTag::BackgroundColor}, bindingB));

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);

  // Verify initial state has 2 associations
  auto *const stateBefore = manager.layerToPatchesState;
  NSSet<NSNumber *> *const patchIdsBefore = [stateBefore associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIdsBefore.count, (NSUInteger)2, @"Should have two associations before deletion");

  // Delete the layer patch itself
  DEPatchInstance *layerPatch = [testEditor.editor.currentContainer findPatchWithIdentifier:rectId];
  XCTAssertNotNil(layerPatch, @"Layer patch should exist");

  BOOL changed = [manager updateWithDeletedPatches:[NSSet setWithObject:layerPatch]];
  XCTAssertTrue(changed, @"Deleting a layer patch should return YES");

  auto *const stateAfter = manager.layerToPatchesState;
  NSSet<NSNumber *> *const patchIdsAfter = [stateAfter associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIdsAfter.count, (NSUInteger)0, @"All associations should be removed after deleting the layer");
}

#pragma mark - State caching

- (void)testLayerToPatchesState_ReturnsCachedInstance
{
  DTComposition composition = DTComposition().child(DTRectangle(DEIdentifierCreate()));

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);
  auto *const state1 = manager.layerToPatchesState;
  auto *const state2 = manager.layerToPatchesState;

  XCTAssertTrue(state1 == state2, @"Subsequent calls should return the same cached instance");
}

#pragma mark - State invalidation after deletion

- (void)testStateInvalidation_AfterDeletingBindingPatch_StateIsRecreated
{
  const DEIdentifier rectId = DEIdentifierCreate();
  const DEIdentifier bindingId = DEIdentifierCreate();

  DTComposition composition = DTComposition()
                                .child(DTRectangle(rectId))
                                .child(DTBinding({.patch = rectId, .tag = DELayerPortTag::Scale}, bindingId));

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);
  auto *const stateBefore = manager.layerToPatchesState;
  NSSet<NSNumber *> *const patchIdsBefore = [stateBefore associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIdsBefore.count, (NSUInteger)1, @"Should have one association before deletion");

  // Find the actual binding patch instance to delete
  auto *const container = testEditor.editor.currentContainer;
  DEPatchInstance *bindingPatch = [container findPatchWithIdentifier:bindingId];
  XCTAssertNotNil(bindingPatch, @"Binding patch should exist in container");

  BOOL changed = [manager updateWithDeletedPatches:[NSSet setWithObject:bindingPatch]];
  XCTAssertTrue(changed, @"Deleting a binding patch should return YES");

  auto *const stateAfter = manager.layerToPatchesState;
  XCTAssertTrue(stateBefore != stateAfter, @"State should be a new instance after deletion");
  NSSet<NSNumber *> *const patchIdsAfter = [stateAfter associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIdsAfter.count, (NSUInteger)0, @"Should have no associations after deleting the binding");
}

#pragma mark - Layer with no associations

- (void)testLayerWithNoBindings_HasNoAssociations
{
  const DEIdentifier rectId = DEIdentifierCreate();

  DTComposition composition = DTComposition().child(DTRectangle(rectId));

  NSError *error = nil;
  DETestEditorSettings settings;
  settings.useRenderer = NO;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition
                                                                  settings:settings
                                                                      test:self
                                                                     error:&error];
  XCTAssertNil(error, @"Editor creation error: %@", error.description);

  auto *const manager = managerForEditor(testEditor.editor);
  XCTAssertNotNil(manager, @"Manager should not be nil");

  auto *const state = manager.layerToPatchesState;
  NSSet<NSNumber *> *const patchIds = [state associatedPatchIdsForLayerId:rectId];
  XCTAssertEqual(patchIds.count, (NSUInteger)0, @"Layer with no bindings should have no associations");
}

@end
