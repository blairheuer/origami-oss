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

#import "DREvaluator.h"

#import <QuartzCore/QuartzCore.h>

#import <DEReportObjC/DEReportObjC.h>
#import <DeviceClient/tts/ITTSManager.h>
#import <DeviceClient/worldtracking/IWorldTrackingManager.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DRCTScan.h>
#import <Renderer/DREvaluatorRenderer.h>
#import <Renderer/DRMediaManagerImpl.h>
#import <Renderer/DRRenderStateInspector.h>
#import <Renderer/DRRenderer.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <Renderer/DRTouchInputMerger.h>
#import <Renderer/LocationObserverImpl.h>
#import <Renderer/MediaProviderImpl.h>
#import <Renderer/SoundManagerImpl.h>
#import <Renderer/WorldTrackingDelegateImpl.h>
#import <RendererBase/DRMediaManager.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/Bluetooth/IBTManager.h>
#import <diamond/DataChannelManager/DataChannelManager.h>

#import "DRFrameStatusTracker.h"
#import "DRRenderer+EngineBridge.h"

NS_ASSUME_NONNULL_BEGIN

using namespace diamond;

@interface DRUserInputPrivate : NSObject <DRRendererUserInput>
/// Creates a new instance keeping persistent data from previous instance.
+ (instancetype)newKeepingPersistentDataFromPrevious:(DRUserInputPrivate *)previous;
@end

@interface DREvaluator () <LocationObserverImplDelegate, WorldTrackingDelegateImplDelegate>
@end

@implementation DREvaluator {
  DRUserInputPrivate *_userInput;

  /*
   We are allowed to have one frame in the engine at a time, and one frame in the renderer (main thread, usually)
   at a time. They can be pipelined to be running simultaneously. Any time either of these StateTracker objects
   is updated you must hold the _frameStatusLock. The DRFrameStatusTracker object itself is not thread safe.
   */
  std::mutex _frameStatusLock;
  DRFrameStatusTracker *_Nullable _frameInEngine;
  DRFrameStatusTracker *_Nullable _frameInRenderer;
  NSHashTable<id<DREvaluatorObserver>> *_observers; // Also protected by _frameStatusLock

  // These are also protected by _frameStatusLock
  NSUInteger _debugNumberOfFramesToRecord;
  std::deque<DRDebugFrameSample> _debugFrameSamples;
  diamond::engine::FrameNumber _lastEvaluatedFrameNumber;
  BOOL _lastEvaluatedFrameNumberDidReset;

  std::shared_ptr<diamond::engine::RenderState> _renderState;
  std::shared_ptr<diamond::engine::RenderStateInspector> _engineRenderStateInspector;
  DRRenderStateInspector *_renderStateInspector;
  __weak id<DREvaluatorRenderer> _mainRenderer;

  std::shared_ptr<diamond::client::apple::LocationObserverImpl> _locationManagerObserver;
  std::shared_ptr<diamond::client::worldtracking::apple::WorldTrackingDelegateImpl> _worldTrackingDelegate;
  std::shared_ptr<diamond::client::DeviceClient> _deviceClient;
  BOOL _needsGPS;
  BOOL _needsDeviceMotionData;
  BOOL _needsHeadphoneMotionData;
}

- (instancetype)initWithRendererBridge:(DRRendererEngineBridge *)rendererBridge
                          deviceClient:(std::shared_ptr<diamond::client::DeviceClient>)deviceClient
{
  using namespace diamond::client;

  self = [super init];
  if (self) {
    _rendererEngineBridge = rendererBridge;
    _userInput = [DRUserInputPrivate new];
    _lastEvaluatedFrameNumber = 0; // Starts at zero as the first frame is 1
    _lastEvaluatedFrameNumberDidReset = NO; // First run is not considered a reset
    _locationManagerObserver = std::make_shared<diamond::client::apple::LocationObserverImpl>(self);
    _worldTrackingDelegate = std::make_shared<diamond::client::worldtracking::apple::WorldTrackingDelegateImpl>(self);
    _mediaManager = [DRMediaManagerImpl new];
    _deviceClient = std::move(deviceClient);
    _deviceClient->setup();
    _deviceClient->setMediaProvider(std::make_shared<diamond::client::apple::MediaProviderImpl>(_mediaManager));
  }
  return self;
}

- (void)setEnableMediaPlaybackAndCapture:(BOOL)enable
{
  if (_deviceClient) {
    _deviceClient->setEnableMediaPlaybackAndCapture(enable);
  }
}

- (void)setFBGraphAccessToken:(NSString *)fbGraphAccessToken
{
  if (_deviceClient) {
    _deviceClient->setFBGraphAccessToken(fromNSString(fbGraphAccessToken));
  }
}

