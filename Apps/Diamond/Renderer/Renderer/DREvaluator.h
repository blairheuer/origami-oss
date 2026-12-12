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

#import <deque>

#import <QuartzCore/QuartzCore.h>

#import <Renderer/DRAbstractTouch.h>
#import <RendererBase/DRMediaManager.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <DeviceClient/DeviceClient.h>
#import <DeviceClient/motion/IMotionManager.h>
#import <DeviceClient/worldtracking/IWorldTrackingManager.h>
#import <EngineAPI/renderer_bridge.h>
#import <diamond/foundation/Bluetooth_generated.h>
#import <diamond/foundation/DataChannelMap.h>
#import <diamond/foundation/DataChannel_generated.h>
#import <diamond/foundation/device_info_generated.h>
#import <diamond/foundation/device_orientation.h>
#import <diamond/foundation/game_controller.h>
#import <diamond/foundation/location_info.h>
#import <diamond/foundation/map_view_output.h>
#import <diamond/foundation/media_capture.h>
#import <diamond/foundation/open_url_response.h>
#import <diamond/foundation/photo_library_generated.h>
#import <diamond/foundation/renderer_text_input.h>
#import <diamond/foundation/speech_synthesis_info_generated.h>
#import <diamond/foundation/timed_asset_info.h>
#import <diamond/foundation/world_tracking_info_generated.h>
#import <folly/container/F14Map.h>

#pragma clang diagnostic pop

@class DREvaluator;
@class DRRenderStateInspector;
@class DRRendererEngineBridge;
@protocol DRRendererUserInput;
@protocol DREvaluatorObserver;
@protocol DREvaluatorRenderer;

NS_ASSUME_NONNULL_BEGIN

struct DRDebugFrameSample {
  CGFloat frameTime;
  NSTimeInterval frameTimestamp;
};

/*
 All renderers need a DEvaluator. That means they can all share the result from a frame, even if they are each
 rendering a different part of the hierarchy (such as a different artboard).
*/
@interface DREvaluator : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/*
 Most cases you'll want to get the DREvaluator using DRGlobalEvaluator. This is for special cases where the engine bridge is set up in a non-standard way.
 */
- (instancetype)initWithRendererBridge:(DRRendererEngineBridge *)rendererBridge
                          deviceClient:(std::shared_ptr<diamond::client::DeviceClient>)deviceClient
  NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly) DRRendererEngineBridge *rendererEngineBridge;
@property (nonatomic, readonly) id<DRMediaManager> mediaManager;
@property (nullable, nonatomic, readonly) DRRenderStateInspector *renderStateInspector;
/// Returns the current render state.
- (const diamond::engine::RenderState &)renderState;

@property (atomic, assign) BOOL hasRemoteViewerDrivingFrames;
@property (atomic, assign) BOOL isForPreview;
@property (atomic, assign) BOOL isRemote;

/*
 If this is true, then the Evaluator will be given more resources on the engine to try and keep up with 60fps. The main optimization is that
 if a frame takes 17ms to render (just missing the 60fps cutoff), then the next frame will be started immediately instead of waiting for the
 next tick at 32ms. If all evaluators try to do this then it has no effect because the engine is fully utilized anyway.
 */
@property (atomic, assign) BOOL selfishlyUtilizeEngineForFPS;

/*
 All Renderers in the same group share the same input. It must be accessed in a thread-safe way. This
 executes a block with access to read or modify the userInput in a thread-safe way.
 Don't retain a reference to the id<DRRendererUserInput> outside of the block or you are in crashtown.
*/
- (void)threadSafeAccessUserInput:(__attribute__((noescape)) void (^)(id<DRRendererUserInput> input))accessBlock;

- (void)tearDown;

- (const std::shared_ptr<diamond::client::worldtracking::IWorldTrackingManager>)worldTrackingManager;

/*
 This is safe to call on any thread.

 This will make a frame request, which steps the engine and updates the Renderers. This will step a frame on
 all renderers, ignoring the "paused" property. It is the job of the caller to filter out any paused renderers.

 If a frame request is already being processed in the engine, then a new frame can't start. In this
 case, the completion block is called immediately with NO. An effort is made to call frameWasDroppedButCanStepNow
 later when the engine is free for another frame, so that the caller can start the late frame asap.

 Even if this is called several times while still blocked by one very slow frame, only one block of
 frameWasDroppedButCanStepNow will be called. It will be the last frameWasDroppedButCanStepNow passed in.

 If a frame request is already in-flight this method doesn't do anything.

 */
- (void)stepFrameForRenderers:(NSArray<id<DREvaluatorRenderer>> *)renderers
                    completion:(void (^_Nullable)(BOOL completed))completion
  frameWasDroppedButCanStepNow:(void (^_Nullable)())frameWasDroppedButCanStepNow;

/**
 Usually we won't request another frame from the engine until the current frame has been displayed. However, sometimes in the editor
 there is an interactive edit which should be displayed ASAP, even if that means the previous frame that is already in flight isn't
 seen by the user.

 @return Returns NO if there is already more than one pending frame. In that case, don't force step the frame because the engine
 can get a back queue of several unrendered frames.
 */
- (BOOL)forceAllowOneExtraUpdateRequest;

