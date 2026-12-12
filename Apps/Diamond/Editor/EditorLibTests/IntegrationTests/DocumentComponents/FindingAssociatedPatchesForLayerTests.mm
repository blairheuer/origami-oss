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

using namespace diamond::engine;

@interface DELayerToPatchesStateTests : XCTestCase
@end

@implementation DELayerToPatchesStateTests

static DELayerToPatchesState *_Nullable stateForEditor(DEEditor *const editor)
{
  auto *const container = editor.currentContainer;
  if (!container) {
    return nil;
  }

  auto *const stateManager =
    [[DELayerToPatchesStateManager alloc] initWithCurrentContainer:container
                                                 portValuesManager:editor.modelController.portValuesManager];
  return stateManager.layerToPatchesState;
}

- (void)test_findAssociatedBindingPatchesForSingleLayerPatch
{
  const DEIdentifier rectangleLayerPatchId = DEIdentifierCreate();
  const DEIdentifier blueBindingPatchIdA = DEIdentifierCreate();
  const DEIdentifier blueBindingPatchIdB = DEIdentifierCreate();

  DTComposition composition =
    DTComposition()
      .child(DTRectangle(rectangleLayerPatchId))
      .child(DTBinding({.patch = rectangleLayerPatchId, .tag = DELayerPortTag::Scale}, blueBindingPatchIdA))
      .child(DTBinding({.patch = rectangleLayerPatchId, .tag = DELayerPortTag::BackgroundColor}, blueBindingPatchIdB));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *const state = stateForEditor(testEditor.editor);
  NSSet<NSNumber *> *const patchIds = [state associatedPatchIdsForLayerId:rectangleLayerPatchId];
  XCTAssertTrue([patchIds containsObject:@(blueBindingPatchIdA)]);
  XCTAssertTrue([patchIds containsObject:@(blueBindingPatchIdB)]);
  XCTAssertTrue(patchIds.count == 2);
}

- (void)test_findAssociatedInteractionPatchesForSingleLayerPatch
{
  const DEIdentifier rectangleLayerPatchId = DEIdentifierCreate();
  const DEIdentifier interactionPatchId = DEIdentifierCreate();

  DTComposition composition =
    DTComposition()
      .child(DTRectangle(rectangleLayerPatchId))
      .child(DTBuiltinPatch(
               Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), interactionPatchId)
               .input("Layer", Value(Unstructured(rectangleLayerPatchId))));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *const state = stateForEditor(testEditor.editor);
  NSSet<NSNumber *> *const patchIds = [state associatedPatchIdsForLayerId:rectangleLayerPatchId];
  XCTAssertTrue([patchIds containsObject:@(interactionPatchId)]);
  XCTAssertTrue(patchIds.count == 1);
}

- (void)test_findAssociatedPatchesForMultipleLayerPatches
{
  const DEIdentifier rectangleLayerPatchIdA = DEIdentifierCreate();
  const DEIdentifier rectangleLayerPatchIdB = DEIdentifierCreate();
  const DEIdentifier interactionPatchIdA = DEIdentifierCreate();
  const DEIdentifier interactionPatchIdB = DEIdentifierCreate();
  const DEIdentifier blueBindingPatchIdA = DEIdentifierCreate();
  const DEIdentifier blueBindingPatchIdB = DEIdentifierCreate();

  DTComposition composition =
    DTComposition()
      .child(DTRectangle(rectangleLayerPatchIdA))
      .child(DTRectangle(rectangleLayerPatchIdB))
      .child(DTBuiltinPatch(
               Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), interactionPatchIdA)
               .input("Layer", Value(Unstructured(rectangleLayerPatchIdA))))
      .child(DTBuiltinPatch(
               Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), interactionPatchIdB)
               .input("Layer", Value(Unstructured(rectangleLayerPatchIdB))))
      .child(DTBinding({.patch = rectangleLayerPatchIdA, .tag = DELayerPortTag::Scale}, blueBindingPatchIdA))
      .child(DTBinding({.patch = rectangleLayerPatchIdB, .tag = DELayerPortTag::BackgroundColor}, blueBindingPatchIdB));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *const state = stateForEditor(testEditor.editor);
  NSSet<NSNumber *> *const patchIdsForLayerA = [state associatedPatchIdsForLayerId:rectangleLayerPatchIdA];
  XCTAssertTrue([patchIdsForLayerA containsObject:@(interactionPatchIdA)]);
  XCTAssertTrue([patchIdsForLayerA containsObject:@(blueBindingPatchIdA)]);
  XCTAssertTrue(patchIdsForLayerA.count == 2);
  NSSet<NSNumber *> *const patchIdsForLayerB = [state associatedPatchIdsForLayerId:rectangleLayerPatchIdB];
  XCTAssertTrue([patchIdsForLayerB containsObject:@(interactionPatchIdB)]);
  XCTAssertTrue([patchIdsForLayerB containsObject:@(blueBindingPatchIdB)]);
  XCTAssertTrue(patchIdsForLayerB.count == 2);
}

@end