- (void)tearDown
{
  if (_locationManagerObserver) {
    if (const auto locationManager = _deviceClient->locationManager()) {
      locationManager->removeObserver(_locationManagerObserver);
      locationManager->stopIfNoObservers();
    }

    _locationManagerObserver.reset();
    _locationManagerObserver = nullptr;
  }

  if (_worldTrackingDelegate) {
    _worldTrackingDelegate.reset();
    _worldTrackingDelegate = nullptr;
  }

  if (const auto motionManager = _deviceClient->motionManager()) {
    motionManager->setShouldCapture(false);
  }

  if (const auto btManager = _deviceClient->bluetoothManager()) {
    btManager->stopPeripheralsScan();
  }

  if (const auto headphoneMotionManager = _deviceClient->headphoneMotionManager()) {
    headphoneMotionManager->setShouldCapture(false);
  }

  _deviceClient.reset();
  _deviceClient = nullptr;
}

- (const std::shared_ptr<diamond::client::worldtracking::IWorldTrackingManager>)worldTrackingManager
{
  return _deviceClient ? _deviceClient->worldTrackingManager() : nullptr;
}

- (const diamond::engine::RenderState &)renderState
{
  using diamond::engine::RenderState;
  static RenderState emptyRenderState = RenderState(0);
  return _renderState ? *_renderState : emptyRenderState;
}

- (nullable DRRenderStateInspector *)renderStateInspector
{
  return _renderStateInspector;
}

- (void)threadSafeAccessUserInput:(__attribute__((noescape)) void (^)(id<DRRendererUserInput> input))accessBlock
{
  @synchronized(_userInput) {
    accessBlock(_userInput);
  }
}

- (BOOL)forceAllowOneExtraUpdateRequest
{
  std::lock_guard<std::mutex> l(_frameStatusLock);
  // Allow a new request by forgetting about any already in the engine. The frame we "forgot" will still be rendered, it just won't need to finish before the next one
  _frameInEngine = nil;
  return YES;
}