- (void)addObserver:(id<DREvaluatorObserver>)observer;

- (void)removeObserver:(id<DREvaluatorObserver>)observer;

/**
 If a non-zero number is passed in this evaluator will keep track of the timestamp for the
 last X frames.
 For example, setDebugSampleLastXFrames:60, will keep the timestamps for the last
 60 frames.
 */
- (void)setDebugSampleLastXFrames:(NSUInteger)numberOfFramesToSample;

/**
 If setDebugSampleLastXFrames was called with a non-zero count then this will
 return the times for the last X frames it tracked.

 This will be empty if all renderers for the evaluator are paused.
 */
- (std::deque<DRDebugFrameSample>)debugFrameSamples;

- (void)setEnableMediaPlaybackAndCapture:(BOOL)enable;

/// Sets the FB Graph access token so that it can be passed to DeviceClient.
- (void)setFBGraphAccessToken:(NSString *)fbGraphAccessToken;

@end

@protocol DREvaluatorObserver <NSObject>

// Called on the renderer queue (which is often the main queue), according to -[DRRendererEngineBridge performOnRenderThread:]
- (void)evaluator:(DREvaluator *)evaluator finishedFrameNumber:(int64_t)frameNumber;

@end

@protocol DRRendererUserInput <NSObject>

@property (nonatomic, assign) std::weak_ptr<diamond::client::motion::IMotionManager> motionManager;
@property (nonatomic, assign) std::weak_ptr<diamond::client::motion::IHeadphoneMotionManager> headphoneMotionManager;

@property (nonatomic, assign) diamond::engine::CameraType camera;
@property (nonatomic, assign) diamond::engine::GameController gameController;
@property (nonatomic, copy) NSArray<DRAbstractTouch *> *touches;
@property (nonatomic, copy) NSArray<DRAbstractTouch *> *nativeViewTouches;
@property (nonatomic, copy) NSArray<DRAbstractTouch *> *trackpadTouches;
@property (nonatomic, copy) NSArray<NSString *> *keysDown;
@property (nonatomic, copy) DRAbstractTouch *mousePosition;
@property (nonatomic, copy) NSArray<DRAbstractTouch *> *mouseHovers;
@property (nonatomic, assign) CGVector mouseScrollingDelta;
@property (nonatomic, assign) diamond::engine::DeviceOrientation deviceOrientation;
@property (nonatomic, assign) diamond::engine::InterfaceOrientation interfaceOrientation;
@property (nonatomic, readonly) bool browserBackButtonClicked;
@property (nonatomic, readonly) bool browserForwardButtonClicked;
@property (nonatomic, readonly) bool hardwareBackButtonTapped;
@property (nonatomic, assign) diamond::engine::AudioMeteringInfoMap audioMeteringInfos;
@property (nonatomic, assign) diamond::engine::AudioStreamingInfoMap audioStreamingInfos;
@property (nonatomic, assign) diamond::engine::TimedAssetInfoMap timedAssetInfos;
@property (nonatomic, assign) diamond::engine::MapViewOutputMap mapViewOutputs;
@property (nonatomic, assign) diamond::engine::DetectedFeatureMap detectedFeatures;
@property (nonatomic, assign) diamond::engine::PhotoLibrary photoLibrary;
@property (nonatomic, assign) diamond::engine::LocationInfo locationInfo;
@property (nonatomic, assign) diamond::engine::DeviceAppearance appearance;
@property (nonatomic, assign) diamond::engine::OpenURLResponse openURLResponse;
@property (nonatomic, assign) diamond::engine::DataChannelResponseMap dataChannelResponses;
@property (nonatomic, assign) diamond::engine::BluetoothInfo bluetoothInfo;
@property (nonatomic, assign) std::vector<diamond::engine::SpeechSynthesisResponse> speechSynthesisResponses;
@property (nonatomic, assign) std::vector<diamond::engine::WorldTrackingResponse> worldTrackingResponses;

- (void)setBrowserBackButtonClicked;
- (void)setBrowserForwardButtonClicked;
- (void)setHardwareBackButtonTapped;

- (void)setInitialText:(NSString *)text forTextField:(const diamond::engine::PatchIndexPath &)layerPath;
- (void)sendUpdateText:(NSString *)text
          forTextField:(const diamond::engine::PatchIndexPath &)layerPath
       nextFrameNumber:(int64_t)nextFrameNumber;
@property (nonatomic, readonly, assign) int64_t textFieldLastChanged;
- (void)setTextFieldEnterPressed:(const diamond::engine::PatchIndexPath &)layerPath
                 nextFrameNumber:(int64_t)nextFrameNumber;

- (void)setKeyboardHeight:(const CGFloat)height
                 progress:(const CGFloat)progress
      forFocusedTextField:(const diamond::engine::PatchIndexPath &)layerPath
       fakeKeyboardTapped:(const BOOL)tapped
          nextFrameNumber:(int64_t)nextFrameNumber;

- (std::optional<diamond::engine::RendererTextInput>)textInput;

- (NSArray<DRAbstractTouch *> *)getAndMarkTouchesAsSent;
- (void)inputWasSent; // Clears state which is only sent for one frame

@end

NS_ASSUME_NONNULL_END
