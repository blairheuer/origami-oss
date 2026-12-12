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

#import "DRRendererEngineBridge.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EngineAPI/renderer_bridge.h>
#import <EngineAPI/wire_renderer.h>
#import <EngineConfig/EngineConfig.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Renderer/DRCTScan.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DRLocationManager.h>
#import <RendererBase/DRDefines.h>
#import <RendererBase/DRMediaManager.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <diamond/core/didentifier.h>
#import <diamond/core/map.h>
#import <diamond/foundation/media_capture.h>
#import <diamond/foundation/touch.h>
#import <folly/container/F14Map.h>

#import "DRAbstractTouch.h"
#import "DRRenderer+EngineBridge.h"

#define ENABLE_RESOURCE_LOGGING 0

#if ENABLE_RESOURCE_LOGGING
#define DRResourceLog(...) NSLog(__VA_ARGS__)
#else
#define DRResourceLog(...)
#endif

using namespace diamond;

typedef void (^DRResponseBlock_t)(const std::shared_ptr<const WireRendererResponse> &);

struct DRResponseHandler {
  DRResponseBlock_t callback = nullptr;
  BOOL callOnRendererQueue = YES;

  DRResponseHandler(DRResponseBlock_t callback = nullptr, BOOL callOnRendererQueue = YES)
    : callback(callback)
    , callOnRendererQueue(callOnRendererQueue)
  {
  }
};

@implementation DRRendererEngineBridge {
  dispatch_queue_t _rendererQueue;
  std::shared_ptr<diamond::dispatch::IQueue> _engineQueue;
  std::shared_ptr<diamond::dispatch::IQueue> _engineCallbackQueue;

  RendererClientChannelPtr _channel;
  NSMutableSet<NSNumber *> *_pendingResources;

  // _requestIDToCallback and _hasDisconnected should only be accessed on _engineCallbackQueue
  folly::F14FastMap<engine::WireRequestID, DRResponseHandler> _requestIDToCallback;
  BOOL _hasDisconnected;
}

- (instancetype)init
{
  assert(0);
  return nil;
}

// Most commonly the renderQueue is nil, which means to use the main thread.
// But for Quicklook we can use a different queue.
- (instancetype)initWithChannel:(const RendererClientChannelPtr &)channel
                    engineQueue:(std::shared_ptr<diamond::dispatch::IQueue>)engineQueue
            engineCallbackQueue:(std::shared_ptr<diamond::dispatch::IQueue>)engineCallbackQueue
{
  return [self initWithChannel:channel engineQueue:engineQueue engineCallbackQueue:engineCallbackQueue renderQueue:nil];
}

- (instancetype)initWithChannel:(const RendererClientChannelPtr &)channel
                    engineQueue:(std::shared_ptr<diamond::dispatch::IQueue>)requestQueue
            engineCallbackQueue:(std::shared_ptr<diamond::dispatch::IQueue>)engineCallbackQueue
                    renderQueue:(dispatch_queue_t _Nullable)renderQueue
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _channel = channel;
  _engineQueue = requestQueue;
  _engineCallbackQueue = engineCallbackQueue;
  _rendererQueue = renderQueue;
  if (_rendererQueue) {
    DEMarkQueue(_rendererQueue);
  }

  auto __weak weakSelf = self;
  _channel->onReceive(
    [weakSelf](const std::shared_ptr<const WireRendererResponse> &response) { [weakSelf processResponse:response]; });

  _pendingResources = [NSMutableSet set];

  return self;
}

- (void)rendererWillStartRunning
{
  // Nothing to do.
}

- (void)rendererWillStopRunning
{
  // Clear out the callbacks as nothing will trigger them to be called and they
  // may retain a reference to the renderer that may now go away.
  auto __weak weakSelf = self;
  if (_engineCallbackQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineCallbackQueue.");
    return;
  }

  _engineCallbackQueue->async([weakSelf] {
    if (auto strongSelf = weakSelf) {
      strongSelf->_requestIDToCallback.clear();
    }
  });
}

- (void)requestDesiredResourceForMediaManager:(id<DRMediaManager>)mediaManager
{
  NSSet<NSNumber *> *const desiredSet = mediaManager.desiredResources;

  if (!desiredSet.count) {
    return;
  }

  auto __weak weakSelf = self;
  __weak id<DRMediaManager> weakMediaManager = mediaManager;
  [desiredSet enumerateObjectsUsingBlock:^(NSNumber *resource, BOOL *stop) {
    if (![self->_pendingResources containsObject:resource]) {
      [self requestResource:[resource drIdentifierValue]
               resourceSize:0
                includeData:NO
               outputStream:nil
                 completion:^(const engine::WireGetResourceResponse &response) {
                   [weakSelf loadedResource:response forMediaManager:weakMediaManager];
                 }];
    }
  }];

  [_pendingResources unionSet:desiredSet];
}