- (void)stepFrameForRenderers:(NSArray<id<DREvaluatorRenderer>> *)renderers
                    completion:(void (^_Nullable)(BOOL completed))completion
  frameWasDroppedButCanStepNow:(void (^_Nullable)())frameWasDroppedButCanStepNow
{
  // Note that this can be called on any thread! We use _updateRequestLock to protect the mutable variables.
  // Be very careful about accessing other properties on the renderers.
  std::lock_guard<std::mutex> statusLock(_frameStatusLock);

  if (renderers.count == 0) {
    // All Renderers must be paused. No need to step a frame.
    _debugFrameSamples.clear();
    if (completion) {
      completion(NO);
    }
    return;
  }

  /*
   One big idea in DREvaluator is that frames are pipelined to happen somewhat in parallel.

   Non-pipelined:
   Engine:     A---   B---   C---
   Renderers:      A--    B--    C--

   Pipelined, so that the engine starts the next frame while the Renderers work:
   Engine:     A---B---C---D...
   Renderers:      A-- B-- C--

   The trickiest case is if the Renderers take longer than the engine. We need to
   make sure there isn't a pileup in the Renderer queue.
   If the Renderers take longer and we didn't use _waitForFrameFinishedSignal:
   Engine:     A-B-C-D-E-...
   Renderers:    A---B---C---D---E---
   This would feel very janky because the touches would be several frames out of sync with the engine. Eventually, we'd have
   memory issues from all the frames in the Renderer queue.

   The _waitForFrameFinishedSignal makes sure the process pauses until the frames are finished
   in the Renderer. The frame can't leave _frameInEngine until _frameInRenderer has finished.
   Using _waitForFrameFinishedSignal:
   Engine:     A-B-  C-  D-  E-...
   Renderers:    A---B---C---D---E---
   */

  if (_frameInEngine != nil) {
    // This is a skipped/dropped frame. We can't start a new frame until the current one is finished
    // with the engine.
    if (completion) {
      completion(NO);
    }
    // The caller may want to try and start this frame as soon as the engine has capacity. This
    // callback allows them to do that.
    _frameInEngine.engineFinishedProcessingCompletion = frameWasDroppedButCanStepNow;
    return;
  }

  // Handle any changes that need to happen if the evaluator was reset, which is
  // determined by getting back a frame number that was lower than a previous one.
  if (_lastEvaluatedFrameNumberDidReset) {
    // Reset the user input to make sure that we do not transfer the last input from
    // before the reset to the first frame of the new evaluation, but allow it to persist
    // some data by passing the previous.
    @synchronized(_userInput) {
      _userInput = [DRUserInputPrivate newKeepingPersistentDataFromPrevious:_userInput];
    }
    _lastEvaluatedFrameNumberDidReset = NO;
  }

  NSArray<DRRenderer *> *drRenderers = [renderers map:^id _Nullable(id object) {
    return DESafeCastToClass(object, DRRenderer);
  }];

  // Get the main renderer, which should be the first one that handles media.
  id<DREvaluatorRenderer> mainRenderer =
    [renderers de_firstObjectPassingTest:^BOOL(id<DREvaluatorRenderer> _Nonnull object, NSUInteger idx, BOOL *stop) {
      return object.shouldHandleMediaPlaybackAndCapture;
    }];
  _mainRenderer = mainRenderer;

  NSMutableArray<DRTimedAction *> *timedActions = [NSMutableArray array];
  for (DRRenderer *renderer in drRenderers) {
    [renderer transferOwnershipOfTimedActionsAlreadySentToEngine:timedActions];
  }

  const BOOL collectFrameMetrics = DRCTScanEnabled() || (_debugNumberOfFramesToRecord > 0);
  DRFrameStatusTracker *frameStatus = [[DRFrameStatusTracker alloc] initWithTimedActions:timedActions
                                                                     collectFrameMetrics:collectFrameMetrics];
  _frameInEngine = frameStatus;

  if (self.hasRemoteViewerDrivingFrames) {
    // If there is a remote viewer connected then it is the remote viewer which
    // sends the stepFrame request. That means we might accidentally render two
    // frames for the same "step", but the remote viewer will definitely be running
    // at the ideal FPS.
    // The remote viewer also sends its input and will be the "primary" one. The
    // The evaluator takes all inputs and combines them. The primary input determines
    // things that can't be combined, such as device orientation.
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      [self->_rendererEngineBridge sendInput:input asPrimary:NO frameNumber:self->_lastEvaluatedFrameNumber];
    }];
    // We shouldn't track timed actions for viewers being driven by remote viewers
    // because it will really skew metrics
    [frameStatus cancelAllTimedActionsWithStatusLock:statusLock];
  } else {
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      [self->_rendererEngineBridge sendInput:input asPrimary:YES frameNumber:self->_lastEvaluatedFrameNumber];
    }];
    if (DRCTScanEnabled()) {
      // Step and use the completion to get the metrics collected by the engine
      auto __weak weakSelf = self;
      [_rendererEngineBridge
        stepFrameWithEngineQueueCompletion:^(const std::shared_ptr<const WireRendererResponse> &response) {
          auto strongSelf = weakSelf;
          if (!strongSelf) {
            return;
          }
          std::lock_guard<std::mutex> lock(strongSelf->_frameStatusLock);
          for (const auto &measurement : response->performanceMeasurements) {
            NSString *metricName = toNSString(measurement.first);
            [frameStatus addFrameMetric:@(measurement.second) name:metricName statusLock:lock];
          }
        }];
    } else {
      // Step, but not need for a completion block
      [_rendererEngineBridge stepFrameWithEngineQueueCompletion:nil];
    }
    [frameStatus transitionTimedActionsToStateIfAppropriate:DRTimedActionStateSentStepFrame statusLock:statusLock];
  }

  // Handle device client at start of frame.
  if (_deviceClient) {
    _deviceClient->didStartProcessingFrame();
  }

  auto __weak weakSelf = self;

  // Handle requests that require the mainRenderer, if we have one.
  if (mainRenderer) {
    if (![self _crossPlatformSoundIntegrationIsEnabled]) {
      [_rendererEngineBridge requestSoundsWithRenderer:mainRenderer completion:nil];
    }

    if (!DEPreferences.enableDeviceClientIntegration) {
      [_rendererEngineBridge requestGPSSettingsWithRenderer:mainRenderer completion:nil];
    }

    if ([self _crossPlatformSoundIntegrationIsEnabled]) {
      if (auto soundManager = _deviceClient ? _deviceClient->soundManager() : nullptr) {
        auto nextFrame = _lastEvaluatedFrameNumber + 1;
        [_rendererEngineBridge
          requestSoundsWithRenderer:nil
                         completion:^(diamond::engine::WireGetSoundsResponse response) {
                           soundManager->processResponse(
                             response, nextFrame, mainRenderer.isRunning, mainRenderer.needsRendererReset);
                         }];
      }
    }

    // Note that this code relies on the fact that these requests will return before the requestLayers request returns. The bridge should be serial for these requests.

    [_rendererEngineBridge
      requestMediaCapturesWithRenderer:mainRenderer
                            completion:^(const diamond::engine::WireGetMediaCapturesResponse &response) {
                              auto strongSelf = weakSelf;
                              if (!strongSelf) {
                                return;
                              }
                              if (![strongSelf _crossPlatformSoundIntegrationIsEnabled]) {
                                return;
                              }

                              strongSelf->_deviceClient->updateAudioMeterRequests(response.audioMeteringRequests);
                            }];
    [_rendererEngineBridge requestMouseCursorWithRenderer:mainRenderer completion:nil];
    [_rendererEngineBridge requestOpenURLWithRenderer:mainRenderer completion:nil];
  }

  // Handle other requests that do not require the mainRenderer
  {
    if (DEPreferences.enableDeviceClientIntegration) {
      [_rendererEngineBridge requestGPSSettingsWithRenderer:nil
                                                 completion:^(BOOL needsGPS) {
                                                   [weakSelf _updateNeedsGPS:needsGPS];
                                                 }];
    }

    [_rendererEngineBridge
      requestMotionDataInfoWithRenderer:nil
                             completion:^(BOOL needsDeviceMotionData, BOOL needsHeadphoneMotionData) {
                               [weakSelf _updateNeedsDeviceMotionData:needsDeviceMotionData];
                               [weakSelf _updateNeedsHeadphoneMotionData:needsHeadphoneMotionData];
                             }];

    if (auto dataChannelManager = _deviceClient ? _deviceClient->dataChannelManager() : nullptr;
        dataChannelManager && !self.isRemote) {
      [_rendererEngineBridge getDataChannelRequests:^(diamond::engine::DataChannelRequestMap requests) {
        dataChannelManager->handleRequests(requests);
      }];
    }

    if (auto btManager = _deviceClient ? _deviceClient->bluetoothManager() : nullptr) {
      if (!self.isRemote) {
        [_rendererEngineBridge getBluetoothScanPeripheralRequest:^(BOOL scanPeripherals) {
          if (scanPeripherals != btManager->isScanning()) {
            if (scanPeripherals) {
              btManager->startPeripheralsScan();
            } else {
              btManager->stopPeripheralsScan();
            }
          }
        }];
      }
    }

    // Process TTS requests
    if (auto ttsManager = _deviceClient ? _deviceClient->ttsManager() : nullptr; ttsManager && !self.isRemote) {
      [_rendererEngineBridge
        getSpeechSynthesisRequests:^(std::vector<diamond::engine::SpeechSynthesisRequest> requests) {
          ttsManager->processRequests(requests);
        }];
    }

    // Process World Tracking requests for spatial anchoring
    if (auto worldTrackingManager = _deviceClient ? _deviceClient->worldTrackingManager() : nullptr) {
      worldTrackingManager->setWorldTrackingDelegate(_worldTrackingDelegate);
      [_rendererEngineBridge getWorldTrackingRequests:^(std::vector<diamond::engine::WorldTrackingRequest> requests) {
        worldTrackingManager->processRequests(requests);
      }];
    }
  }

  // Now that we've requested last frame's resources, reset the list so that the frame response that comes back will rebuild a new list of what is needed.

  [_rendererEngineBridge performOnRenderThread:^{
    if (auto strongSelf = weakSelf) {
      [strongSelf.mediaManager resetDesiredResources];
    }
  }];

  // Note: The request below retains renderers which can create a retain cycle if the
  // DRRendererEngineBridge keeps the callback block after the DRRenderer has stopped.
  // Having weak pointers here was overly complex, so there exists code in
  // -[DRRenderer stopRunning] to avoid this. If this retain cycle reappears look here!
  DRFrameStatusTracker *previousFrameInRenderer = _frameInRenderer;
  [_rendererEngineBridge
                       requestFromFrame:self->_lastEvaluatedFrameNumber
               layersResponseFromEngine:^(std::shared_ptr<const WireRendererResponse> getLayersResponse) {
                 // This is called on the callback queue *before* being dispatched to the Renderer Queue / main thread. We can safely block this queue if there is a previous frame
                 // that hasn't finished rendering.
                 auto strongSelf = weakSelf;
                 if (!strongSelf) {
                   return;
                 }

                 void (^engineFinishedProcessingCompletion)() = nil;
                 { // Lock scope
                   // We use a unique_lock, because it is needed for the waitForFrameFinishedSignal. unique_locks are similar
                   // to lock_guard, but they can be unlocked and relocked. Later, we transfer the lock to a lock_guard.
                   std::unique_lock<std::mutex> uniqueLock(strongSelf->_frameStatusLock);

                   // If there is a previousFrame and it hasn't finished rendering, then this will block the current thread and wait.
                   // It releases the lock and re-acquires it when appropriate
                   [previousFrameInRenderer blockAndWaitUntilFinishedUsingStatusLock:uniqueLock];

                   // Transfer from a unique_lock to a lock_guard, because we need that for transitionTimedActionsToStateIfAppropriate
                   std::lock_guard<std::mutex> lock(strongSelf->_frameStatusLock, std::adopt_lock);
                   uniqueLock
                     .release(); // Let the uniqueLock know it no longer owns the lock, so it won't be the one to unlock

                   frameStatus.status = DRFrameStatus::renderingInRenderer;
                   if (strongSelf->_frameInEngine == frameStatus) {
                     strongSelf->_frameInEngine = nil;
                     strongSelf->_frameInRenderer = frameStatus;

                     // Can't call this with the lock held, but we need to take a reference and clear
                     // the property with the lock held
                     engineFinishedProcessingCompletion = frameStatus.engineFinishedProcessingCompletion;
                     frameStatus.engineFinishedProcessingCompletion = nil;
                   }
                   [frameStatus transitionTimedActionsToStateIfAppropriate:DRTimedActionStateEngineStepped
                                                                statusLock:lock];
                 }

                 // Now go to the Renderer queue to actually render the layers
                 [strongSelf->_rendererEngineBridge performOnRenderThread:^() {
                   [weakSelf showFrameLayers:getLayersResponse->getLayersResponse
                                 inRenderers:renderers
                                mainRenderer:mainRenderer
                                 frameStatus:frameStatus];

                   // Now that we are done with the layer response we can deallocate it. It is a large struct, so deallocate it on a different queue
                   dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0),
                                  [keepAliveReference(getLayersResponse)]() mutable { keepAliveReference.reset(); });

                   if (completion) {
                     completion(YES);
                   }
                 }];

                 // Now we can call this completion
                 if (engineFinishedProcessingCompletion) {
                   engineFinishedProcessingCompletion();
                 }
               }
    callCompletionOnEngineCallbackQueue:YES];

  for (id<DREvaluatorRenderer> renderer in renderers) {
    [renderer evaluatorDidSendFrameRequests];
  }
}

