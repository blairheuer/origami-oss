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

#import <list>

#import <XCTest/XCTest.h>

#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Engine/core/engine.h>
#import <Engine/evaluation/EvalContainerInstance.h>
#import <Engine/evaluation/EvalLayerComponentInstance.h>
#import <Engine/evaluation/EvalLayerComponentSublayerPlaceholder.h>
#import <Engine/evaluation/EvalLayerComponentVirtualSublayer.h>
#import <Engine/evaluation/EvalLayerEnumerator.h>
#import <Engine/evaluation/EvalLayerRootInstance.h>
#import <Engine/evaluator/ITestEvaluator.h>
#import <Engine/renderer/ITestRenderStateBuilder.h>
#import <Engine/renderer/IntermediateLayer.h>
#import <Engine/renderer/ModelLayerEnumerator.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <PreferencesEngine/Preferences.h>

using namespace diamond::engine;

@interface EvalLayerTests : XCTestCase
@end

@implementation EvalLayerTests

- (void)test_createsRootEvalLayer
{
  const PatchID rootPatchID = 123456789;
  DTComposition c = DTComposition(rootPatchID);

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);

  // 1) Confirm that root eval layer starts as nil.
  auto *rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  XCTAssertTrue(rootEvalLayer == nullptr, @"Root EvalLayer should be nil before running EvalTreeBuilder.");

  // 1) Confirm that root eval layer is set after running.
  [testEditor evaluateAndWaitEditorUpdate:self];
  rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  XCTAssertTrue(rootEvalLayer->identifier() == rootPatchID, @"Root EvalLayer should have the root set.");
}

static renderer::IntermediateLayer _makeIntermediateLayer(const EvalContainer *const rootEvalContainer,
                                                          const FrameNumber currentFrame,
                                                          const PatchID patchID,
                                                          const LoopIndex loopIndex = 0,
                                                          std::list<renderer::IntermediateLayer> sublayers = {},
                                                          std::list<renderer::IntermediateLayer> maskedLayers = {})
{
  auto result = renderer::IntermediateLayer(
    rootEvalContainer->builtinInstanceWithID(patchID), PatchIndexPath(patchID, loopIndex), std::nullopt, currentFrame);
  result.sublayers = std::move(sublayers);
  result.maskedLayers = std::move(maskedLayers);
  return result;
}

- (void)test_basicSublayers
{
  std::vector<PatchID> rectIDs = {1000, 2000, 3000, 4000, 5000};

  // Add layers in reverse order as we expect them to come out in reverse,
  // so we can then compare in order.
  DTComposition c = DTComposition()
                      .child(DTRectangle(rectIDs.at(4)))
                      .child(DTRectangle(rectIDs.at(3)))
                      .child(DTRectangle(rectIDs.at(2)))
                      .child(DTRectangle(rectIDs.at(1)))
                      .child(DTRectangle(rectIDs.at(0)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // Bind a helper function to easily make layers.
  const auto makeIntermediateLayer =
    [evaluator](const PatchID patchID,
                const LoopIndex loopIndex = 0,
                std::list<renderer::IntermediateLayer> sublayers = {},
                std::list<renderer::IntermediateLayer> maskedLayers = {}) -> renderer::IntermediateLayer {
    return _makeIntermediateLayer(evaluator->test_getEvalRootInstance()->evalContainer(0),
                                  evaluator->frameNumber(),
                                  patchID,
                                  loopIndex,
                                  std::move(sublayers),
                                  std::move(maskedLayers));
  };

  // 1) Test the initial eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated correctly.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {makeIntermediateLayer(rectIDs.at(0)),
                                                                         makeIntermediateLayer(rectIDs.at(1)),
                                                                         makeIntermediateLayer(rectIDs.at(2)),
                                                                         makeIntermediateLayer(rectIDs.at(3)),
                                                                         makeIntermediateLayer(rectIDs.at(4))};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 2) Remove one of the rectangles and retest.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DERoot *root = im.patch;
    root = [root modelByDeletingPatchesWithIdentifiers:@[ @(4000) ]];
    im = [im insertionModelWithPatch:root];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  rectIDs = {1000, 2000, 3000, 5000};
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {makeIntermediateLayer(rectIDs.at(0)),
                                                                         makeIntermediateLayer(rectIDs.at(1)),
                                                                         makeIntermediateLayer(rectIDs.at(2)),
                                                                         makeIntermediateLayer(rectIDs.at(3))};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 3) Move a sublayer to another place.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DERoot *root = im.patch;
    root =
      [im.patch modelByUpdatingLayerHierarchyRoot:[root.layerHierarchy.root
                                                    modelByApplyingArrangeOperation:DELayerArrangeOperationSendToBack
                                                                         onLayerIDs:@[ @2000 ]]];
    im = [im insertionModelWithPatch:root];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  rectIDs = {
    2000,
    1000,
    3000,
    5000,
  };
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {makeIntermediateLayer(rectIDs.at(0)),
                                                                         makeIntermediateLayer(rectIDs.at(1)),
                                                                         makeIntermediateLayer(rectIDs.at(2)),
                                                                         makeIntermediateLayer(rectIDs.at(3))};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }
}