- (void)loadedResource:(const engine::WireGetResourceResponse &)response
       forMediaManager:(nullable id<DRMediaManager>)mediaManager
{
  DRResourceLog(@"RendererBridge: Loaded resource for %llu", response.opaque);

  if (response.type == engine::WireResourceType::SPARK_EFFECT) {
    [_pendingResources removeObject:@(response.opaque)];
    return;
  }

  const engine::ResourceFile file = response.resourceFile();

  // You shouldn't get an invalid resource from the engine in the first place, but if you tried to fetch one,
  // you would get back an invalid type. Double check here before crashing below trying to read data.
  if (file.type == engine::ResourceFileType::INVALID) {
    DRResourceLog(@"RendererBridge: Resource file type was invalid!");
    return;
  }

  // We need to determine if the data for this file is available either with the bytes being available directly
  // or the file existing in the cache.
  bool resourceFileDataAvailable = !file.data.empty();

  // No data, so check for the file in the cache.
  NSURL *cacheFileURL;
  if (!resourceFileDataAvailable) {
    DRResourceLog(@"RendererBridge: Resource file data not available. Checking for data in cache");
    cacheFileURL = [mediaManager cacheFileURLForResourceFile:file];
    if (cacheFileURL) {
      resourceFileDataAvailable = [[NSFileManager defaultManager] fileExistsAtPath:[cacheFileURL path] isDirectory:nil];
    } else {
      resourceFileDataAvailable = false;
    }
    DRResourceLog(@"RendererBridge: Resource file was %@ at location %@",
                  resourceFileDataAvailable ? @"available" : @"NOT available",
                  cacheFileURL.path);
  }

  // Unable to get the data directly or from the cache, so we must re-request this resource and specify that we
  // want the data directly.
  if (!resourceFileDataAvailable) {
    DRResourceLog(@"RendererBridge: Resource file data not available. Requesting from engine");

    // Create a new file for this resource and a dispatch source to write data to
    [[NSFileManager defaultManager] createFileAtPath:[cacheFileURL path] contents:nil attributes:nil];
    NSOutputStream *const outputStream = [NSOutputStream outputStreamWithURL:cacheFileURL append:NO];
    [outputStream open];

    auto __weak weakSelf = self;
    __weak id<DRMediaManager> weakMediaManager = mediaManager;
    // Request the resource, passing in the dispatch source to handle chunks being written to the cache
    [self
      requestResource:response.opaque
         resourceSize:response.resourceSize
          includeData:YES
         outputStream:outputStream
           completion:[weakSelf, response, outputStream, weakMediaManager](const engine::WireGetResourceResponse &) {
             auto strongSelf = weakSelf;
             if (!strongSelf) {
               return;
             }
             DRResourceLog(@"RendererBridge: Resource data request completed. Closing output stream");
             [outputStream close];
             // At this point the response still doesn't have the data but the data is now in the cache
             // so just allow this to retry adding the resource
             [strongSelf loadedResource:response forMediaManager:weakMediaManager];
           }];
    return;
  }

  // If we get here, then we must have the data for this resource available to us, so we can pass it along to
  // the renderer.
  switch (response.type) {
    case engine::WireResourceType::IMAGE:
      DRResourceLog(@"RendererBridge: Adding image %llu to renderer", response.opaque);
      [mediaManager addImage:response.image forOpaque:response.opaque];
      break;
    case engine::WireResourceType::VIDEO:
      DRResourceLog(@"RendererBridge: Adding video %llu to renderer", response.opaque);
      [mediaManager addVideo:response.video forOpaque:response.opaque];
      break;
    case engine::WireResourceType::SOUND:
      DRResourceLog(@"RendererBridge: Adding sound %llu to renderer", response.opaque);
      [mediaManager addSound:response.sound forOpaque:response.opaque];
      break;
    case engine::WireResourceType::KEYFRAMES:
      DRResourceLog(@"RendererBridge: Adding keyframes %llu to renderer", response.opaque);
      [mediaManager addKeyframes:response.keyframes forOpaque:response.opaque];
      break;
    case engine::WireResourceType::SPARK_EFFECT:
      break;
    case engine::WireResourceType::LOTTIE_ANIMATION:
      DRResourceLog(@"RendererBridge: Adding Lottie Effect %llu to renderer", response.opaque);
      [mediaManager addLottieAnimation:response.lottie forOpaque:response.opaque];
      break;
    case engine::WireResourceType::MODEL_3D:
      DRResourceLog(@"RendererBridge: Adding 3D Model %llu to renderer", response.opaque);
      [mediaManager addModel3D:response.model forOpaque:response.opaque];
      break;
    case engine::WireResourceType::DATA_FILE:
    case engine::WireResourceType::SCRIPT:
    default:
      DEReportMustFix(@"Bad resource return type");
      break;
  }

  [_pendingResources removeObject:@(response.opaque)];
}