- (void)_updateNeedsDeviceMotionData:(BOOL)needsDeviceMotionData
{
  DSetterReturnIfSameValue(_needsDeviceMotionData, needsDeviceMotionData);
  _needsDeviceMotionData = needsDeviceMotionData;

  if (!_deviceClient) {
    return;
  }

  const auto &motionManager = _deviceClient->motionManager();
  if (!motionManager) {
    return;
  }

  motionManager->setShouldCapture(_needsDeviceMotionData);
}

- (void)_updateNeedsHeadphoneMotionData:(BOOL)needsHeadphoneMotionData
{
  DSetterReturnIfSameValue(_needsHeadphoneMotionData, needsHeadphoneMotionData);
  _needsHeadphoneMotionData = needsHeadphoneMotionData;

  if (!_deviceClient) {
    return;
  }

  const auto &headphoneMotionManager = _deviceClient->headphoneMotionManager();
  if (!headphoneMotionManager) {
    return;
  }

  headphoneMotionManager->setShouldCapture(_needsHeadphoneMotionData);
}

- (void)_updateNeedsGPS:(BOOL)needsGPS
{
  // We only need to make changes when whether we need GPS changes.
  DSetterReturnIfSameValue(_needsGPS, needsGPS);
  _needsGPS = needsGPS;

  if (!_deviceClient) {
    return;
  }

  const auto &locationManager = _deviceClient->locationManager();
  if (!locationManager) {
    return;
  }

  if (_needsGPS) {
    locationManager->addObserver(_locationManagerObserver);
    locationManager->start();
  } else {
    locationManager->removeObserver(_locationManagerObserver);
    locationManager->stopIfNoObservers();
  }
}

