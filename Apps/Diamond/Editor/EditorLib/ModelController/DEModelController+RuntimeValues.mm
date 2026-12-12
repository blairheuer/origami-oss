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

#import "DEModelController+RuntimeValues.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DERenderStateSnapshot.h>
#import <EditorLib/DERuntimeValues.h>
#import <EngineBridge/DEEngineBridge.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEValue+WireDefs.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DRGlobalEvaluator.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <Utils/DESafeAccess.h>

using namespace diamond;

NS_ASSUME_NONNULL_BEGIN

static DERuntimeValues *_Nullable _runtimeValuesFromResponse(
  const engine::WireEvaluatorSnapshotExecutionResponse &response)
{
  if (!response.found) {
    return nil;
  }
  NSDictionary<NSNumber *, DEValue *> *const portValues =
    DIdentifierDictionaryWriter(response.portValues, [](const std::pair<engine::ID, engine::Value> &pair) {
      return std::pair<DEIdentifier, id>(pair.first, [DEValue valueWithWireValue:pair.second]);
    });
  NSDictionary<NSNumber *, NSArray<DEValue *> *> *const fullLoopValues = DIdentifierDictionaryWriter(
    response.fullLoopValues, [](const std::pair<engine::ID, engine::Loop> &pair) -> std::pair<DEIdentifier, id> {
      NSArray *const loopValues =
        NSArrayWriter(pair.second, [](const engine::Value &value) { return [DEValue valueWithWireValue:value]; });
      return {pair.first, loopValues};
    });
  const auto loopCountWriter =
    [](const std::pair<engine::ID, engine::LoopCount> &pair) -> std::pair<DEIdentifier, NSNumber *> {
    return
    {
      pair.first, @(pair.second)
    };
  };
  const auto identifierWriter = [](const DEIdentifier identifier) { return @(identifier); };
  return
    [[DERuntimeValues alloc] initWithFrameNumber:response.frameNumber
                                      portValues:portValues
                                  fullLoopValues:fullLoopValues
                                   loopedPortIDs:NSSetWriter(response.loopedPortIDs, identifierWriter)
                                 patchLoopCounts:DIdentifierDictionaryWriter(response.patchLoopCounts, loopCountWriter)
                                 layerLoopCounts:DIdentifierDictionaryWriter(response.layerLoopCounts, loopCountWriter)
                                    errorPatches:NSSetWriter(response.errorPatches, identifierWriter)];
}

static void _deliverOnMainQueue(DERuntimeValues *_Nullable runtimeValues,
                                void (^completion)(DERuntimeValues *_Nullable runtimeValues))
{
  dispatch_async(dispatch_get_main_queue(), ^{
    DESafeCallBlock(completion, runtimeValues);
  });
}

static void _deliverSnapshotOnMainQueue(DERenderStateSnapshot *snapshot,
                                        void (^completion)(DERenderStateSnapshot *_Nullable snapshot))
{
  dispatch_async(dispatch_get_main_queue(), ^{
    DESafeCallBlock(completion, snapshot);
  });
}

@implementation DEModelController (RuntimeValues)

- (void)requestRuntimeValuesForEvaluatorID:(DEIdentifier)evaluatorID
                              instancePath:(nullable DEPatchIndexPathModel *)instancePath
                                 loopIndex:(NSUInteger)loopIndex
                             fullLoopPorts:(NSSet<NSNumber *> *)fullLoopPorts
                                completion:(void (^)(DERuntimeValues *_Nullable runtimeValues))completion
{
  DEReportMustFixIfNotMainThread();
  // Only an evaluator something already runs: starting one just to read it would add work the user did not ask for.
  DRRendererEngineBridge *const bridge = [DRGlobalEvaluator existingGlobalEvaluatorForEngine:self.engineBridge
                                                                                 evaluatorID:evaluatorID]
                                           .evaluator.rendererEngineBridge;
  if (!bridge) {
    DESafeCallBlock(completion, nil);
    return;
  }
  [bridge snapshotExecutionWithEvaluatorID:evaluatorID
                              instancePath:instancePath
                                 loopIndex:loopIndex
                 portsToSendFullLoopValues:fullLoopPorts
              completionForBackgroundQueue:^(const std::shared_ptr<const WireRendererResponse> &response) {
                _deliverOnMainQueue(_runtimeValuesFromResponse(response->snapshotExecutionResponse), completion);
              }];
}

- (void)requestViewerRenderStateWithCompletion:(void (^)(DERenderStateSnapshot *_Nullable snapshot))completion
{
  DEReportMustFixIfNotMainThread();
  DRRendererEngineBridge *const bridge = [DRGlobalEvaluator existingGlobalEvaluatorForEngine:self.engineBridge
                                                                                 evaluatorID:DEViewerEvaluator]
                                           .evaluator.rendererEngineBridge;
  if (!bridge) {
    DESafeCallBlock(completion, nil);
    return;
  }
  // From frame 0 the engine answers with the whole tree, like the Viewer's first request.
  [bridge requestFromFrame:0
               layersResponseFromEngine:^(std::shared_ptr<const WireRendererResponse> response) {
                 const auto &layers = response->getLayersResponse;
                 _deliverSnapshotOnMainQueue(
                   [[DERenderStateSnapshot alloc]
                     initWithRenderState:std::make_shared<const engine::RenderState>(layers.getRenderState())
                             frameNumber:layers.engineFrameNumber],
                   completion);
               }
    callCompletionOnEngineCallbackQueue:YES];
}

- (void)restartPrototypeWithCompletion:(void (^)(void))completion
{
  DEReportMustFixIfNotMainThread();
  [self.engineBridge restartEngine:^(const engine::WireEditorResponse &response) {
    dispatch_async(dispatch_get_main_queue(), ^{
      DESafeCallBlock(completion);
    });
  }];
}

@end

NS_ASSUME_NONNULL_END