- (void)processResponse:(const std::shared_ptr<const WireRendererResponse> &)response
{
  DEReportMustFixIfNot(_engineCallbackQueue->isRunningOnThisQueue(), @"This should be running on _engineCallbackQueue");

  const auto &callbackIt = _requestIDToCallback.find(response->requestId);
  if (callbackIt != _requestIDToCallback.end()) {
    const auto &callbackInfo = callbackIt->second;

    if (callbackInfo.callback != nil) {
      if (callbackInfo.callOnRendererQueue) {
        [self performOnRenderThread:[callback = callbackInfo.callback, response] { callback(response); }];
      } else {
        // Call on the engine callback queue we are already on
        callbackInfo.callback(response);
      }
    }

    // Remove the callback info now that it has been completed
    _requestIDToCallback.erase(callbackIt);
  }
}

- (void)requestResource:(engine::ID)resourceID
           resourceSize:(engine::UInteger)resourceSize
            includeData:(BOOL)includeData
           outputStream:(NSOutputStream *)outputStream
             completion:(void (^)(const engine::WireGetResourceResponse &))completion
{
  DRResourceLog(@"RendererBridge: Requesting resource %llu. Size: %llu. Including Data: %@",
                resourceID,
                resourceSize,
                includeData ? @"YES" : @"NO");
  if (!includeData) {
    engine::WireRendererRequest request {
      .requestType = engine::WireRendererRequestType::GET_RESOURCE,
    };

    request.getResourceRequest.opaque = resourceID;
    request.getResourceRequest.includeData = false;
    [self _processRequest:request
          responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
            if (completion) {
              completion(response->getResourceResponse);
            }
          })}];
    return;
  }

  // Fire off requests for each chunk of the resource
  engine::SizeType byteOffset = 0;
  __block engine::SizeType currentOffset = 0;
  const engine::SizeType expectedFileSize = resourceSize;

  while (byteOffset < resourceSize) {
    const engine::WireRendererRequest request {
      .requestType = engine::WireRendererRequestType::GET_RESOURCE,

      .getResourceRequest.opaque = resourceID,
      .getResourceRequest.includeData = true,
      .getResourceRequest.byteOffset = byteOffset,
      .getResourceRequest.byteLimit = engine::ResourceChunkSize,
    };

    byteOffset += engine::ResourceChunkSize;

    auto __weak weakSelf = self;
    [self _processRequest:request
          responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
            auto strongSelf = weakSelf;
            if (!strongSelf) {
              return;
            }

            // Get information about this file
            DRResourceLog(@"Received Chunk Request");
            engine::ResourceFile file = response->getResourceResponse.resourceFile();

            // Create data to append
            DRResourceLog(@"Preparing Chunk Data For Writing");
            const NSInteger bytesWritten = [outputStream write:file.data.data() maxLength:file.data.size()];
            NSError *const error = [outputStream streamError];
            if (error) {
              DRResourceLog(@"Error writing to stream: %@", error);
            } else {
              DRResourceLog(@"Wrote %d bytes to stream", bytesWritten);
            }
            currentOffset += bytesWritten;
            DRResourceLog(@"Received %llu of %llu expected bytes", currentOffset, expectedFileSize);
            if (currentOffset >= expectedFileSize) {
              DRResourceLog(@"Finished writing data.");
              if (completion) {
                completion(response->getResourceResponse);
              }
            }
          })}];
  }
}

- (void)performOnRenderThread:(void (^)(void))block
{
  if (_rendererQueue) {
    dispatch_async(_rendererQueue, block);
  } else {
    // Using CFRunloop to get to the main thread is more reliable than using dispatch_get_main_queue.
    // When dragging, for example, there can be many event loops executed without any processing of
    // the main queue.
    auto *const main = CFRunLoopGetMain();
    CFRunLoopPerformBlock(main, (CFStringRef)NSRunLoopCommonModes, block);
    CFRunLoopWakeUp(main);
  }
}

- (void)__processRequest:(const std::shared_ptr<const WireRendererRequest> &)request
         responseHandler:(DRResponseHandler)responseHandler
{
  DEReportMustFixIfNot(_engineQueue->isRunningOnThisQueue(), @"This should be running on _engineQueue");

  if (!_channel || !_engineQueue) {
    DEReportMustFix(@"WE HAVE NO RENDERER BRIDGE LOLO");
    return;
  }

  if (responseHandler.callback) {
    const engine::ID requestId = request->requestId;
    auto __weak weakSelf = self;
    if (_engineCallbackQueue == nullptr) {
      DEReportMustFix(@"Attempted to use null _engineCallbackQueue.");
      return;
    }
    _engineCallbackQueue->async([responseHandler, requestId, weakSelf] {
      [weakSelf _setResponseHandler:responseHandler forRequestID:requestId];
    });
  }

  if (_channel) {
    _channel->send(request);
  }
}