- (BOOL)_crossPlatformSoundIntegrationIsEnabled
{
  if (DEPreferences.enableDeviceClientIntegration) {
    return _deviceClient && _deviceClient->soundManager();
  }

  return NO;
}

- (void)showFrameLayers:(const WireGetLayersResponse &)r
            inRenderers:(NSArray<id<DREvaluatorRenderer>> *)renderers
           mainRenderer:(id<DREvaluatorRenderer>)mainRenderer
            frameStatus:(DRFrameStatusTracker *)frameStatus
{
  BOOL evaluatorDidReset = NO;
  {
    std::lock_guard<std::mutex> lock(_frameStatusLock);
    evaluatorDidReset = r.engineFrameNumber < _lastEvaluatedFrameNumber;
    if (evaluatorDidReset) {
      _lastEvaluatedFrameNumber = r.engineFrameNumber;
      _lastEvaluatedFrameNumberDidReset = NO;
    }
  }
  if (evaluatorDidReset) {
    @synchronized(_userInput) {
      _userInput = [DRUserInputPrivate newKeepingPersistentDataFromPrevious:_userInput];
    }
  }

  [frameStatus transitionTimedActionsToStateIfAppropriate:DRTimedActionStateRendering
                                               statusLock:std::lock_guard<std::mutex>(_frameStatusLock)];

  // If the renderState we have appears to be "in the future" of the one we just received, it is because the prototype must
  // have reset so we should grab the renderState from the response. The engine *should* have been smart enough to send us
  // a complete renderState.
  const RenderState &responseRenderState = r.getRenderState();
  if (!_renderState ||
      _renderState->rootHierarchy().recursiveChildAddedOrDeletedFrame >
        responseRenderState.rootHierarchy().recursiveChildAddedOrDeletedFrame ||
      responseRenderState.getIsSparseUpdateAfterFrame() == 0) {
    _renderState = std::make_shared<RenderState>(responseRenderState);
    _engineRenderStateInspector = std::make_shared<RenderStateInspector>(_renderState);

    if (_renderStateInspector) {
      [_renderStateInspector updateRenderStateInspector:_engineRenderStateInspector];
    } else {
      _renderStateInspector = [[DRRenderStateInspector alloc] initWithRenderStateInspector:_engineRenderStateInspector];
    }

    if (responseRenderState.getIsSparseUpdateAfterFrame() != 0) {
      DEReportMustFix(
        @"We received a sparse RenderState before we ever had a full RenderState. We are missing RenderState information!");
    }
  } else {
    _renderState->updateWithSparseRenderState(responseRenderState);
  }

  // Restart things that need restarting if the first frame.
  if (r.engineFrameNumber == 1) {
    if (_deviceClient) {
      _deviceClient->restart();
    }
  }

  for (id<DREvaluatorRenderer> renderer in renderers) {
    [renderer updateWithLayersResponse:r renderState:*_renderState];
  }
  [frameStatus transitionTimedActionsToStateIfAppropriate:DRTimedActionStateFinished
                                               statusLock:std::lock_guard<std::mutex>(_frameStatusLock)];

  const auto frameNumber = r.engineFrameNumber;
  for (id<DREvaluatorRenderer> renderer in renderers) {
    [renderer requestsHaveFinishedForFrame:frameNumber];
  }

  if (_deviceClient) {
    _deviceClient->didEndProcessingFrame();
  }

  if (!self.hasRemoteViewerDrivingFrames && mainRenderer) {
    // Even if a movie is playing in multiple renderers, the engine acts like there is only one. If a remote viewer isn't driving
    // the frames then we just use the first DRRenderer to be the source-of-truth for these.
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      auto deviceClient = _deviceClient;
      if ([self _crossPlatformSoundIntegrationIsEnabled]) {
        input.timedAssetInfos = deviceClient->timedAssetInfos();
        input.audioMeteringInfos = deviceClient->audioMeteringInfos();
        input.audioStreamingInfos = deviceClient->audioStreamingInfos();
      } else {
        input.timedAssetInfos = mainRenderer.timedAssetInfos;
        input.audioMeteringInfos = mainRenderer.audioMeteringInfos;
        input.audioStreamingInfos = mainRenderer.audioStreamingInfos;
      }

      input.detectedFeatures = mainRenderer.detectedFeatures;
    }];
  }

  diamond::engine::MapViewOutputMap mapViewOutputs;
  for (id<DREvaluatorRenderer> renderer in renderers) {
    for (const auto &[path, output] : renderer.mapViewOutputs) {
      mapViewOutputs.insert_or_assign(path, output);
    }
  }
  [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
    input.mapViewOutputs = std::move(mapViewOutputs);
  }];

  if (const auto &dataChannelManager = _deviceClient ? _deviceClient->dataChannelManager() : nullptr) {
    __block auto dataChannelResponses = dataChannelManager->getResponses();
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      input.dataChannelResponses = std::move(dataChannelResponses);
    }];
  }

  if (const auto &btManager = _deviceClient ? _deviceClient->bluetoothManager() : nullptr) {
    __block auto peripherals = btManager->peripherals();
    __block auto status = btManager->status();
    __block auto isScanning = btManager->isScanning();
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      input.bluetoothInfo = {
        .status = status,
        .isScanning = isScanning,
        .peripherals = std::move(peripherals),
      };
    }];
  }

  // Collect TTS responses from the TTS manager
  if (const auto &ttsManager = _deviceClient ? _deviceClient->ttsManager() : nullptr) {
    __block auto ttsResponses = ttsManager->getResponses();
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      input.speechSynthesisResponses = std::move(ttsResponses);
    }];
  }

  // Collect World Tracking responses from the World Tracking manager
  if (const auto &worldTrackingManager = _deviceClient ? _deviceClient->worldTrackingManager() : nullptr) {
    __block auto worldTrackingResponses = worldTrackingManager->getResponses();
    [self threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
      input.worldTrackingResponses = std::move(worldTrackingResponses);
    }];
  }

  { // With the lock, mark this update request finished and update the observers
    std::lock_guard<std::mutex> lock(_frameStatusLock);
    frameStatus.status = DRFrameStatus::rendered;

    if (_frameInRenderer == frameStatus) {
      _frameInRenderer = nil;
    }

    // Update our last evaluated frame number
    if (frameNumber < _lastEvaluatedFrameNumber) {
      _lastEvaluatedFrameNumberDidReset = YES;
    }
    _lastEvaluatedFrameNumber = frameNumber;

    if (_debugNumberOfFramesToRecord > 0) {
      _debugFrameSamples.push_back({
        .frameTime = static_cast<CGFloat>([frameStatus.frameMetrics[@"overall"] doubleValue] / 1000.),
        .frameTimestamp = CACurrentMediaTime(),
      });
      // Drop the old samples
      while (_debugFrameSamples.size() > _debugNumberOfFramesToRecord) {
        _debugFrameSamples.pop_front();
      }
    }

    for (id<DREvaluatorObserver> observer in _observers) {
      [observer evaluator:self finishedFrameNumber:frameNumber];
    }
  }
  // If the next frame was waiting for this to finish, notify now. We must do this after the lock is released.
  [frameStatus notifyThatFrameIsFinishedAndLockIsNoLongerHeld];

  // Now, log the metrics for this frame
  DRCTScanFrameFinishedWithMetrics(frameNumber, frameStatus.frameMetrics);
}

