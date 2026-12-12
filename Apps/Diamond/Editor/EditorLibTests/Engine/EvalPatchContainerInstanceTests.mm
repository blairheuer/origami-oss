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

#import <EditorTestInfra/DETestEditor.h>
#import <Engine/core/builtins.h>
#import <Engine/core/engine.h>
#import <Engine/evaluation/EvalCompositionStaticValueManager.h>
#import <Engine/evaluation/EvalContainer.h>
#import <Engine/evaluation/EvalContainerInstance.h>
#import <Engine/evaluation/EvalLayerRootInstance.h>
#import <Engine/evaluation/EvalTreeBuilder.h>
#import <Engine/execution/ExecRoot.h>
#import <Model/DEPatchModel+Mutations.h>
#import <diamond/foundation/ExecPatch.h>
#import <diamond/foundation/PatchIDLoopIndex_generated.h>
#import <diamond/foundation/PatchIndexPath.h>

using namespace diamond::engine;

@interface EvalContainerInstanceTests : XCTestCase
@end

@implementation EvalContainerInstanceTests

- (void)test_pruneChildBuiltinInstances
{
  const ID aBuiltinID = 73874;
  const ID bBuiltinID = 57345;
  const ID cBuiltinID = 24845;
  FrameNumber currentFrame = 1;

  // First, create a composition with builtin instance A and builtin instance B
  DTComposition c = DTComposition(75121).child(DTRectangle(aBuiltinID)).child(DTRectangle(bBuiltinID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.rendererTimeout = 10}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto compositionStaticValues = std::make_shared<EvalCompositionStaticValueManager>(testEditor.engine->composition());

  // Build the initial root instance
  auto execComposition = testEditor.engine->execComposition();
  std::unique_ptr<EvalContainerInstance> rootInstance = nullptr;
  std::unique_ptr<EvalLayerRootInstance> rootEvalLayer = nullptr;
  auto rootRunLoop = EvalContainerRunLoop(nullptr);
  EvalTreeBuilder::buildRootContainerInstance(rootInstance,
                                              execComposition->root(),
                                              rootEvalLayer,
                                              &rootRunLoop,
                                              compositionStaticValues.get(),
                                              execComposition.get(),
                                              nullptr,
                                              currentFrame);

  // Confirm the subpatch instances exist as expected.
  const auto *constRootContainerInstance = rootInstance.get();
  const auto *constRootContainer = constRootContainerInstance->evalContainer(0);
  XCTAssertTrue(constRootContainer->builtinInstanceWithID(aBuiltinID) != nullptr);
  XCTAssertTrue(constRootContainer->builtinInstanceWithID(bBuiltinID) != nullptr);
  XCTAssertTrue(constRootContainer->builtinInstanceWithID(cBuiltinID) == nullptr);

  // Second, let's remove builtin instance B and add builtin instance C
  DEPatchInstance *bPatch = [testEditor.modelController.composition.root findPatchWithIdentifier:bBuiltinID];
  DEPatchInstance *cPatch = [bPatch copyByApplyingIdentifierMap:^DEIdentifier(DEIdentifier identifier) {
    return identifier == bBuiltinID ? cBuiltinID : identifier;
  }];
  DEInsertionModel *im = [testEditor.editor rootInsertionModel];
  DERoot *root = im.patch;
  root = [root modelByDeletingPatchesWithIdentifiers:@[ @(bBuiltinID) ]];
  root = [root modelByAddingPatch:cPatch];
  im = [im insertionModelWithPatch:root];
  [testEditor.editor insertInsertionModel:im];

  // Update our root instance
  execComposition = testEditor.engine->execComposition();
  EvalTreeBuilder::buildRootContainerInstance(rootInstance,
                                              execComposition->root(),
                                              rootEvalLayer,
                                              &rootRunLoop,
                                              compositionStaticValues.get(),
                                              execComposition.get(),
                                              nullptr,
                                              currentFrame);

  // Confirm the subpatch instances exist as expected, after update.
  XCTAssertTrue(constRootContainer->builtinInstanceWithID(aBuiltinID) != nullptr);
  XCTAssertTrue(constRootContainer->builtinInstanceWithID(bBuiltinID) == nullptr);
  XCTAssertTrue(constRootContainer->builtinInstanceWithID(cBuiltinID) != nullptr);
}

- (void)test_pruneChildPatchContainerInstances
{
  const ID aPatchContainerID = 73874;
  const ID bPatchContainerID = 57345;
  const ID cPatchContainerID = 24845;
  FrameNumber currentFrame = 1;

  // First, create a composition with component instance A and component instance B
  DTComposition c = DTComposition(75121)
                      .mainComponent(DTBasicLayerComponent("A", 18324, 71540))
                      .child(DTLayerComponentInstance("A", aPatchContainerID))
                      .child(DTLayerComponentInstance("A", bPatchContainerID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.rendererTimeout = 10}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto compositionStaticValues = std::make_shared<EvalCompositionStaticValueManager>(testEditor.engine->composition());

  // Build the initial root instance
  auto execComposition = testEditor.engine->execComposition();
  std::unique_ptr<EvalContainerInstance> rootInstance = nullptr;
  std::unique_ptr<EvalLayerRootInstance> rootEvalLayer = nullptr;
  auto rootRunLoop = EvalContainerRunLoop(nullptr);
  EvalTreeBuilder::buildRootContainerInstance(rootInstance,
                                              execComposition->root(),
                                              rootEvalLayer,
                                              &rootRunLoop,
                                              compositionStaticValues.get(),
                                              execComposition.get(),
                                              nullptr,
                                              currentFrame);

  // Confirm the component instances exist as expected.
  const auto *constRootContainerInstance = rootInstance.get();
  const auto *constRootContainer = constRootContainerInstance->evalContainer(0);
  XCTAssertTrue(constRootContainer->patchContainerInstanceWithID(aPatchContainerID) != nullptr);
  XCTAssertTrue(constRootContainer->patchContainerInstanceWithID(bPatchContainerID) != nullptr);
  XCTAssertTrue(constRootContainer->patchContainerInstanceWithID(cPatchContainerID) == nullptr);

  // Second, let's remove component instance B and add component instance C
  DEPatchInstance *bComponentInstance =
    [testEditor.modelController.composition.root findPatchWithIdentifier:bPatchContainerID];
  DEPatchInstance *cComponentInstance =
    [bComponentInstance copyByApplyingIdentifierMap:^DEIdentifier(DEIdentifier identifier) {
      return identifier == bPatchContainerID ? cPatchContainerID : identifier;
    }];
  DEInsertionModel *im = [testEditor.editor rootInsertionModel];
  DERoot *root = im.patch;
  root = [root modelByDeletingPatchesWithIdentifiers:@[ @(bPatchContainerID) ]];
  root = [root modelByAddingPatch:cComponentInstance];
  im = [im insertionModelWithPatch:root];
  [testEditor.editor insertInsertionModel:im];

  // Update our root instance
  execComposition = testEditor.engine->execComposition();
  EvalTreeBuilder::buildRootContainerInstance(rootInstance,
                                              execComposition->root(),
                                              rootEvalLayer,
                                              &rootRunLoop,
                                              compositionStaticValues.get(),
                                              execComposition.get(),
                                              nullptr,
                                              currentFrame);

  // Confirm the subpatch instances exist as expected, after update.
  XCTAssertTrue(constRootContainer->patchContainerInstanceWithID(aPatchContainerID) != nullptr);
  XCTAssertTrue(constRootContainer->patchContainerInstanceWithID(bPatchContainerID) == nullptr);
  XCTAssertTrue(constRootContainer->patchContainerInstanceWithID(cPatchContainerID) != nullptr);
}

- (void)test_containerPatchIndexPath
{
  const ID aMainComponentID = 12352;
  const ID bMainComponentID = 27853;
  const ID cMainComponentID = 35252;
  const ID aInstanceComponentID = 42358;
  const ID bInstanceComponentID = 51241;
  const ID cInstanceComponentID = 68324;
  FrameNumber currentFrame = 1;

  // Create a composition with nested components.
  DTComposition c = DTComposition()
                      .mainComponent(DTMainComponent("Component A", aMainComponentID)
                                       .child(DTPatchComponentInstance("Component B", bInstanceComponentID)))
                      .mainComponent(DTMainComponent("Component B", bMainComponentID)
                                       .child(DTPatchComponentInstance("Component C", cInstanceComponentID)))
                      .mainComponent(DTMainComponent("Component C", cMainComponentID))
                      .child(DTPatchComponentInstance("Component A", aInstanceComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.rendererTimeout = 10}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto compositionStaticValues = std::make_shared<EvalCompositionStaticValueManager>(testEditor.engine->composition());

  // Build the eval tree
  auto execComposition = testEditor.engine->execComposition();
  std::unique_ptr<EvalContainerInstance> rootContainerInstance = nullptr;
  std::unique_ptr<EvalLayerRootInstance> rootEvalLayer = nullptr;
  auto rootRunLoop = EvalContainerRunLoop(nullptr);
  EvalTreeBuilder::buildRootContainerInstance(rootContainerInstance,
                                              execComposition->root(),
                                              rootEvalLayer,
                                              &rootRunLoop,
                                              compositionStaticValues.get(),
                                              execComposition.get(),
                                              nullptr,
                                              currentFrame);

  // Check root container
  const auto *rootContainer = rootContainerInstance->evalContainer(0);
  const auto rootPatchIndexPath = rootContainer->patchIndexPath();
  XCTAssertEqual(0, rootPatchIndexPath.legacyPatchID(), @"Root PatchIndexPath should have no legacyPatchID.");
  XCTAssertEqual(0, rootPatchIndexPath.legacyLoopIndex(), @"Root PatchIndexPath should have loopIndex of 0.");
  auto *child = rootContainer->patchContainerInstanceWithID(aInstanceComponentID);

  // Check Component A
  auto aContainerInstance = dynamic_cast<EvalContainerInstance *>(child);
  if (!aContainerInstance) {
    XCTFail(@"First child of root should be a container instance.");
    return;
  }
  const auto *aContainer = aContainerInstance->evalContainer(0);
  const auto aContainerPatchIndexPath = aContainer->patchIndexPath();
  XCTAssertEqual(aContainer->loopIndex(),
                 aContainerPatchIndexPath.legacyLoopIndex(),
                 @"Component A PatchIndexPath should have same loopIndex.");
  XCTAssertEqual(rootPatchIndexPath,
                 aContainerPatchIndexPath.parent(),
                 @"Component A PatchIndexPath should have the root (empty) PatchIndexPath as their parent.");
  XCTAssertEqual(aInstanceComponentID,
                 aContainerPatchIndexPath.lastPatchID(),
                 @"Component A PatchIndexPath should have instance in main for last path item patchID.");
  XCTAssertEqual(0,
                 aContainerPatchIndexPath.lastLoopIndex(),
                 @"Component A PatchIndexPath should have 0 for last path item loopIndex.");
  child = aContainer->patchContainerInstanceWithID(bInstanceComponentID);

  // Check Component B
  auto bContainerInstance = dynamic_cast<EvalContainerInstance *>(child);
  if (!bContainerInstance) {
    XCTFail(@"Child of Component A should be a container instance for Component B.");
    return;
  }
  const auto *bContainer = bContainerInstance->evalContainer(0);
  const auto bContainerPatchIndexPath = bContainer->patchIndexPath();

  XCTAssertEqual(bContainer->loopIndex(),
                 bContainerPatchIndexPath.legacyLoopIndex(),
                 @"Component B PatchIndexPath should have same loopIndex.");
  XCTAssertEqual(aContainerPatchIndexPath,
                 bContainerPatchIndexPath.parent(),
                 @"Component B PatchIndexPath should have Component A PatchIndexPath as parent.");
  XCTAssertEqual(bInstanceComponentID,
                 bContainerPatchIndexPath.lastPatchID(),
                 @"Component B PatchIndexPath should have instance in main for last path item patchID.");
  XCTAssertEqual(0,
                 bContainerPatchIndexPath.lastLoopIndex(),
                 @"Component B PatchIndexPath should have 0 for last path item loopIndex.");
  child = bContainer->patchContainerInstanceWithID(cInstanceComponentID);

  // Check Component C
  auto cContainerInstance = dynamic_cast<EvalContainerInstance *>(child);
  if (!cContainerInstance) {
    XCTFail(@"Child of Component B should be a container instance for Component C.");
    return;
  }
  const auto *cContainer = cContainerInstance->evalContainer(0);
  const auto cContainerPatchIndexPath = cContainer->patchIndexPath();
  XCTAssertEqual(cContainer->loopIndex(),
                 cContainerPatchIndexPath.legacyLoopIndex(),
                 @"Component C PatchIndexPath should have same loopIndex.");
  XCTAssertEqual(bContainerPatchIndexPath,
                 cContainerPatchIndexPath.parent(),
                 @"Component C PatchIndexPath should have Component B PatchIndexPath as parent.");
  XCTAssertEqual(cInstanceComponentID,
                 cContainerPatchIndexPath.lastPatchID(),
                 @"Component C PatchIndexPath should have instance in main for last path item patchID.");
  XCTAssertEqual(0,
                 cContainerPatchIndexPath.lastLoopIndex(),
                 @"Component C PatchIndexPath should have 0 for last path item loopIndex.");
}

@end