- (void)_setResponseHandler:(DRResponseHandler)responseHandler forRequestID:(engine::WireRequestID)requestId
{
  DEReportMustFixIfNot(_engineCallbackQueue->isRunningOnThisQueue(), @"This should be running on _engineCallbackQueue");

  if (responseHandler.callback) {
    // Once we've disconnected, these requests will never be served. If we allow things to be added
    // here after disconnection then these blocks will leak whatever they retain.
    if (!_hasDisconnected) {
      _requestIDToCallback[requestId] = responseHandler;
    }
  } else {
    _requestIDToCallback.erase(requestId);
  }
}

- (void)_processRequest:(const engine::WireRendererRequest &)request responseHandler:(DRResponseHandler)responseHandler
{
  auto __weak weakSelf = self;
  if (_engineQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineQueue.");
    return;
  }
  _engineQueue->async([weakSelf, request, responseHandler] {
    if (auto strongSelf = weakSelf) {
      engine::WireRendererRequest r = request;
      r.requestId = DIdentifierCreate();
      r.measurePerformance = static_cast<bool>(DRCTScanEnabled());
      r.currentTime = DRCTScanCurrentTime(); // Needs to be here to be set when work actually starts.
      [weakSelf __processRequest:std::make_shared<const WireRendererRequest>(std::move(r))
                 responseHandler:responseHandler];
    }
  });
}

- (void)requestFromFrame:(diamond::engine::FrameNumber)lastRenderedFrame
             layersResponseFromEngine:
               (void (^_Nullable)(std::shared_ptr<const diamond::WireRendererResponse> getLayersResponse))completion
  callCompletionOnEngineCallbackQueue:(BOOL)callCompletionOnEngineCallbackQueue
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_LAYERS,
    .getLayersRequest =
      {
        .partial = true,
        .lastRenderedFrame = lastRenderedFrame,
      },
  };

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
                           if (completion) {
                             completion(response);
                           }
                         }),
                         !callCompletionOnEngineCallbackQueue}];
}

- (void)requestSoundsWithRenderer:(nullable id<DREvaluatorRenderer>)renderer
                       completion:(void (^_Nullable)(diamond::engine::WireGetSoundsResponse response))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_SOUNDS,
  };

  auto __weak weakRenderer = renderer;
  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (completion) {
            completion(response->getSoundsResponse);
          }

          [weakRenderer updateWithSounds:response->getSoundsResponse.sounds];
          [weakRenderer updateWithHaptics:response->getSoundsResponse.haptics];
        })}];
}

- (void)requestMediaCapturesWithRenderer:(id<DREvaluatorRenderer>)renderer
                              completion:(void (^_Nullable)(
                                           const diamond::engine::WireGetMediaCapturesResponse &response))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_MEDIA_CAPTURES,
  };

  auto __weak weakRenderer = renderer;
  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          [weakRenderer updateWithMediaCaptures:response->getMediaCapturesResponse.mediaCaptures];
          [weakRenderer updateNeedsPhotoLibrary:response->getMediaCapturesResponse.needsPhotoLibrary];
          [weakRenderer updateWithImageDetectorRequests:response->getMediaCapturesResponse.imageDetectorRequests];
          [weakRenderer updateWithAudioMeteringRequests:response->getMediaCapturesResponse.audioMeteringRequests];

          if (completion) {
            completion(response->getMediaCapturesResponse);
          }
        })}];
}

- (void)requestGPSSettingsWithRenderer:(nullable id<DREvaluatorRenderer>)renderer
                            completion:(void (^_Nullable)(BOOL needsGPS))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_GPS_SETTINGS,
  };

  auto __weak weakRenderer = renderer;
  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          const BOOL needsGPS = response->getGPSSettingsResponse.needsGPS;
          if (completion) {
            completion(needsGPS);
          }

          [weakRenderer updateNeedsGPS:needsGPS];
        })}];
}

- (void)requestMotionDataInfoWithRenderer:(nullable id<DREvaluatorRenderer>)renderer
                               completion:(void (^_Nullable)(BOOL needsDeviceMotionData,
                                                             BOOL needsHeadphoneMotionData))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_MOTION_DATA_INFO,
  };

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (completion) {
            completion(response->getMotionDataInfoResponse.needsDeviceMotionData,
                       response->getMotionDataInfoResponse.needsHeadphoneMotionData);
          }
        })}];
}

- (void)getSpeechSynthesisRequests:(void (^_Nullable)(std::vector<diamond::engine::SpeechSynthesisRequest>))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_SPEECH_SYNTHESIS_INFO,
  };

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (response) {
            DESafeCallBlock(completion, response->getSpeechSynthesisResponse.speechSynthesisRequests);
          }
        })}];
}