- (void)addObserver:(id<DREvaluatorObserver>)obs
{
  std::lock_guard<std::mutex> l(_frameStatusLock);
  if (!_observers) {
    _observers = [NSHashTable weakObjectsHashTable];
  }
  if ([_observers containsObject:obs]) {
    DEReportMustFix(@"Evaluator observer added multiple times.");
  } else {
    [_observers addObject:obs];
  }
}

- (void)removeObserver:(id<DREvaluatorObserver>)obs
{
  std::lock_guard<std::mutex> l(_frameStatusLock);
  [_observers removeObject:obs];
}

- (std::deque<DRDebugFrameSample>)debugFrameSamples
{
  std::lock_guard<std::mutex> l(_frameStatusLock);
  return _debugFrameSamples;
}

- (void)setDebugSampleLastXFrames:(NSUInteger)numberOfFramesToSample
{
  std::lock_guard<std::mutex> l(_frameStatusLock);

  DSetterReturnIfSameValue(_debugNumberOfFramesToRecord, numberOfFramesToSample);
  _debugNumberOfFramesToRecord = numberOfFramesToSample;
  if (_debugNumberOfFramesToRecord <= 0) {
    _debugFrameSamples.clear();
  }
}

#pragma mark - WorldTrackingDelegateImplDelegate