- (void)test_nestedSublayers
{
  DTComposition c = DTComposition().child(DTGroup(1000)
                                            .child(DTGroup(2000).child(DTRectangle(3000)).child(DTRectangle(3001)))
                                            .child(DTRectangle(2001))
                                            .child(DTGroup(2002).child(DTRectangle(3002))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // Bind a helper function to easily make layers.
  const auto makeIntermediateLayer =
    [evaluator](const PatchID patchID,
                std::list<renderer::IntermediateLayer> sublayers = {}) -> renderer::IntermediateLayer {
    return _makeIntermediateLayer(evaluator->test_getEvalRootInstance()->evalContainer(0),
                                  evaluator->frameNumber(),
                                  patchID,
                                  0,
                                  std::move(sublayers));
  };

  // 1) Test the initial eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // Group 1000
      const auto *const groupLayer1000 = rootSublayers.at(0);
      XCTAssertEqual(groupLayer1000->identifier(), 1000, @"Group EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(groupLayer1000->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
      const auto &groupLayer1000Sublayers = groupLayer1000->sublayers();
      XCTAssertEqual(groupLayer1000Sublayers.size(), 3, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
      {
        // Group 2002
        const auto *const groupLayer2002 = groupLayer1000Sublayers.at(0);
        XCTAssertEqual(
          groupLayer2002->identifier(), 2002, @"Group EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(groupLayer2002->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
        const auto &groupLayer2002Sublayers = groupLayer2002->sublayers();
        XCTAssertEqual(groupLayer2002Sublayers.size(), 1, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
        {
          // Rect 3002
          const auto *const rectLayer3002 = groupLayer2002Sublayers.at(0);
          XCTAssertEqual(
            rectLayer3002->identifier(), 3002, @"Rect EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(rectLayer3002->parent(), groupLayer2002, @"Sublayer has wrong parent set.");
        }

        // Rect 2001
        const auto *const rectLayer2001 = groupLayer1000Sublayers.at(1);
        XCTAssertEqual(rectLayer2001->identifier(), 2001, @"Rect EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(rectLayer2001->parent(), groupLayer1000, @"Sublayer has wrong parent set.");

        // Group 2000
        const auto *const groupLayer2000 = groupLayer1000Sublayers.at(2);
        XCTAssertEqual(
          groupLayer2000->identifier(), 2000, @"Group EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(groupLayer2000->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
        const auto &groupLayer2000Sublayers = groupLayer2000->sublayers();
        XCTAssertEqual(groupLayer2000Sublayers.size(), 2, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
        {
          // Rect 3001
          const auto *const rectLayer3001 = groupLayer2000Sublayers.at(0);
          XCTAssertEqual(
            rectLayer3001->identifier(), 3001, @"Rect EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(rectLayer3001->parent(), groupLayer2000, @"Sublayer has wrong parent set.");

          // Rect 3000
          const auto *const rectLayer3000 = groupLayer2000Sublayers.at(1);
          XCTAssertEqual(
            rectLayer3000->identifier(), 3000, @"Rect EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(rectLayer3000->parent(), groupLayer2000, @"Sublayer has wrong parent set.");
        }
      }
    }
  }
  // Confirm IntermediateLayers generated correctly.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1000,
                            {
                              makeIntermediateLayer(2002, {makeIntermediateLayer(3002)}),
                              makeIntermediateLayer(2001),
                              makeIntermediateLayer(2000, {makeIntermediateLayer(3001), makeIntermediateLayer(3000)}),
                            })};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 2) Remove one of the rectangles and retest.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DERoot *root = im.patch;
    root = [root modelByDeletingPatchesWithIdentifiers:@[ @(2001) ]];
    im = [im insertionModelWithPatch:root];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // Group 1000
      const auto *const groupLayer1000 = rootSublayers.at(0);
      XCTAssertEqual(groupLayer1000->identifier(), 1000, @"Group EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(groupLayer1000->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
      const auto &groupLayer1000Sublayers = groupLayer1000->sublayers();
      XCTAssertEqual(groupLayer1000Sublayers.size(), 2, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
      {
        // Group 2002
        const auto *const groupLayer2002 = groupLayer1000Sublayers.at(0);
        XCTAssertEqual(
          groupLayer2002->identifier(), 2002, @"Group EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(groupLayer2002->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
        const auto &groupLayer2002Sublayers = groupLayer2002->sublayers();
        XCTAssertEqual(groupLayer2002Sublayers.size(), 1, @"Group EvalLayer has wrong number of sublayer EvalLayers.");

        // Group 2000
        const auto *const groupLayer2000 = groupLayer1000Sublayers.at(1);
        XCTAssertEqual(
          groupLayer2000->identifier(), 2000, @"Group EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(groupLayer2000->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
        const auto &groupLayer2000Sublayers = groupLayer2000->sublayers();
        XCTAssertEqual(groupLayer2000Sublayers.size(), 2, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
      }
    }
  }
  // Confirm IntermediateLayers updated correctly.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1000,
                            {
                              makeIntermediateLayer(2002, {makeIntermediateLayer(3002)}),
                              makeIntermediateLayer(2000, {makeIntermediateLayer(3001), makeIntermediateLayer(3000)}),
                            })};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 3) Move a sublayer to another place.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DERoot *root = im.patch;
    root = [root modelByUpdatingLayerHierarchy:[root.layerHierarchy
                                                 layerHierarchyByTransferringSublayer:3001
                                                                                   to:2002
                                                                              atIndex:1]]; // Order is reverse in model
    im = [im insertionModelWithPatch:root];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // Group 1000
      const auto *const groupLayer1000 = rootSublayers.at(0);
      XCTAssertEqual(groupLayer1000->identifier(), 1000, @"Group EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(groupLayer1000->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
      const auto &groupLayer1000Sublayers = groupLayer1000->sublayers();
      XCTAssertEqual(groupLayer1000Sublayers.size(), 2, @"Group EvalLayer has wrong number of sublayer EvalLayers.");

      {
        // Group 2002
        const auto *const groupLayer2002 = groupLayer1000Sublayers.at(0);
        XCTAssertEqual(
          groupLayer2002->identifier(), 2002, @"Group EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(groupLayer2002->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
        const auto &groupLayer2002Sublayers = groupLayer2002->sublayers();
        XCTAssertEqual(groupLayer2002Sublayers.size(), 2, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
        {
          // Rect 3002
          const auto *const rectLayer3002 = groupLayer2002Sublayers.at(0);
          XCTAssertEqual(
            rectLayer3002->identifier(), 3002, @"Rect EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(rectLayer3002->parent(), groupLayer2002, @"Sublayer has wrong parent set.");

          // Rect 3001
          const auto *const rectLayer3001 = groupLayer2002Sublayers.at(1);
          XCTAssertEqual(
            rectLayer3001->identifier(), 3001, @"Rect EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(rectLayer3001->parent(), groupLayer2002, @"Sublayer has wrong parent set.");
        }
      }

      // Group 2000
      const auto *const groupLayer2000 = groupLayer1000Sublayers.at(1);
      XCTAssertEqual(groupLayer2000->identifier(), 2000, @"Group EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(groupLayer2000->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
      const auto &groupLayer2000Sublayers = groupLayer2000->sublayers();
      XCTAssertEqual(groupLayer2000Sublayers.size(), 1, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
      {
        // Rect 3000
        const auto *const rectLayer3000 = groupLayer2000Sublayers.at(0);
        XCTAssertEqual(rectLayer3000->identifier(), 3000, @"Rect EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(rectLayer3000->parent(), groupLayer2000, @"Sublayer has wrong parent set.");
      }
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1000,
                            {
                              makeIntermediateLayer(2002, {makeIntermediateLayer(3002), makeIntermediateLayer(3001)}),
                              makeIntermediateLayer(2000, {makeIntermediateLayer(3000)}),
                            })};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }
}

- (void)test_basicMaskedLayers
{
  std::vector<PatchID> rectIDs = {1000, 2000, 3000, 4000, 5000};

  // Add layers in reverse order as we expect them to come out in reverse,
  // so we can then compare in order.
  DTComposition c = DTComposition().child(DTGroup(1)
                                            .mask(DTRectangle(rectIDs.at(4)))
                                            .mask(DTRectangle(rectIDs.at(3)))
                                            .mask(DTRectangle(rectIDs.at(2)))
                                            .mask(DTRectangle(rectIDs.at(1)))
                                            .mask(DTRectangle(rectIDs.at(0))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // Bind a helper function to easily make layers.
  const auto makeIntermediateLayer =
    [evaluator](const PatchID patchID,
                std::list<renderer::IntermediateLayer> maskedLayers = {}) -> renderer::IntermediateLayer {
    return _makeIntermediateLayer(evaluator->test_getEvalRootInstance()->evalContainer(0),
                                  evaluator->frameNumber(),
                                  patchID,
                                  0,
                                  {},
                                  std::move(maskedLayers));
  };

  // 1) Test the initial eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    const auto *const groupLayer = rootSublayers.at(0);
    XCTAssertEqual(groupLayer->identifier(), 1, @"Group EvalLayer has the wrong identifier.");
    XCTAssertEqual(groupLayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    XCTAssertEqual(groupLayer->sublayers().size(), 0, @"Group EvalLayer should have no sublayers.");

    const auto &groupLayerMaskedLayers = groupLayer->maskedLayers();
    XCTAssertEqual(
      groupLayerMaskedLayers.size(), rectIDs.size(), @"Group EvalLayer has wrong number of masked layers.");

    for (size_t idx = 0; idx < groupLayerMaskedLayers.size(); ++idx) {
      const auto *const maskedLayer = groupLayerMaskedLayers.at(idx);
      XCTAssertEqual(maskedLayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer masked layer at index %zu has wrong identifier. Order of masked layers may be wrong.",
                     idx);
      XCTAssertEqual(maskedLayer->parent(), groupLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1,
                            {makeIntermediateLayer(rectIDs.at(0)),
                             makeIntermediateLayer(rectIDs.at(1)),
                             makeIntermediateLayer(rectIDs.at(2)),
                             makeIntermediateLayer(rectIDs.at(3)),
                             makeIntermediateLayer(rectIDs.at(4))})};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 2) Remove one of the rectangles and retest.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DERoot *root = im.patch;
    root = [root modelByDeletingPatchesWithIdentifiers:@[ @(4000) ]];
    im = [im insertionModelWithPatch:root];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  rectIDs = {1000, 2000, 3000, 5000};
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    const auto *const groupLayer = rootSublayers.at(0);
    XCTAssertEqual(groupLayer->identifier(), 1, @"Group EvalLayer has the wrong identifier.");
    XCTAssertEqual(groupLayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    XCTAssertEqual(groupLayer->sublayers().size(), 0, @"Group EvalLayer should have no sublayers.");

    const auto &groupLayerMaskedLayers = groupLayer->maskedLayers();
    XCTAssertEqual(
      groupLayerMaskedLayers.size(), rectIDs.size(), @"Group EvalLayer has wrong number of masked layers.");

    for (size_t idx = 0; idx < groupLayerMaskedLayers.size(); ++idx) {
      const auto *const maskedLayer = groupLayerMaskedLayers.at(idx);
      XCTAssertEqual(maskedLayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer masked layer at index %zu has wrong identifier. Order of masked layers may be wrong.",
                     idx);
      XCTAssertEqual(maskedLayer->parent(), groupLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1,
                            {makeIntermediateLayer(rectIDs.at(0)),
                             makeIntermediateLayer(rectIDs.at(1)),
                             makeIntermediateLayer(rectIDs.at(2)),
                             makeIntermediateLayer(rectIDs.at(3))})};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 3) Move a masked layer.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DERoot *root = im.patch;
    root = [root modelByUpdatingLayerHierarchyRoot:[root.layerHierarchy.root
                                                     modelByApplyingArrangeOperation:DELayerArrangeOperationSendToBack
                                                                          onLayerIDs:@[ @2000 ]]];
    im = [im insertionModelWithPatch:root];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  rectIDs = {
    2000,
    1000,
    3000,
    5000,
  };
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    const auto *const groupLayer = rootSublayers.at(0);
    XCTAssertEqual(groupLayer->identifier(), 1, @"Group EvalLayer has the wrong identifier.");
    XCTAssertEqual(groupLayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    XCTAssertEqual(groupLayer->sublayers().size(), 0, @"Group EvalLayer should have no sublayers.");

    const auto &groupLayerMaskedLayers = groupLayer->maskedLayers();
    XCTAssertEqual(
      groupLayerMaskedLayers.size(), rectIDs.size(), @"Group EvalLayer has wrong number of masked layers.");

    for (size_t idx = 0; idx < groupLayerMaskedLayers.size(); ++idx) {
      const auto *const maskedLayer = groupLayerMaskedLayers.at(idx);
      XCTAssertEqual(maskedLayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer masked layer at index %zu has wrong identifier. Order of masked layers may be wrong.",
                     idx);
      XCTAssertEqual(maskedLayer->parent(), groupLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1,
                            {makeIntermediateLayer(rectIDs.at(0)),
                             makeIntermediateLayer(rectIDs.at(1)),
                             makeIntermediateLayer(rectIDs.at(2)),
                             makeIntermediateLayer(rectIDs.at(3))})};

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }
}

- (void)test_loopedMaskLayer
{
  const PatchID maskRectangleID = 100;
  const PatchID maskedRectangleID = 101;

  const PatchID makeLoopID = 200;
  const PortID loopPortBindingID = 201;

  DTComposition c =
    DTComposition()
      .child(DTRectangle(maskRectangleID).mask(DTRectangle(maskedRectangleID)))
      .child(DTBuiltinPatch(Type::INTEGER, "Loop", "builtin.loop", makeLoopID).inputByIndex(0, Value(3)))
      .child(DTBinding({.patch = maskRectangleID, .tag = DELayerPortTag::Position}, loopPortBindingID).input(Value(1)))
      .connect({
        // connect loop patch to loop port
        .from = {.patch = makeLoopID, .index = 0},
        .to = {.patch = loopPortBindingID, .index = 0},
      });

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalInstance = evaluator->test_getEvalRootInstance();
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // Test that the masked layers are properly looped.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    const auto *const maskLayer = rootSublayers.at(0);
    XCTAssertEqual(maskLayer->identifier(), maskRectangleID, @"Mask Rect EvalLayer has the wrong identifier.");
    XCTAssertEqual(maskLayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    XCTAssertEqual(maskLayer->sublayers().size(), 0, @"Mask Rect EvalLayer should have no sublayers.");

    const auto &maskedLayers = maskLayer->maskedLayers();
    XCTAssertEqual(maskedLayers.size(), 1, @"Mask Rect EvalLayer has wrong number of masked layers.");

    const auto *const maskedLayer = maskedLayers.at(0);
    XCTAssertEqual(maskedLayer->identifier(),
                   maskedRectangleID,
                   @"Masked Rect EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(maskedLayer->parent(), maskLayer, @"Sublayer has wrong parent set.");
  }
  // Confirm IntermediateLayers updated the same as before.
  std::list<renderer::IntermediateLayer> modelLayerIntermediateLayers;
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
  }
}

- (void)test_componentLayers
{
  const PatchID componentID = 100;
  const PatchID componentGroupID = 101;
  const PatchID componentSublayerID = 102;
  const PatchID componentSublayerPlaceholderID = 103;

  const PatchID rectID1 = 1000;
  const PatchID componentInstanceID1 = 2000;
  const PatchID rectID2 = 3000;
  const PatchID componentInstanceID2 = 4000;
  const PatchID rectID3 = 5000;
  const PatchID rectID4 = 6000;
  const PatchID rectID5 = 7000;

  const PatchID makeLoopID = 200;
  const ID loopPortTag = 201;
  const PortID loopPortBindingID = 203;

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("Component A", componentID, componentGroupID)
                       .sublayerContainer(DTSublayerContainer(componentSublayerPlaceholderID))
                       .sublayer(DTRectangle(componentSublayerID))
                       .input(
                         {
                           .type = Type::INTEGER,
                           .behavior = PortLoopBehavior::InputLoop,
                           .tag = loopPortTag,
                         },
                         Value(1)))
      .child(DTRectangle(rectID1))
      .child(DTLayerComponentInstance("Component A", componentInstanceID1).mask(DTRectangle(rectID4)))
      .child(DTRectangle(rectID2))
      .child(DTLayerComponentInstance("Component A", componentInstanceID2).child(DTRectangle(rectID5)))
      .child(DTRectangle(rectID3))
      .child(DTBuiltinPatch(Type::INTEGER, "Loop", "builtin.loop", makeLoopID)
               .inputByIndex(0, [DEValue valueWithInteger:1].engineValue))
      .child(DTBinding({.patch = componentInstanceID2, .tag = loopPortTag}, loopPortBindingID).input(Value(1.0)))
      .connect({
        // connect loop patch to loop port
        .from = {.patch = makeLoopID, .index = 0},
        .to = {.patch = loopPortBindingID, .index = 0},
      });

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalInstance = evaluator->test_getEvalRootInstance();
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // 1) Test the initial eval layers.
  size_t expectedContainerLoopCount = 1;
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 5, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    // Rect 3
    const auto *const rectLayer3 = rootSublayers.at(0);
    XCTAssertEqual(rectLayer3->identifier(), rectID3, @"Rect EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(rectLayer3->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");

    // Component Instance 2
    auto *const componentInstance2 = rootSublayers.at(1);
    XCTAssertEqual(componentInstance2->identifier(),
                   componentInstanceID2,
                   @"Component EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(componentInstance2->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    if (auto *const componentLayer = dynamic_cast<EvalLayerComponentInstance *>(componentInstance2)) {
      XCTAssertEqual(
        componentLayer->containerLoopCount(), expectedContainerLoopCount, @"Component has wrong loop count.");
      for (size_t idx = 0; idx < expectedContainerLoopCount; ++idx) {
        if (const auto *const container = componentLayer->containerForLoopIndex(idx)) {
          XCTAssertEqual(container->componentInstance(), componentLayer, @"Container has wrong component instance.");
          const auto &containerSublayers = container->sublayers();
          XCTAssertEqual(containerSublayers.size(), 1, @"Container has wrong number of sublayer EvalLayers.");

          // Component Group
          const auto *const componentGroup = containerSublayers.at(0);
          XCTAssertEqual(componentGroup->identifier(),
                         componentGroupID,
                         @"Group EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(componentGroup->parent(), container, @"Sublayer has wrong parent set.");
          const auto &groupSublayers = componentGroup->sublayers();
          XCTAssertEqual(groupSublayers.size(), 2, @"Group has wrong number of sublayers.");

          {
            // Sublayer Placeholder
            const auto *const sublayerPlaceholderLayer = groupSublayers.at(1);
            XCTAssertEqual(sublayerPlaceholderLayer->identifier(),
                           componentSublayerPlaceholderID,
                           @"Sublayer placeholder EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerPlaceholderLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
            const auto &sublayerPlaceholderSublayers = sublayerPlaceholderLayer->sublayers();
            XCTAssertEqual(
              sublayerPlaceholderSublayers.size(), 1, @"Sublayer placeholder has wrong number of sublayers.");

            // Virtual Sublayer
            auto *const virtualSublayerLayer = sublayerPlaceholderSublayers.at(0);
            XCTAssertEqual(
              virtualSublayerLayer->identifier(), IDInvalid, @"Virtual sublayer should have no identifier specified.");
            XCTAssertEqual(virtualSublayerLayer->parent(), sublayerPlaceholderLayer, @"Sublayer has wrong parent set.");
            if (auto *const virtualSublayer = dynamic_cast<EvalLayerComponentVirtualSublayer *>(virtualSublayerLayer)) {
              if (auto *const placeholder = virtualSublayer->placeholder()) {
                XCTAssertEqual(placeholder->layerComponentInstance(),
                               componentLayer,
                               @"Sublayer placeholder does not map to the right component.");
                const auto &virtualSublayers = placeholder->sublayers();
                XCTAssertEqual(virtualSublayers.size(), 1, @"Incorrect number of virtual sublayers.");

                // Virtual Sublayer Rect
                const auto *const virtualRectLayer = virtualSublayers.at(0);
                XCTAssertEqual(virtualRectLayer->identifier(),
                               rectID5,
                               @"Rect EvalLayer has the wrong instance associated with it.");
                XCTAssertEqual(virtualRectLayer->parent(), placeholder, @"Sublayer has wrong parent set.");
              } else {
                XCTFail(@"Virtual sublayer should point to placeholder.");
              }
            } else {
              XCTFail(@"Sublayer placeholder sublayer was not the expected layer type.");
            }

            // Sublayer Rect
            const auto *const sublayerRectLayer = groupSublayers.at(0);
            XCTAssertEqual(sublayerRectLayer->identifier(),
                           componentSublayerID,
                           @"Rect EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerRectLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
          }
        } else {
          XCTFail(@"Component does not have container.");
        }
      }
    } else {
      XCTFail(@"Layer is not the expected type.");
    }

    // Rect 2
    const auto *const rectLayer2 = rootSublayers.at(2);
    XCTAssertEqual(rectLayer2->identifier(), rectID2, @"Rect EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(rectLayer2->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");

    // Component Instance 1
    {
      auto *const componentInstance1 = rootSublayers.at(3);
      XCTAssertEqual(componentInstance1->identifier(),
                     componentInstanceID1,
                     @"Component EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(componentInstance1->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
      if (auto *const componentLayer = dynamic_cast<EvalLayerComponentInstance *>(componentInstance1)) {
        XCTAssertEqual(componentLayer->containerLoopCount(), 1, @"Component has wrong loop count.");
        if (auto *const container = componentLayer->containerForLoopIndex(0)) {
          const auto &containerSublayers = container->sublayers();
          XCTAssertEqual(containerSublayers.size(), 1, @"Container has wrong number of sublayer EvalLayers.");
          XCTAssertEqual(
            container->componentInstance(), componentInstance1, @"Container has wrong container instance associated.");

          // Component Group
          const auto *const componentGroup = containerSublayers.at(0);
          XCTAssertEqual(componentGroup->identifier(),
                         componentGroupID,
                         @"Group EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(componentGroup->parent(), container, @"Sublayer has wrong parent set.");

          // Sublayer Rect
          const auto &groupSublayers = componentGroup->sublayers();
          const auto *const sublayerRectLayer = groupSublayers.at(0);
          XCTAssertEqual(sublayerRectLayer->identifier(),
                         componentSublayerID,
                         @"Rect EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(sublayerRectLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
        } else {
          XCTFail(@"Component does not have container.");
        }
      } else {
        XCTFail(@"Layer is not the expected type.");
      }

      // Masked layers
      const auto &maskedLayers = componentInstance1->maskedLayers();
      XCTAssertEqual(maskedLayers.size(), 1, @"Component has wrong number of masked EvalLayers.");
      const auto *const maskedRectLayer = maskedLayers.at(0);
      XCTAssertEqual(
        maskedRectLayer->identifier(), rectID4, @"Rect EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(maskedRectLayer->parent(), componentInstance1);
    }

    // Rect 1
    const auto *const rectLayer1 = rootSublayers.at(4);
    XCTAssertEqual(rectLayer1->identifier(), rectID1, @"Rect EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(rectLayer1->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
  }
  // Confirm IntermediateLayers generated the same as before.
  std::list<renderer::IntermediateLayer> modelLayerIntermediateLayers;
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
  }

  // 2) Increase the loop count of a component and see the containers update.
  expectedContainerLoopCount = 3;
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DEPatchInstance *loopPatch = [im.patch findPatchWithIdentifier:makeLoopID];
    im = [im insertionModelWithValues:@{
      @(loopPatch.inputs.firstObject.identifier) : [DEValue valueWithInteger:expectedContainerLoopCount],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 5, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    // Component Instance 2
    auto *const componentInstance2 = rootSublayers.at(1);
    XCTAssertEqual(componentInstance2->identifier(),
                   componentInstanceID2,
                   @"Component EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(componentInstance2->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    if (auto *const componentLayer = dynamic_cast<EvalLayerComponentInstance *>(componentInstance2)) {
      XCTAssertEqual(
        componentLayer->containerLoopCount(), expectedContainerLoopCount, @"Component has wrong loop count.");
      for (size_t idx = 0; idx < expectedContainerLoopCount; ++idx) {
        if (const auto *const container = componentLayer->containerForLoopIndex(idx)) {
          XCTAssertEqual(container->componentInstance(), componentLayer, @"Container has wrong component instance.");
          const auto &containerSublayers = container->sublayers();
          XCTAssertEqual(containerSublayers.size(), 1, @"Container has wrong number of sublayer EvalLayers.");

          // Component Group
          const auto *const componentGroup = containerSublayers.at(0);
          XCTAssertEqual(componentGroup->identifier(),
                         componentGroupID,
                         @"Group EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(componentGroup->parent(), container, @"Sublayer has wrong parent set.");
          const auto &groupSublayers = componentGroup->sublayers();
          XCTAssertEqual(groupSublayers.size(), 2, @"Group has wrong number of sublayers.");

          {
            // Sublayer Placeholder
            const auto *const sublayerPlaceholderLayer = groupSublayers.at(1);
            XCTAssertEqual(sublayerPlaceholderLayer->identifier(),
                           componentSublayerPlaceholderID,
                           @"Sublayer placeholder EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerPlaceholderLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
            const auto &sublayerPlaceholderSublayers = sublayerPlaceholderLayer->sublayers();
            XCTAssertEqual(
              sublayerPlaceholderSublayers.size(), 1, @"Sublayer placeholder has wrong number of sublayers.");

            // Virtual Sublayer
            auto *const virtualSublayerLayer = sublayerPlaceholderSublayers.at(0);
            XCTAssertEqual(
              virtualSublayerLayer->identifier(), IDInvalid, @"Virtual sublayer should have no identifier specified.");
            XCTAssertEqual(virtualSublayerLayer->parent(), sublayerPlaceholderLayer, @"Sublayer has wrong parent set.");
            if (auto *const virtualSublayer = dynamic_cast<EvalLayerComponentVirtualSublayer *>(virtualSublayerLayer)) {
              if (auto *const placeholder = virtualSublayer->placeholder()) {
                XCTAssertEqual(placeholder->layerComponentInstance(),
                               componentLayer,
                               @"Sublayer placeholder does not map to the right component.");
                const auto &virtualSublayers = placeholder->sublayers();
                XCTAssertEqual(virtualSublayers.size(), 1, @"Incorrect number of virtual sublayers.");

                // Virtual Sublayer Rect
                const auto *const virtualRectLayer = virtualSublayers.at(0);
                XCTAssertEqual(virtualRectLayer->identifier(),
                               rectID5,
                               @"Rect EvalLayer has the wrong instance associated with it.");
                XCTAssertEqual(virtualRectLayer->parent(), placeholder, @"Sublayer has wrong parent set.");
              } else {
                XCTFail(@"Virtual sublayer should point to placeholder.");
              }
            } else {
              XCTFail(@"Sublayer placeholder sublayer was not the expected layer type.");
            }

            // Sublayer Rect
            const auto *const sublayerRectLayer = groupSublayers.at(0);
            XCTAssertEqual(sublayerRectLayer->identifier(),
                           componentSublayerID,
                           @"Rect EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerRectLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
          }
        } else {
          XCTFail(@"Component does not have container.");
        }
      }
    } else {
      XCTFail(@"Layer is not the expected type.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
  }

  // 3) Decrease the loop count of a component and see the containers update.
  expectedContainerLoopCount = 2;
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DEPatchInstance *loopPatch = [im.patch findPatchWithIdentifier:makeLoopID];
    im = [im insertionModelWithValues:@{
      @(loopPatch.inputs.firstObject.identifier) : [DEValue valueWithInteger:2],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 5, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    // Component Instance 2
    auto *const componentInstance2 = rootSublayers.at(1);
    XCTAssertEqual(componentInstance2->identifier(),
                   componentInstanceID2,
                   @"Component EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(componentInstance2->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    if (auto *const componentLayer = dynamic_cast<EvalLayerComponentInstance *>(componentInstance2)) {
      XCTAssertEqual(
        componentLayer->containerLoopCount(), expectedContainerLoopCount, @"Component has wrong loop count.");
      for (size_t idx = 0; idx < expectedContainerLoopCount; ++idx) {
        if (const auto *const container = componentLayer->containerForLoopIndex(idx)) {
          XCTAssertEqual(container->componentInstance(), componentLayer, @"Container has wrong component instance.");
          const auto &containerSublayers = container->sublayers();
          XCTAssertEqual(containerSublayers.size(), 1, @"Container has wrong number of sublayer EvalLayers.");

          // Component Group
          const auto *const componentGroup = containerSublayers.at(0);
          XCTAssertEqual(componentGroup->identifier(),
                         componentGroupID,
                         @"Group EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(componentGroup->parent(), container, @"Sublayer has wrong parent set.");
          const auto &groupSublayers = componentGroup->sublayers();
          XCTAssertEqual(groupSublayers.size(), 2, @"Group has wrong number of sublayers.");

          {
            // Sublayer Placeholder
            const auto *const sublayerPlaceholderLayer = groupSublayers.at(1);
            XCTAssertEqual(sublayerPlaceholderLayer->identifier(),
                           componentSublayerPlaceholderID,
                           @"Sublayer placeholder EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerPlaceholderLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
            const auto &sublayerPlaceholderSublayers = sublayerPlaceholderLayer->sublayers();
            XCTAssertEqual(
              sublayerPlaceholderSublayers.size(), 1, @"Sublayer placeholder has wrong number of sublayers.");

            // Virtual Sublayer
            auto *const virtualSublayerLayer = sublayerPlaceholderSublayers.at(0);
            XCTAssertEqual(
              virtualSublayerLayer->identifier(), IDInvalid, @"Virtual sublayer should have no identifier specified.");
            XCTAssertEqual(virtualSublayerLayer->parent(), sublayerPlaceholderLayer, @"Sublayer has wrong parent set.");
            if (auto *const virtualSublayer = dynamic_cast<EvalLayerComponentVirtualSublayer *>(virtualSublayerLayer)) {
              if (auto *const placeholder = virtualSublayer->placeholder()) {
                XCTAssertEqual(placeholder->layerComponentInstance(),
                               componentLayer,
                               @"Sublayer placeholder does not map to the right component.");
                const auto &virtualSublayers = placeholder->sublayers();
                XCTAssertEqual(virtualSublayers.size(), 1, @"Incorrect number of virtual sublayers.");

                // Virtual Sublayer Rect
                const auto *const virtualRectLayer = virtualSublayers.at(0);
                XCTAssertEqual(virtualRectLayer->identifier(),
                               rectID5,
                               @"Rect EvalLayer has the wrong instance associated with it.");
                XCTAssertEqual(virtualRectLayer->parent(), placeholder, @"Sublayer has wrong parent set.");
              } else {
                XCTFail(@"Virtual sublayer should point to placeholder.");
              }
            } else {
              XCTFail(@"Sublayer placeholder sublayer was not the expected layer type.");
            }

            // Sublayer Rect
            const auto *const sublayerRectLayer = groupSublayers.at(0);
            XCTAssertEqual(sublayerRectLayer->identifier(),
                           componentSublayerID,
                           @"Rect EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerRectLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
          }
        } else {
          XCTFail(@"Component does not have container.");
        }
      }
    } else {
      XCTFail(@"Layer is not the expected type.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
  }
}

- (void)test_componentWithLoopedSublayerPlaceholder
{
  const PatchID componentID = 100;
  const PatchID componentGroupID = 101;
  const PatchID componentSublayerPlaceholderID = 102;

  const PatchID componentInstanceID = 1000;
  const PatchID rectID = 2000;

  const PatchID componentMakeLoopID = 200;
  const PortID componentLoopPortBindingID = 201;
  const PatchID makeLoopID = 203;
  const ID loopPortTag = 204;
  const PortID loopPortBindingID = 205;

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("Component A", componentID, componentGroupID)
                       .sublayerContainer(DTSublayerContainer(componentSublayerPlaceholderID))
                       .child(DTBuiltinPatch(Type::INTEGER, "Loop", "builtin.loop", componentMakeLoopID)
                                .inputByIndex(0, Value(2)) // Looped
                              )
                       .child(DTBinding({.patch = componentSublayerPlaceholderID, .tag = DELayerPortTag::Position},
                                        componentLoopPortBindingID))
                       .connect({
                         // connect loop patch to loop port
                         .from = {.patch = componentMakeLoopID, .index = 0},
                         .to = {.patch = componentLoopPortBindingID, .index = 0},
                       })
                       .input(
                         {
                           .type = Type::INTEGER,
                           .behavior = PortLoopBehavior::InputLoop,
                           .tag = loopPortTag,
                         },
                         Value(1)))
      .child(DTLayerComponentInstance("Component A", componentInstanceID).child(DTRectangle(rectID)))
      .child(DTBuiltinPatch(Type::INTEGER, "Loop", "builtin.loop", makeLoopID).inputByIndex(0, Value(1)) // Not looped
             )
      .child(DTBinding({.patch = componentInstanceID, .tag = loopPortTag}, loopPortBindingID).input(Value(1)))
      .connect({
        // connect loop patch to loop port
        .from = {.patch = makeLoopID, .index = 0},
        .to = {.patch = loopPortBindingID, .index = 0},
      });

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalInstance = evaluator->test_getEvalRootInstance();
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // 1) Test the initial eval layers. Component not looped, but sublayer placeholder looped.
  size_t expectedContainerLoopCount = 1;
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    // Component Instance
    auto *const componentInstance = rootSublayers.at(0);
    XCTAssertEqual(componentInstance->identifier(),
                   componentInstanceID,
                   @"Component EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(componentInstance->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    if (auto *const componentLayer = dynamic_cast<EvalLayerComponentInstance *>(componentInstance)) {
      XCTAssertEqual(
        componentLayer->containerLoopCount(), expectedContainerLoopCount, @"Component has wrong loop count.");
      for (size_t idx = 0; idx < expectedContainerLoopCount; ++idx) {
        if (const auto *const container = componentLayer->containerForLoopIndex(idx)) {
          XCTAssertEqual(container->componentInstance(), componentLayer, @"Container has wrong component instance.");
          const auto &containerSublayers = container->sublayers();
          XCTAssertEqual(containerSublayers.size(), 1, @"Container has wrong number of sublayer EvalLayers.");

          // Component Group
          const auto *const componentGroup = containerSublayers.at(0);
          XCTAssertEqual(componentGroup->identifier(),
                         componentGroupID,
                         @"Group EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(componentGroup->parent(), container, @"Sublayer has wrong parent set.");
          const auto &groupSublayers = componentGroup->sublayers();
          XCTAssertEqual(groupSublayers.size(), 1, @"Group has wrong number of sublayers.");

          {
            // Sublayer Placeholder
            const auto *const sublayerPlaceholderLayer = groupSublayers.at(0);
            XCTAssertEqual(sublayerPlaceholderLayer->identifier(),
                           componentSublayerPlaceholderID,
                           @"Sublayer placeholder EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerPlaceholderLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
            const auto &sublayerPlaceholderSublayers = sublayerPlaceholderLayer->sublayers();
            XCTAssertEqual(
              sublayerPlaceholderSublayers.size(), 1, @"Sublayer placeholder has wrong number of sublayers.");

            // Virtual Sublayer
            auto *const virtualSublayerLayer = sublayerPlaceholderSublayers.at(0);
            XCTAssertEqual(
              virtualSublayerLayer->identifier(), IDInvalid, @"Virtual sublayer should have no identifier specified.");
            XCTAssertEqual(virtualSublayerLayer->parent(), sublayerPlaceholderLayer, @"Sublayer has wrong parent set.");
            if (auto *const virtualSublayer = dynamic_cast<EvalLayerComponentVirtualSublayer *>(virtualSublayerLayer)) {
              if (auto *const placeholder = virtualSublayer->placeholder()) {
                XCTAssertEqual(placeholder->layerComponentInstance(),
                               componentLayer,
                               @"Sublayer placeholder does not map to the right component.");
                const auto &virtualSublayers = placeholder->sublayers();
                XCTAssertEqual(virtualSublayers.size(), 1, @"Incorrect number of virtual sublayers.");

                // Virtual Sublayer Rect
                const auto *const virtualRectLayer = virtualSublayers.at(0);
                XCTAssertEqual(
                  virtualRectLayer->identifier(), rectID, @"Rect EvalLayer has the wrong instance associated with it.");
                XCTAssertEqual(virtualRectLayer->parent(), placeholder, @"Sublayer has wrong parent set.");
              } else {
                XCTFail(@"Virtual sublayer should point to placeholder.");
              }
            } else {
              XCTFail(@"Sublayer placeholder sublayer was not the expected layer type.");
            }
          }
        } else {
          XCTFail(@"Component does not have container.");
        }
      }
    } else {
      XCTFail(@"Layer is not the expected type.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  std::list<renderer::IntermediateLayer> modelLayerIntermediateLayers;
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
  }

  // 2) Now loop the component.
  expectedContainerLoopCount = 2;
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DEPatchInstance *loopPatch = [im.patch findPatchWithIdentifier:makeLoopID];
    im = [im insertionModelWithValues:@{
      @(loopPatch.inputs.firstObject.identifier) : [DEValue valueWithInteger:expectedContainerLoopCount],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");

    // Component Instance
    auto *const componentInstance = rootSublayers.at(0);
    XCTAssertEqual(componentInstance->identifier(),
                   componentInstanceID,
                   @"Component EvalLayer has the wrong instance associated with it.");
    XCTAssertEqual(componentInstance->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    if (auto *const componentLayer = dynamic_cast<EvalLayerComponentInstance *>(componentInstance)) {
      XCTAssertEqual(
        componentLayer->containerLoopCount(), expectedContainerLoopCount, @"Component has wrong loop count.");
      for (size_t idx = 0; idx < expectedContainerLoopCount; ++idx) {
        if (const auto *const container = componentLayer->containerForLoopIndex(idx)) {
          XCTAssertEqual(container->componentInstance(), componentLayer, @"Container has wrong component instance.");
          const auto &containerSublayers = container->sublayers();
          XCTAssertEqual(containerSublayers.size(), 1, @"Container has wrong number of sublayer EvalLayers.");

          // Component Group
          const auto *const componentGroup = containerSublayers.at(0);
          XCTAssertEqual(componentGroup->identifier(),
                         componentGroupID,
                         @"Group EvalLayer has the wrong instance associated with it.");
          XCTAssertEqual(componentGroup->parent(), container, @"Sublayer has wrong parent set.");
          const auto &groupSublayers = componentGroup->sublayers();
          XCTAssertEqual(groupSublayers.size(), 1, @"Group has wrong number of sublayers.");

          {
            // Sublayer Placeholder
            const auto *const sublayerPlaceholderLayer = groupSublayers.at(0);
            XCTAssertEqual(sublayerPlaceholderLayer->identifier(),
                           componentSublayerPlaceholderID,
                           @"Sublayer placeholder EvalLayer has the wrong instance associated with it.");
            XCTAssertEqual(sublayerPlaceholderLayer->parent(), componentGroup, @"Sublayer has wrong parent set.");
            const auto &sublayerPlaceholderSublayers = sublayerPlaceholderLayer->sublayers();
            XCTAssertEqual(
              sublayerPlaceholderSublayers.size(), 1, @"Sublayer placeholder has wrong number of sublayers.");

            // Virtual Sublayer
            auto *const virtualSublayerLayer = sublayerPlaceholderSublayers.at(0);
            XCTAssertEqual(
              virtualSublayerLayer->identifier(), IDInvalid, @"Virtual sublayer should have no identifier specified.");
            XCTAssertEqual(virtualSublayerLayer->parent(), sublayerPlaceholderLayer, @"Sublayer has wrong parent set.");
            if (auto *const virtualSublayer = dynamic_cast<EvalLayerComponentVirtualSublayer *>(virtualSublayerLayer)) {
              if (auto *const placeholder = virtualSublayer->placeholder()) {
                XCTAssertEqual(placeholder->layerComponentInstance(),
                               componentLayer,
                               @"Sublayer placeholder does not map to the right component.");
                const auto &virtualSublayers = placeholder->sublayers();
                XCTAssertEqual(virtualSublayers.size(), 1, @"Incorrect number of virtual sublayers.");

                // Virtual Sublayer Rect
                const auto *const virtualRectLayer = virtualSublayers.at(0);
                XCTAssertEqual(
                  virtualRectLayer->identifier(), rectID, @"Rect EvalLayer has the wrong instance associated with it.");
                XCTAssertEqual(virtualRectLayer->parent(), placeholder, @"Sublayer has wrong parent set.");
              } else {
                XCTFail(@"Virtual sublayer should point to placeholder.");
              }
            } else {
              XCTFail(@"Sublayer placeholder sublayer was not the expected layer type.");
            }
          }
        } else {
          XCTFail(@"Component does not have container.");
        }
      }
    } else {
      XCTFail(@"Layer is not the expected type.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
  }
}

- (void)test_enablePortChanges
{
  std::vector<PatchID> rectIDs = {1000, 2000, 3000};

  // Add layers in reverse order as we expect them to come out in reverse,
  // so we can then compare in order.
  DTComposition c = DTComposition()
                      .child(DTRectangle(rectIDs.at(2)))
                      .child(DTRectangle(rectIDs.at(1)))
                      .child(DTRectangle(rectIDs.at(0)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalInstance = evaluator->test_getEvalRootInstance();
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // 1) Test the initial eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  std::list<renderer::IntermediateLayer> modelLayerIntermediateLayers;
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   3,
                   @"Should have three IntermediateLayers as all are enabled.");
  }

  // 2) Disable a layer and confirm IntermediateLayer goes away (EvalLayer still exists).
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    const DEIdentifier rect2000EnablePortID = [[im.patch findPatchWithIdentifier:2000] findEnabledPort].identifier;
    im = [im insertionModelWithValues:@{
      @(rect2000EnablePortID) : [DEValue valueWithBool:NO],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   2,
                   @"Should only be two IntermediateLayers as one is now disabled.");
  }

  // 5) Enable a layer and confirm IntermediateLayer exists again (EvalLayer still exists).
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    const DEIdentifier rect2000EnablePortID = [[im.patch findPatchWithIdentifier:2000] findEnabledPort].identifier;
    im = [im insertionModelWithValues:@{
      @(rect2000EnablePortID) : [DEValue valueWithBool:YES],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   3,
                   @"Should be three IntermediateLayers again as disabled one is now enabled.");
  }
}

- (void)test_loopCountChanges
{
  const PatchID loopRectID = 2000;
  std::vector<PatchID> rectIDs = {1000, loopRectID, 3000};

  const PatchID makeLoopID = 200;
  const PortID loopPortBindingID = 203;

  NSUInteger rectLoopCount = 1;

  // Add layers in reverse order as we expect them to come out in reverse,
  // so we can then compare in order.
  DTComposition c = DTComposition()
                      .child(DTRectangle(rectIDs.at(2)))
                      .child(DTRectangle(rectIDs.at(1)))
                      .child(DTRectangle(rectIDs.at(0)))
                      .child(DTBuiltinPatch(Type::INTEGER, "Loop", "builtin.loop", makeLoopID)
                               .inputByIndex(0, [DEValue valueWithInteger:rectLoopCount].engineValue))
                      .child(DTBinding({.patch = loopRectID, .tag = DELayerPortTag::Position}, loopPortBindingID))
                      .connect({
                        // connect loop patch to loop port
                        .from = {.patch = makeLoopID, .index = 0},
                        .to = {.patch = loopPortBindingID, .index = 0},
                      });

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalInstance = evaluator->test_getEvalRootInstance();
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // 1) Test the initial eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  std::list<renderer::IntermediateLayer> modelLayerIntermediateLayers;
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   3,
                   @"Should have three IntermediateLayers as layer is not yet looped.");
  }

  // 2) Increase loop count and confirm IntermediateLayers added (EvalLayers unchanged).
  rectLoopCount = 3;
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DEPatchInstance *loopPatch = [im.patch findPatchWithIdentifier:makeLoopID];
    im = [im insertionModelWithValues:@{
      @(loopPatch.inputs.firstObject.identifier) : [DEValue valueWithInteger:rectLoopCount],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   5,
                   @"Should only be five IntermediateLayers as one has three loops.");
  }

  // 2) Decrease loop count and confirm IntermediateLayers removed (EvalLayers unchanged).
  rectLoopCount = 2;
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DEPatchInstance *loopPatch = [im.patch findPatchWithIdentifier:makeLoopID];
    im = [im insertionModelWithValues:@{
      @(loopPatch.inputs.firstObject.identifier) : [DEValue valueWithInteger:rectLoopCount],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), rectIDs.size(), @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    for (size_t idx = 0; idx < rootSublayers.size(); ++idx) {
      const auto *const sublayer = rootSublayers.at(idx);
      XCTAssertEqual(sublayer->identifier(),
                     rectIDs.at(idx),
                     @"EvalLayer sublayer at index %zu has wrong identifier. Order of sublayers may be wrong.",
                     idx);
      XCTAssertEqual(sublayer->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers updated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator({});
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   4,
                   @"Should be four IntermediateLayers now as loop count of one decreased.");
  }
}

- (void)test_canvasArtboards
{
  // NOTE: We force enable artboards in canvas, so that they will render regardless of
  // whether they are enabled/presented. This tests that we correctly force enable these.

  const PatchID rootID = 1000;
  const PatchID screenAID = 2000;
  const PatchID screenBID = 3000;

  DTComposition c =
    DTComposition(rootID).child(DTScreen(screenAID).input("Enable", false) // Default to disabled to have to force on
    );

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);

  // Configure evaluator to run like canvas and inform it of the first artboard.
  evaluator->setShouldRenderDisabledArtboards(true);
  testEditor.engine->addArtboard(screenAID);
  folly::F14FastSet<PatchID> artboardIDs = {screenAID};

  [testEditor evaluateAndWaitEditorUpdate:self];
  auto *const rootEvalInstance = evaluator->test_getEvalRootInstance();
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // 1) Test the initial eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // ScreenA
      const auto *const screenA = rootSublayers.at(0);
      XCTAssertEqual(screenA->identifier(), screenAID, @"Screen EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(screenA->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  std::list<renderer::IntermediateLayer> modelLayerIntermediateLayers;
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator(artboardIDs);
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   1,
                   @"Should be one IntermediateLayer now for the force enabled artboard.");
  }

  // 2) Insert a second artboard, but do not register it yet.
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    // Grab updated model using DTComposition.
    DTComposition c2 = DTComposition(rootID).child(DTScreen(screenBID)).child(DTScreen(screenAID));
    DERoot *root = c2.buildCompositionAndValues([DEPatchLibrary readOnlyTestPatchLibrary]).composition.root;
    im = [im insertionModelWithPatch:root];
    // Have to also set the screenB enable port to off via setting values.
    DEPatchInstance *screenB = [im.patch findPatchWithIdentifier:screenBID];
    im = [im insertionModelWithValues:@{
      @([screenB findEnabledPort].identifier) : [DEValue valueWithBool:false],
    }];
    [testEditor.editor insertInsertionModel:im];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 2, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // ScreenA
      const auto *const screenA = rootSublayers.at(0);
      XCTAssertEqual(screenA->identifier(), screenAID, @"Screen EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(screenA->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");

      // ScreenB
      const auto *const screenB = rootSublayers.at(1);
      XCTAssertEqual(screenB->identifier(), screenBID, @"Screen EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(screenB->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator(artboardIDs);
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayers().size(),
      1,
      @"Should still be one IntermediateLayer now as we only know about one of the force enabled artboards.");
  }

  // 3) Register the added artboard.
  testEditor.engine->addArtboard(screenBID);
  artboardIDs.insert(screenBID);
  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 2, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // ScreenA
      const auto *const screenA = rootSublayers.at(0);
      XCTAssertEqual(screenA->identifier(), screenAID, @"Screen EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(screenA->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");

      // ScreenB
      const auto *const screenB = rootSublayers.at(1);
      XCTAssertEqual(screenB->identifier(), screenBID, @"Screen EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(screenB->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
    }
  }
  // Confirm IntermediateLayers generated the same as before.
  {
    auto modelEnumerator = renderer::ModelLayerEnumerator(artboardIDs);
    if (evaluator->test_forceUpdateRenderStateBuilder()) {
      modelLayerIntermediateLayers.clear();
    }
    const auto intermediateLayersChangedFromModelLayers =
      modelEnumerator.updateIntermediateLayers(*(rootEvalInstance->mainExecPatch()->layerHierarchy),
                                               rootEvalInstance,
                                               evaluator->frameNumber(),
                                               modelLayerIntermediateLayers);
    XCTAssertEqual(
      renderStateBuilder->test_intermediateLayersChanged(),
      intermediateLayersChangedFromModelLayers,
      @"EvalLayerEnumerator disagrees with ModelLayerEnumerator about whether IntermediateLayers changed.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   modelLayerIntermediateLayers,
                   @"EvalLayerEnumerator generated different IntermediateLayers than ModelLayerEnumerator.");
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers().size(),
                   2,
                   @"Should now be two IntermediateLayers now as we know about both of the force enabled artboards.");
  }
}

- (void)test_disabledThenEnabledGroupSublayers
{
  const PatchID groupID = 1000;
  const PatchID rectID = 2000;

  DTComposition c =
    DTComposition().child(DTGroup(groupID).child(DTRectangle(rectID)).input(DELayerPortTag::Enable, false));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:{} test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  auto *const evaluator = testEditor.engine->testEvaluator(DefaultEvaluatorID);
  auto *const rootEvalLayer = evaluator->test_getEvalLayerRootInstance();
  auto *const renderStateBuilder = evaluator->test_getRenderStateBuilder();

  // Bind a helper function to easily make layers.
  const auto makeIntermediateLayer =
    [evaluator](const PatchID patchID,
                std::list<renderer::IntermediateLayer> sublayers = {}) -> renderer::IntermediateLayer {
    return _makeIntermediateLayer(evaluator->test_getEvalRootInstance()->evalContainer(0),
                                  evaluator->frameNumber(),
                                  patchID,
                                  0,
                                  std::move(sublayers));
  };

  DEIdentifier groupEnablePortID = DEIdentifierInvalid;
  {
    DEComposition *const composition = testEditor.modelController.composition;
    DEPatchInstance *const groupPatch = [composition.root.patchGraph findPatchWithIdentifier:groupID];
    DEPortModel *const groupEnablePort = [groupPatch findInputPortWithTag:DELayerPortTag::Enable];
    groupEnablePortID = groupEnablePort.identifier;
  }
  XCTAssertNotEqual(groupEnablePortID, DEIdentifierInvalid, @"Unable to find group enable port.");

  // 1) Test the initial state with group disabled.

  // Group enable port should now be OFF.
  XCTAssertFalse(testEditor.modelController.portValues[@(groupEnablePortID)].boolValue,
                 @"Group enable port not false.");

  // Test the eval layers.
  XCTAssertTrue(rootEvalLayer != nullptr, @"Root EvalLayer should not be nil after running EvalTreeBuilder.");
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // Group 1000
      const auto *const groupLayer1000 = rootSublayers.at(0);
      XCTAssertEqual(groupLayer1000->identifier(), 1000, @"Group EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(groupLayer1000->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
      const auto &groupLayer1000Sublayers = groupLayer1000->sublayers();
      XCTAssertEqual(groupLayer1000Sublayers.size(), 1, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
      {
        // Rect 2000
        const auto *const rectLayer2000 = groupLayer1000Sublayers.at(0);
        XCTAssertEqual(
          rectLayer2000->identifier(), rectID, @"Rect EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(rectLayer2000->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
      }
    }
  }
  // Confirm IntermediateLayers generated correctly as empty.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {};

    // Empty is the default, so this is not seen as changed.
    XCTAssertFalse(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }

  // 2) Enable the group and retest.
  {
    [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true] forPort:groupEnablePortID];
  }
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Group enable port should now be ON.
  XCTAssertTrue(testEditor.modelController.portValues[@(groupEnablePortID)].boolValue, @"Group enable port not true.");

  // Eval layers should be unchanged
  {
    const auto &rootSublayers = rootEvalLayer->sublayers();
    XCTAssertEqual(rootSublayers.size(), 1, @"Root EvalLayer has wrong number of sublayer EvalLayers.");
    {
      // Group 1000
      const auto *const groupLayer1000 = rootSublayers.at(0);
      XCTAssertEqual(groupLayer1000->identifier(), 1000, @"Group EvalLayer has the wrong instance associated with it.");
      XCTAssertEqual(groupLayer1000->parent(), rootEvalLayer, @"Sublayer has wrong parent set.");
      const auto &groupLayer1000Sublayers = groupLayer1000->sublayers();
      XCTAssertEqual(groupLayer1000Sublayers.size(), 1, @"Group EvalLayer has wrong number of sublayer EvalLayers.");
      {
        // Rect 2000
        const auto *const rectLayer2000 = groupLayer1000Sublayers.at(0);
        XCTAssertEqual(
          rectLayer2000->identifier(), rectID, @"Rect EvalLayer has the wrong instance associated with it.");
        XCTAssertEqual(rectLayer2000->parent(), groupLayer1000, @"Sublayer has wrong parent set.");
      }
    }
  }
  // Confirm IntermediateLayers updated correctly to include Group AND Rectangle.
  {
    std::list<renderer::IntermediateLayer> expectedIntermediateLayers = {
      makeIntermediateLayer(1000,
                            {
                              makeIntermediateLayer(2000),
                            }),
    };

    XCTAssertTrue(renderStateBuilder->test_intermediateLayersChanged());
    XCTAssertEqual(renderStateBuilder->test_intermediateLayers(),
                   expectedIntermediateLayers,
                   @"EvalLayerEnumerator generated incorrect IntermediateLayers.");
  }
}

@end