- (void)getWorldTrackingRequests:(void (^_Nullable)(std::vector<diamond::engine::WorldTrackingRequest>))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_WORLD_TRACKING_INFO,
  };

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (response) {
            DESafeCallBlock(completion, response->getWorldTrackingResponse.worldTrackingRequests);
          }
        })}];
}

- (void)getDataChannelRequests:(void (^_Nullable)(diamond::engine::DataChannelRequestMap))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_DATA_CHANNEL_INFO,
  };

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (response) {
            DESafeCallBlock(completion, response->getDataChannelResponse.dataChannelInfo);
          }
        })}];
}

- (void)getBluetoothScanPeripheralRequest:(void (^_Nullable)(BOOL scanPeripherals))completion
{
  const engine::WireRendererRequest request {.requestType = engine::WireRendererRequestType::GET_BLUETOOTH_INFO};

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          const BOOL scanPeripherals = response->getBluetoothResponse.scanPeripherals;
          if (completion) {
            completion(scanPeripherals);
          }
        })}];
}

- (void)requestMouseCursorWithRenderer:(id<DREvaluatorRenderer>)renderer completion:(void (^_Nullable)())completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_MOUSE_CURSOR,
  };

  auto __weak weakRenderer = renderer;
  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          [weakRenderer updateWithMouseCursor:response->getMouseCursorResponse.cursorInfo];

          if (completion) {
            completion();
          }
        })}];
}

- (void)requestOpenURLWithRenderer:(id<DREvaluatorRenderer>)renderer completion:(void (^_Nullable)())completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::OPEN_URL,
  };

  auto __weak weakRenderer = renderer;
  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          [weakRenderer updateOpenURL:diamond::toNSString(response->getOpenURLResponse.url)];

          if (completion) {
            completion();
          }
        })}];
}

- (void)uploadImage:(const diamond::engine::ImageResourceData &)image
         resourceID:(DRIdentifier)resourceID
       recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
  captureRequestNum:(uint16_t)captureRequestNum
{
  [self _uploadImage:image
           resourceID:resourceID
         recorderPath:recorderPath
    captureRequestNum:captureRequestNum
        includingData:NO];
}

- (void)_uploadImage:(const diamond::engine::ImageResourceData &)image
          resourceID:(DRIdentifier)resourceID
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum
       includingData:(BOOL)includingData
{
  engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::PUT_RESOURCE,

    .putResourceRequest.type = engine::WireResourceType::IMAGE,
    .putResourceRequest.opaque = resourceID,
    .putResourceRequest.recorderPath = recorderPath,
    .putResourceRequest.captureRequestNum = captureRequestNum,
  };

  if (includingData) {
    request.putResourceRequest.image = image;
  } else {
    request.putResourceRequest.image = (diamond::engine::ImageResourceData) {
      .width = image.width,
      .height = image.height,
      .format = image.format,
      .scale = image.scale,
      .file = image.file.withoutData(),
      .bookmark = image.bookmark.withoutData(),
    };
  }

  // Copy to keep around for the response handler.
  const diamond::engine::ImageResourceData copyImage = image;
  const diamond::engine::PatchIndexPath copyRecorderPath = recorderPath;

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (response->putResourceResponse.needsData) {
            if (includingData) {
              DECReportMustFix(@"Error: PutRequest for image included data but PutResponse is still asking for data.");
            } else {
              [self _uploadImage:copyImage
                       resourceID:resourceID
                     recorderPath:copyRecorderPath
                captureRequestNum:captureRequestNum
                    includingData:YES];
            }
          }
        })}];
}

- (void)uploadVideo:(const diamond::engine::VideoResourceData &)video
       videoFileURL:(NSURL *)videoFileURL
         resourceID:(DRIdentifier)resourceID
       recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
  captureRequestNum:(uint16_t)captureRequestNum
{
  [self _uploadVideo:video
         videoFileURL:videoFileURL
           resourceID:resourceID
         recorderPath:recorderPath
    captureRequestNum:captureRequestNum
        includingData:NO];
}