- (void)onCapturedImageData:(NSData *)imageData
                  imageSize:(CGSize)imageSize
               recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
          captureRequestNum:(uint16_t)captureRequestNum
{
  DRRenderer *renderer = DESafeCastToClass(_mainRenderer, DRRenderer);
  if (!renderer) {
    return;
  }

  [renderer mediaCapture:nil
       capturedImageData:imageData
               imageSize:imageSize
              resourceID:DIdentifierCreate()
            recorderPath:recorderPath
       captureRequestNum:captureRequestNum];
}

#pragma mark - LocationObserverImplDelegate
- (void)onLocationUpdate:(const diamond::engine::LocationInfo &)locationInfo
{
  [self threadSafeAccessUserInput:^(id<DRRendererUserInput> _Nonnull input) {
    input.locationInfo = locationInfo;
  }];
}

@end

#pragma mark - User Input

@implementation DRUserInputPrivate {
  bool _textInputNeedsSending;
  engine::RendererTextInput _textInput;

  DRTouchInputMerger *_touchInputMerger;
}

@synthesize motionManager = _motionManager;
@synthesize headphoneMotionManager = _headphoneMotionManager;
@synthesize camera = _camera;
@synthesize deviceOrientation = _deviceOrientation;
@synthesize trackpadTouches = _trackpadTouches;
@synthesize textFieldLastChanged = _textFieldLastChanged;
@synthesize mousePosition = _mousePosition;
@synthesize mouseHovers = _mouseHovers;
@synthesize mouseScrollingDelta = _mouseScrollingDelta;
@synthesize keysDown = _keysDown;
@synthesize interfaceOrientation = _interfaceOrientation;
@synthesize gameController = _gameController;
@synthesize browserBackButtonClicked = _browserBackButtonClicked;
@synthesize timedAssetInfos = _timedAssetInfos;
@synthesize mapViewOutputs = _mapViewOutputs;
@synthesize detectedFeatures = _detectedFeatures;
@synthesize audioMeteringInfos = _audioMeteringInfos;
@synthesize audioStreamingInfos = _audioStreamingInfos;
@synthesize browserForwardButtonClicked = _browserForwardButtonClicked;
@synthesize hardwareBackButtonTapped = _hardwareBackButtonTapped;
@synthesize photoLibrary = _photoLibrary;
@synthesize locationInfo = _locationInfo;
@synthesize appearance = _appearance;
@synthesize openURLResponse = _openURLResponse;
@synthesize dataChannelResponses = _dataChannelResponses;
@synthesize bluetoothInfo = _bluetoothInfo;
@synthesize speechSynthesisResponses = _speechSynthesisResponses;
@synthesize worldTrackingResponses = _worldTrackingResponses;

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _textInput = {};
  _camera = engine::CameraType::None;
  _touchInputMerger = [DRTouchInputMerger new];

  _deviceOrientation = engine::DeviceOrientationInvalid;
  _interfaceOrientation = engine::InterfaceOrientationInvalid;

  return self;
}

