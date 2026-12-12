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

#import <Foundation/Foundation.h>

#import <RendererBase/DRDefines.h>
#import <Utils/DDefines.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <EngineAPI/basic_message_channel.h>
#import <diamond/dispatch/IQueue.h>
#import <diamond/foundation/DataChannelMap.h>
#import <diamond/foundation/resource_file.h>
#import <diamond/foundation/timed_asset_info.h>

#pragma clang diagnostic pop

namespace diamond::engine {
struct SpeechSynthesisRequest;
struct WorldTrackingRequest;
}

@class DEPatchIndexPathModel;
@protocol DRMediaManager;
@protocol DRRendererUserInput;
@protocol DREvaluatorRenderer;

using RendererClientChannelPtr =
  std::shared_ptr<diamond::IChannel<diamond::WireRendererRequest, diamond::WireRendererResponse>>;

NS_ASSUME_NONNULL_BEGIN

@interface DRRendererEngineBridge : NSObject

D_INIT_AND_NEW_UNAVAILABLE

// This will default to calling the response blocks on the main thread using CFRunloop, which has a higher
// priority than using the dispatch_get_main_queue
- (instancetype)initWithChannel:(const RendererClientChannelPtr &)channel
                    engineQueue:(std::shared_ptr<diamond::dispatch::IQueue>)requestQueue
            engineCallbackQueue:(std::shared_ptr<diamond::dispatch::IQueue>)engineCallbackQueue;
- (instancetype)initWithChannel:(const RendererClientChannelPtr &)channel
                    engineQueue:(std::shared_ptr<diamond::dispatch::IQueue>)requestQueue
            engineCallbackQueue:(std::shared_ptr<diamond::dispatch::IQueue>)engineCallbackQueue
                    renderQueue:(dispatch_queue_t _Nullable)renderQueue NS_DESIGNATED_INITIALIZER;

/// Called by the renderer when it will start running.
- (void)rendererWillStartRunning;

/// Called by the renderer when it will stop running.
- (void)rendererWillStopRunning;

@property (nonatomic, assign) BOOL renderDisabledArtboards;

- (void)performOnRenderThread:(void (^)(void))block;

- (void)requestSoundsWithRenderer:(nullable id<DREvaluatorRenderer>)renderer
                       completion:(void (^_Nullable)(diamond::engine::WireGetSoundsResponse response))completion;
- (void)requestMediaCapturesWithRenderer:(id<DREvaluatorRenderer>)renderer
                              completion:(void (^_Nullable)(
                                           const diamond::engine::WireGetMediaCapturesResponse &response))completion;
- (void)requestGPSSettingsWithRenderer:(nullable id<DREvaluatorRenderer>)renderer
                            completion:(void (^_Nullable)(BOOL needsGPS))completion;
- (void)requestMotionDataInfoWithRenderer:(nullable id<DREvaluatorRenderer>)renderer
                               completion:(void (^_Nullable)(BOOL needsDeviceMotionData,
                                                             BOOL needsHeadphoneMotionData))completion;
- (void)requestMouseCursorWithRenderer:(id<DREvaluatorRenderer>)renderer completion:(void (^_Nullable)())completion;
- (void)requestOpenURLWithRenderer:(id<DREvaluatorRenderer>)renderer completion:(void (^_Nullable)())completion;
- (void)getSpeechSynthesisRequests:(void (^_Nullable)(std::vector<diamond::engine::SpeechSynthesisRequest>))completion;
- (void)getWorldTrackingRequests:(void (^_Nullable)(std::vector<diamond::engine::WorldTrackingRequest>))completion;
- (void)getDataChannelRequests:(void (^_Nullable)(diamond::engine::DataChannelRequestMap))completion;
- (void)getBluetoothScanPeripheralRequest:(void (^_Nullable)(BOOL scanPeripherals))completion;
// All other completion blocks are called on the Renderer queue (usually main thread), but for optimizing the Renderer pipeline this has the
// option of being called on the engine callback queue instead (which is earlier)
/// Request layers from engine. Pass in the last rendered frame, so the engine can pass back a "partial" response with only the changes since that frame.
- (void)requestFromFrame:(diamond::engine::FrameNumber)lastRenderedFrame
             layersResponseFromEngine:
               (void (^_Nullable)(std::shared_ptr<const diamond::WireRendererResponse> getLayersResponse))completion
  callCompletionOnEngineCallbackQueue:(BOOL)callCompletionOnEngineCallbackQueue;

- (void)requestDesiredResourceForMediaManager:(id<DRMediaManager>)mediaManager;

- (void)requestConfigWithCompletion:(void (^)(NSURL *_Nullable cacheDirectoryURL))completion;

- (void)stepFrameWithEngineQueueCompletion:
  (void (^_Nullable)(const std::shared_ptr<const diamond::WireRendererResponse> &stepResponse))completion;
- (void)sendInput:(id<DRRendererUserInput>)input
        asPrimary:(BOOL)asPrimary
      frameNumber:(diamond::engine::FrameNumber)frameNumber;
- (void)disconnect;

- (void)uploadImage:(const diamond::engine::ImageResourceData &)image
         resourceID:(DRIdentifier)resourceID
       recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
  captureRequestNum:(uint16_t)captureRequestNum;

- (void)uploadVideo:(const diamond::engine::VideoResourceData &)video
       videoFileURL:(NSURL *)videoFileURL
         resourceID:(DRIdentifier)resourceID
       recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
  captureRequestNum:(uint16_t)captureRequestNum;

- (void)uploadSound:(const diamond::engine::SoundResourceData &)sound
       soundFileURL:(NSURL *)soundFileURL
         resourceID:(DRIdentifier)resourceID
       recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
  captureRequestNum:(uint16_t)captureRequestNum;

/*
 Usually this is sent at the end of every frame if we are showing a Renderer's values in the patch graph.
 The first observe request for a given container will send back all dynamic values. Subsequent requests
 should send back just the changed values. Sending only the changed values means we only support one
 client observing values - if there are two clients observing values then they will each only get a subset
 of the changed values.
 This implicitly adds an ongoing observer to the evaluator, so that it can efficiently track which ports
 have changed. This message should be sent every frame afterwards, until observing is finished and then
 you *MUST* call stopObservingExecution.
 */
- (void)observeExecutionWithEvaluatorID:(DRIdentifier)evaluatorID
                           instancePath:(DEPatchIndexPathModel *)instancePath
              portsToSendFullLoopValues:(NSSet<NSNumber *> *)fullLoopPorts
                              loopIndex:(NSUInteger)loopIndex
           completionForBackgroundQueue:
             (void (^)(const std::shared_ptr<const diamond::WireRendererResponse> &response))completion;

- (void)stopObservingExecution;

/**
 Asks once for the current values of the instance at `instancePath` in the evaluator, at `loopIndex`, with the full
 loops of `fullLoopPorts`. Unlike observing, this leaves the editor's value observer and the console messages alone.
 The response's `snapshotExecutionResponse.found` is NO when the instance is not running.
 */
- (void)snapshotExecutionWithEvaluatorID:(DRIdentifier)evaluatorID
                            instancePath:(nullable DEPatchIndexPathModel *)instancePath
                               loopIndex:(NSUInteger)loopIndex
               portsToSendFullLoopValues:(NSSet<NSNumber *> *)fullLoopPorts
            completionForBackgroundQueue:
              (void (^)(const std::shared_ptr<const diamond::WireRendererResponse> &response))completion;

@end

NS_ASSUME_NONNULL_END