- (void)_uploadVideo:(const diamond::engine::VideoResourceData &)video
        videoFileURL:(NSURL *)videoFileURL
          resourceID:(DRIdentifier)resourceID
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum
       includingData:(BOOL)includingData
{
  engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::PUT_RESOURCE,

    .putResourceRequest.type = engine::WireResourceType::VIDEO,
    .putResourceRequest.opaque = resourceID,
    .putResourceRequest.recorderPath = recorderPath,
    .putResourceRequest.captureRequestNum = captureRequestNum,
  };

  if (includingData) {
    NSData *const videoData = [NSData dataWithContentsOfURL:videoFileURL];
    request.putResourceRequest.video = diamond::engine::VideoResourceData {
      .width = video.width,
      .height = video.height,
      .container = video.container,
      .duration = video.duration,
      .file =
        diamond::engine::ResourceFile {
          .type = video.file.type,
          .data = std::vector<uint8_t>((uint8_t *)videoData.bytes, (uint8_t *)videoData.bytes + videoData.length),
          .cacheFileName = video.file.cacheFileName,
        },
      .preview = video.preview,
      .bookmark = video.bookmark,
    };
  } else {
    request.putResourceRequest.video = diamond::engine::VideoResourceData {
      .width = video.width,
      .height = video.height,
      .container = video.container,
      .duration = video.duration,
      .file = video.file.withoutData(),
      .preview = video.preview.withoutData(),
      .bookmark = video.bookmark.withoutData(),
    };
  }

  // Copy to keep around for the response handler.
  const diamond::engine::VideoResourceData copyVideo = video;
  const diamond::engine::PatchIndexPath copyRecorderPath = recorderPath;

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (response->putResourceResponse.needsData) {
            if (includingData) {
              DECReportMustFix(@"Error: PutRequest for video included data but PutResponse is still asking for data.");
            } else {
              [self _uploadVideo:copyVideo
                     videoFileURL:videoFileURL
                       resourceID:resourceID
                     recorderPath:copyRecorderPath
                captureRequestNum:captureRequestNum
                    includingData:YES];
            }
          }
        })}];
}

- (void)uploadSound:(const diamond::engine::SoundResourceData &)sound
       soundFileURL:(NSURL *)soundFileURL
         resourceID:(DRIdentifier)resourceID
       recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
  captureRequestNum:(uint16_t)captureRequestNum
{
  [self _uploadSound:sound
         soundFileURL:soundFileURL
           resourceID:resourceID
         recorderPath:recorderPath
    captureRequestNum:captureRequestNum
        includingData:NO];
}

- (void)_uploadSound:(const diamond::engine::SoundResourceData &)sound
        soundFileURL:(NSURL *)soundFileURL
          resourceID:(DRIdentifier)resourceID
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum
       includingData:(BOOL)includingData
{
  engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::PUT_RESOURCE,

    .putResourceRequest.type = engine::WireResourceType::SOUND,
    .putResourceRequest.opaque = resourceID,
    .putResourceRequest.recorderPath = recorderPath,
    .putResourceRequest.captureRequestNum = captureRequestNum,
  };

  if (includingData) {
    NSData *const soundData = [NSData dataWithContentsOfURL:soundFileURL];
    request.putResourceRequest.sound = diamond::engine::SoundResourceData {
      .container = sound.container,
      .duration = sound.duration,
      .file =
        diamond::engine::ResourceFile {
          .type = sound.file.type,
          .data = std::vector<uint8_t>((uint8_t *)soundData.bytes, (uint8_t *)soundData.bytes + soundData.length),
          .cacheFileName = sound.file.cacheFileName,
        },
      .bookmark = sound.bookmark,
    };
  } else {
    request.putResourceRequest.sound = diamond::engine::SoundResourceData {
      .container = sound.container,
      .duration = sound.duration,
      .file = sound.file.withoutData(),
      .bookmark = sound.bookmark.withoutData(),
    };
  }

  // Copy to keep around for the response handler.
  const diamond::engine::SoundResourceData copySound = sound;
  const diamond::engine::PatchIndexPath copyRecorderPath = recorderPath;

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          if (response->putResourceResponse.needsData) {
            if (includingData) {
              DECReportMustFix(@"Error: PutRequest for sound included data but PutResponse is still asking for data.");
            } else {
              [self _uploadSound:copySound
                     soundFileURL:soundFileURL
                       resourceID:resourceID
                     recorderPath:copyRecorderPath
                captureRequestNum:captureRequestNum
                    includingData:YES];
            }
          }
        })}];
}

- (void)stepFrameWithEngineQueueCompletion:
  (void (^_Nullable)(const std::shared_ptr<const WireRendererResponse> &stepResponse))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::STEP_FRAME,
  };

  [self _processRequest:request
        responseHandler:{
                          completion,
                          NO // Call on engine callback queue
  }];
}

static engine::Touch abstractTouchToEngineTouch(DRAbstractTouch *t)
{
  return engine::Touch {
    .location = diamond::fromCGPoint(t.point),
    .force = t.force,
    .identifier = t.identifier,
    .layerPath = t.layerPath,
    .layerLocation = diamond::fromCGPoint(t.layerLocation),
    .ancestorTouches = NSDictionaryReader<diamond::map<engine::ID, engine::Touch>>(
      t.ancestorTouches,
      [&](std::pair<NSNumber *, DRAbstractTouch *> pair) {
        return std::make_pair([pair.first unsignedIntegerValue], abstractTouchToEngineTouch(pair.second));
      }),
    .mouseButton = t.button,
  };
}