+ (instancetype)newKeepingPersistentDataFromPrevious:(DRUserInputPrivate *)previous
{
  // Note: This should be kept in sync with ClientState::newKeepingPersistentData()
  DRUserInputPrivate *const updated = [self new];
  // This is not directly state, but a manager that we can query for motion data.
  if (const auto strongMotionManager = previous.motionManager.lock()) {
    updated.motionManager = strongMotionManager;
  }
  if (const auto strongHeadphoneMotionManager = previous.headphoneMotionManager.lock()) {
    updated.headphoneMotionManager = strongHeadphoneMotionManager;
  }

  // Anything that is safe to keep and may not be refreshed, should be persisted here.
  updated.photoLibrary = previous.photoLibrary;
  updated.locationInfo = previous.locationInfo;
  updated.appearance = previous.appearance;
  updated.openURLResponse = previous.openURLResponse;
  return updated;
}

- (void)setTouches:(NSArray<DRAbstractTouch *> *)touches
{
  _touchInputMerger.hostTouches = touches;
}

- (NSArray<DRAbstractTouch *> *)touches
{
  return _touchInputMerger.hostTouches;
}

- (void)setNativeViewTouches:(NSArray<DRAbstractTouch *> *)nativeViewTouches
{
  _touchInputMerger.nativeViewTouches = nativeViewTouches;
}

- (NSArray<DRAbstractTouch *> *)nativeViewTouches
{
  return _touchInputMerger.nativeViewTouches;
}

- (void)setDeviceOrientation:(engine::DeviceOrientation)deviceOrientation
{
  _deviceOrientation = deviceOrientation;
}

- (void)setInterfaceOrientation:(engine::InterfaceOrientation)interfaceOrientation
{
  _interfaceOrientation = interfaceOrientation;
}

- (void)setBrowserBackButtonClicked
{
  _browserBackButtonClicked = true;
}

- (void)setBrowserForwardButtonClicked
{
  _browserForwardButtonClicked = true;
}

- (void)setHardwareBackButtonTapped
{
  _hardwareBackButtonTapped = true;
}

- (void)setPhotoLibrary:(engine::PhotoLibrary)photoLibrary
{
  _photoLibrary = photoLibrary;
}

- (void)setTextFieldEnterPressed:(const diamond::engine::PatchIndexPath &)layerPath
                 nextFrameNumber:(int64_t)nextFrameNumber
{
  _textInput.layerPath = layerPath;

  _textInput.enterPressed = true;

  [self _textChanged:nextFrameNumber];
}

- (void)setInitialText:(NSString *)text forTextField:(const diamond::engine::PatchIndexPath &)layerPath
{
  _textInput.layerPath = layerPath;

  _textInput.text = fromNSString(text);

  // Do not note that the text changed, as it did not! This is just setting the initial so that it
  // will be sent with any non-text changing changes to _textInput!
}

- (void)sendUpdateText:(NSString *)text
          forTextField:(const diamond::engine::PatchIndexPath &)layerPath
       nextFrameNumber:(int64_t)nextFrameNumber
{
  _textInput.layerPath = layerPath;

  _textInput.text = fromNSString(text);

  [self _textChanged:nextFrameNumber];
}

- (void)setKeyboardHeight:(const CGFloat)height
                 progress:(const CGFloat)progress
      forFocusedTextField:(const diamond::engine::PatchIndexPath &)layerPath
       fakeKeyboardTapped:(const BOOL)tapped
          nextFrameNumber:(int64_t)nextFrameNumber
{
  _textInput.layerPath = layerPath;
  _textInput.keyboardHeight = height;
  _textInput.keyboardProgress = progress;
  _textInput.fakeKeyboardTapped = tapped;
  [self _textChanged:nextFrameNumber];
}

- (void)_textChanged:(int64_t)nextFrameNumber
{
  _textFieldLastChanged = nextFrameNumber;
  _textInput.lastChangedFrame = nextFrameNumber;
  _textInputNeedsSending = true;
}

- (std::optional<engine::RendererTextInput>)textInput
{
  if (_textInputNeedsSending) {
    return _textInput;
  } else {
    return std::nullopt;
  }
}

- (NSArray<DRAbstractTouch *> *)getAndMarkTouchesAsSent
{
  return [_touchInputMerger getAndMarkTouchesAsSent];
}

- (void)setDataChannelResponses:(diamond::engine::DataChannelResponseMap)dataChannelResponses
{
  DataChannelMapMerge(_dataChannelResponses, dataChannelResponses);
}

- (void)inputWasSent
{
  _browserBackButtonClicked = false;
  _browserForwardButtonClicked = false;
  _hardwareBackButtonTapped = false;
  _textInput.clearTransient();
  _textInputNeedsSending = false;
  _mouseScrollingDelta = {0., 0.};
  _mapViewOutputs.clear();
  _dataChannelResponses.clear();
}

@end

NS_ASSUME_NONNULL_END