static engine::Touch trackpadTouchToEngineTouch(DRAbstractTouch *t)
{
  return engine::Touch {
    .location = diamond::fromCGPoint(t.point),
    .force = t.force,
    .identifier = t.identifier,
    .mouseButton = t.button,
  };
}

- (void)sendInput:(id<DRRendererUserInput>)input asPrimary:(BOOL)asPrimary frameNumber:(engine::FrameNumber)frameNumber
{
  // !!! This is called on a background thread, so be careful not to access most
  // ivars which are meant for the renderer queue (usually main) only.
  NSArray<DRAbstractTouch *> *const touches = [input getAndMarkTouchesAsSent];
  const auto strongMotionManager = input.motionManager.lock();
  const auto strongHeadphoneMotionManager = input.headphoneMotionManager.lock();

  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::UPDATE_CLIENT_STATE,
    .updateInputRequest =
      {
        .isPrimary = static_cast<bool>(asPrimary),
        .currentTouches = NSArrayReader<engine::Touch>(touches, abstractTouchToEngineTouch),
        .trackpadTouches = NSArrayReader<engine::Touch>(input.trackpadTouches, trackpadTouchToEngineTouch),
        .keysDown = NSArrayReader<std::string>(input.keysDown, [](NSString *s) { return fromNSString(s); }),
        // Note that this would get overridden by a remote viewer, but that's probably ok
        .clientButtons =
          engine::ClientButtons {
            .browserBackButton = input.browserBackButtonClicked,
            .browserForwardButton = input.browserForwardButtonClicked,
            .hardwareBackButton = input.hardwareBackButtonTapped,
          },
        .mousePosition = input.mousePosition ? std::optional<engine::Touch>({
                                                 .location = diamond::fromCGPoint(input.mousePosition.point),
                                                 .identifier = input.mousePosition.identifier,
                                               })
                                             : std::nullopt,
        .mouseHovers = NSArrayReader<engine::Touch>(input.mouseHovers, abstractTouchToEngineTouch),
        .mouseScrollingDelta = diamond::fromCGVector(input.mouseScrollingDelta),
        .motion = strongMotionManager
          ? std::optional<diamond::engine::RendererMotionInfo>(strongMotionManager->motionInfo())
          : std::nullopt,
        .headphoneMotion = strongHeadphoneMotionManager
          ? std::optional<diamond::engine::RendererMotionInfo>(strongHeadphoneMotionManager->motionInfo())
          : std::nullopt,
        .gameController = input.gameController.connected ? std::optional<engine::GameController>(
                                                             {
                                                               .connected = input.gameController.connected,
                                                               .triggerL1 = input.gameController.triggerL1,
                                                               .triggerL2 = input.gameController.triggerL2,
                                                               .triggerR1 = input.gameController.triggerR1,
                                                               .triggerR2 = input.gameController.triggerR2,
                                                               .buttonL3 = input.gameController.buttonL3,
                                                               .buttonR3 = input.gameController.buttonR3,
                                                               .buttonX = input.gameController.buttonX,
                                                               .buttonY = input.gameController.buttonY,
                                                               .buttonA = input.gameController.buttonA,
                                                               .buttonB = input.gameController.buttonB,
                                                               .pause = input.gameController.pause,
                                                               .dPad = input.gameController.dPad,
                                                               .thumbStickLeft = input.gameController.thumbStickLeft,
                                                               .thumbStickRight = input.gameController.thumbStickRight,
                                                               .buttonMenu = input.gameController.buttonMenu,
                                                               .buttonHome = input.gameController.buttonHome,
                                                               .acceleration = input.gameController.acceleration,
                                                               .rotationRate = input.gameController.rotationRate,
                                                               .triggerL2Value = input.gameController.triggerL2Value,
                                                               .triggerR2Value = input.gameController.triggerR2Value,
                                                               .touchpadPressed = input.gameController.touchpadPressed,
                                                               .touchpad1Active = input.gameController.touchpad1Active,
                                                               .touchpad1 = input.gameController.touchpad1,
                                                               .touchpad2Active = input.gameController.touchpad2Active,
                                                               .touchpad2 = input.gameController.touchpad2,
                                                             })
                                                         : std::nullopt,
        .textInput = input.textInput,
        .deviceOrientation = input.deviceOrientation,
        .interfaceOrientation = input.interfaceOrientation,
        .timedAssetInfos = input.timedAssetInfos,
        .photoLibrary = input.photoLibrary,
        .audioMeteringInfos = input.audioMeteringInfos,
        .audioStreamingInfos = input.audioStreamingInfos,
        .locationInfo = input.locationInfo,
        .detectedFeatures = input.detectedFeatures,
        .appearance = input.appearance,
        .frameNumber = static_cast<long>(frameNumber),
        .openURLResponse = input.openURLResponse,
        .dataChannelResponses = input.dataChannelResponses,
        .bluetoothInfo = input.bluetoothInfo,
        .speechSynthesisResponses = input.speechSynthesisResponses,
        .worldTrackingResponses = input.worldTrackingResponses,
        .mapViewOutputs = input.mapViewOutputs,
      },
  };

  [input inputWasSent];
  [self _processRequest:request responseHandler:{nil}];
}

- (void)setRenderDisabledArtboards:(BOOL)renderDisabledArtboards
{
  DSetterReturnIfSameValue(_renderDisabledArtboards, renderDisabledArtboards);
  _renderDisabledArtboards = renderDisabledArtboards;

  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::SET_RENDER_DISABLED_ARTBOARDS,
    .setRenderDisabledArtboardsRequest =
      {
        .shouldRenderDisabledArtboards = (bool)_renderDisabledArtboards,
      },
  };
  [self _processRequest:request responseHandler:{nil}];
}

- (void)requestConfigWithCompletion:(void (^)(NSURL *_Nullable cacheDirectoryURL))completion
{
  const engine::WireRendererRequest request {
    .requestType = engine::WireRendererRequestType::GET_CONFIG,
  };

  [self _processRequest:request
        responseHandler:{(^(const std::shared_ptr<const WireRendererResponse> &response) {
          // Use the cache directory if it exists locally, otherwise generate one on our own.
          engine::Unstructured::Map config = response->getConfigResponse.config.asMap();
          NSString *const path = diamond::toNSString(config[engine::ConfigKeys::RESOURCE_CACHE_PATH].asString());

          if (completion) {
            if ([[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:nil]) {
              completion([NSURL fileURLWithPath:path]);
            } else {
              completion(nil);
            }
          }
        })}];
}

- (void)observeExecutionWithEvaluatorID:(DRIdentifier)evaluatorID
                           instancePath:(DEPatchIndexPathModel *)instancePath
              portsToSendFullLoopValues:(NSSet<NSNumber *> *)fullLoopPorts
                              loopIndex:(NSUInteger)loopIndex
           completionForBackgroundQueue:
             (void (^)(const std::shared_ptr<const WireRendererResponse> &response))completion
{
  const engine::WireRendererRequest rendererRequest {
    .requestType = engine::WireRendererRequestType::OBSERVE_EXECUTION,
    .observeExecutionRequest =
      {
        .evaluatorID = evaluatorID,
        .instancePath = instancePath ? instancePath.enginePatchIndexPath : diamond::engine::emptyPatchIndexPath(),
        .fullLoopPorts = NSSetReader<folly::F14FastSet<engine::PortID>>(
          fullLoopPorts, [](NSNumber *n) { return [n deIdentifierValue]; }),
        .loopIndex = loopIndex,
      },
  };

  [self _processRequest:rendererRequest
        responseHandler:{
                          completion,
                          NO // callOnRendererQueue = NO, which means this can be processed on the background
  }];
}

- (void)snapshotExecutionWithEvaluatorID:(DRIdentifier)evaluatorID
                            instancePath:(nullable DEPatchIndexPathModel *)instancePath
                               loopIndex:(NSUInteger)loopIndex
               portsToSendFullLoopValues:(NSSet<NSNumber *> *)fullLoopPorts
            completionForBackgroundQueue:
              (void (^)(const std::shared_ptr<const WireRendererResponse> &response))completion
{
  const engine::WireRendererRequest rendererRequest {
    .requestType = engine::WireRendererRequestType::SNAPSHOT_EXECUTION,
    .snapshotExecutionRequest =
      {
        .evaluatorID = evaluatorID,
        .instancePath = instancePath ? instancePath.enginePatchIndexPath : diamond::engine::emptyPatchIndexPath(),
        .loopIndex = loopIndex,
        .fullLoopPorts = NSSetReader<folly::F14FastSet<engine::PortID>>(
          fullLoopPorts, [](NSNumber *n) { return [n deIdentifierValue]; }),
      },
  };

  [self _processRequest:rendererRequest
        responseHandler:{
                          completion,
                          NO // callOnRendererQueue = NO, which means this can be processed on the background
  }];
}

- (void)stopObservingExecution
{
  const engine::WireRendererRequest rendererRequest {
    .requestType = engine::WireRendererRequestType::STOP_OBSERVING_EXECUTION,
  };
  [self _processRequest:rendererRequest responseHandler:{}];
}

- (void)disconnect
{
  _channel->disconnect();

  auto __weak weakSelf = self;
  if (_engineCallbackQueue == nullptr) {
    DEReportMustFix(@"Attempted to use null _engineCallbackQueue.");
    return;
  }
  _engineCallbackQueue->async([weakSelf] {
    // These callbacks are never going to get called. Clean them up to break any retain cycles
    if (auto strongSelf = weakSelf) {
      strongSelf->_hasDisconnected = YES;
      strongSelf->_requestIDToCallback.clear();
    }
  });
}

@end
