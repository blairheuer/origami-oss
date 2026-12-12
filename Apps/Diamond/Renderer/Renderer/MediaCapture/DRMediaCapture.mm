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

#import "DRMediaCapture.h"

#import <AVFoundation/AVFoundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchIndexPathModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>
#import <diamond/MediaCore/DRPixelBuffer.h>
#import <diamond/MediaCore/VideoBuffImage.h>
#import <diamond/core/didentifier.h>
#import <diamond/foundation/media_capture.h>
#import <diamond/foundation/resource_file.h>
#import <diamond/MediaCore/BufferPool.h>

#import "DRCaptureSession.h"
#import "DRMediaAuthorizationManager.h"
#import "DRMediaCaptureRecorder.h"
#import "DRMediaCaptureRecorderDelegate.h"

@interface DRMediaCapture () <DRMediaCaptureRecorderDelegate, DRCaptureSessionDelegate>

@end

struct DRMediaCaptureBackgroundQueueState {
  NSMutableDictionary<DEPatchIndexPathModel *, DRMediaCaptureRecorder *> *recorders;
};

@implementation DRMediaCapture {
  dispatch_queue_t _consistencyQueue;

  DRMediaCaptureBackgroundQueueState _stateForConsistencyQueue;
  DRCaptureSession *_captureSession;

  CIContext *_ciContext;

  std::unique_ptr<diamond::media::VideoBuffImage> _frontStreamImage;
  std::unique_ptr<diamond::media::VideoBuffImage> _backStreamImage;

  DRMediaAuthorizationManager *_authorizationManager;

  BOOL _hasBeenShutDown;

  NSHashTable<AVCaptureDevice *> *_registeredDevices;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _consistencyQueue = dispatch_queue_create("com.facebook.origami.mediaCapture", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_consistencyQueue);

  _registeredDevices = [NSHashTable weakObjectsHashTable];

  _stateForConsistencyQueue.recorders = [NSMutableDictionary new];

  _captureSession = [[DRCaptureSession alloc] initWithSampleBufferQueue:_consistencyQueue];
  _captureSession.delegate = self;

  _ciContext = [CIContext contextWithOptions:nil];

  _frontStreamImage = std::make_unique<diamond::media::VideoBuffImage>(_ciContext);
  _backStreamImage = std::make_unique<diamond::media::VideoBuffImage>(_ciContext);

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_captureDeviceConnected:)
                                               name:AVCaptureDeviceWasConnectedNotification
                                             object:nil];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_captureDeviceDisconnected:)
                                               name:AVCaptureDeviceWasDisconnectedNotification
                                             object:nil];

  // Add KVO for suspended property of AVCaptureDevice on Mac.
#if !TARGET_OS_IPHONE
  NSArray<AVCaptureDeviceType> *deviceTypes = @[
    AVCaptureDeviceTypeBuiltInMicrophone,
    AVCaptureDeviceTypeBuiltInWideAngleCamera,
  ];
  if (@available(macOS 13, *)) {
    deviceTypes = [deviceTypes arrayByAddingObject:AVCaptureDeviceTypeDeskViewCamera];
  }

  if (DEPreferences.enableExternalCamera) {
    deviceTypes = [deviceTypes arrayByAddingObject:AVCaptureDeviceTypeExternalUnknown];
  }

  AVCaptureDeviceDiscoverySession *discoverySession =
    [AVCaptureDeviceDiscoverySession discoverySessionWithDeviceTypes:deviceTypes
                                                           mediaType:nil
                                                            position:AVCaptureDevicePositionUnspecified];

  for (AVCaptureDevice *device in discoverySession.devices) {
    if ([self _shouldMonitorDevice:device]) {
      [self _registerDevice:device];
    }
  }
#endif

  _authorizationManager = [DRMediaAuthorizationManager new];

  return self;
}

- (void)shutdown
{
  if (!_hasBeenShutDown) {
    _hasBeenShutDown = YES;

    // This shutdown method allows us to retain self to keep it alive during
    // the shutdown. Otherwise, the capture session's shutdown would either
    // block the main thread or be done in the background and crash if we
    // are released on the main thread.
    dispatch_async(_consistencyQueue, ^{
      [self->_captureSession shutdown];

      // Remove KVO for suspended property of AVCaptureDevice on Mac.
#if !TARGET_OS_IPHONE
      NSArray<AVCaptureDevice *> *devices = self->_registeredDevices.allObjects;
      for (AVCaptureDevice *device in devices) {
        [self _unregisterDevice:device];
      }
#endif

      self->_frontStreamImage->clear();
      self->_backStreamImage->clear();
    });
  }
}

- (void)dealloc
{
  if (!_hasBeenShutDown) {
    DEReportMustFix(@"Shutdown must be called on a media capture before it is released");
  }
}

#pragma mark - Props

- (CIImage *)lastCoreImageFromStreamID:(DRIdentifier)streamID
{
  if (diamond::engine::cameraVideoStreamFrontCameraID == streamID) {
    return [self lastCoreImageFromCameraType:diamond::engine::CameraType::FrontFacing];
  } else if (diamond::engine::cameraVideoStreamRearCameraID == streamID) {
    return [self lastCoreImageFromCameraType:diamond::engine::CameraType::RearFacing];
  }
  return nil;
}

- (std::shared_ptr<diamond::media::DRPixelBuffer>)lastPixelBufferFromStreamID:(DRIdentifier)streamID
{
  if (diamond::engine::cameraVideoStreamFrontCameraID == streamID) {
    return [self lastPixelBufferFromCameraType:diamond::engine::CameraType::FrontFacing];
  } else if (diamond::engine::cameraVideoStreamRearCameraID == streamID) {
    return [self lastPixelBufferFromCameraType:diamond::engine::CameraType::RearFacing];
  }
  return nullptr;
}

- (CGImageRef)lastImageFromCameraType:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return _frontStreamImage->CGImage();
    case diamond::engine::CameraType::RearFacing:
      return _backStreamImage->CGImage();
    case diamond::engine::CameraType::None:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::CameraType, cameraType);
  }
}

- (CIImage *)lastCoreImageFromCameraType:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return _frontStreamImage->coreImage();
    case diamond::engine::CameraType::RearFacing:
      return _backStreamImage->coreImage();
    case diamond::engine::CameraType::None:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::CameraType, cameraType);
  }
}

- (std::shared_ptr<diamond::media::DRPixelBuffer>)lastPixelBufferFromCameraType:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return _frontStreamImage->pixelBuffer();
    case diamond::engine::CameraType::RearFacing:
      return _backStreamImage->pixelBuffer();
    case diamond::engine::CameraType::None:
      return nullptr;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::CameraType, cameraType);
  }
}

- (CGSize)videoSizeFromCamera:(diamond::engine::CameraType)cameraType
{
  return [_captureSession videoSizeFromCamera:cameraType];
}

- (void)updateWithMediaCaptures:(diamond::engine::MediaCaptures)mediaCaptures
{
  // First, process the layer snapshot requests first while on the main thread
  for (const auto &settings : mediaCaptures.settings) {
    if (settings.recorderType == diamond::engine::RecorderType::SCREEN) {
      [self.delegate mediaCapture:self
        prepareSnapshotForLayerPath:settings.layerPath
                       recorderPath:settings.recorderPath
                  captureRequestNum:settings.captureImageRequestNum];
    }
  }

  // If there's a camera swap. We show the last image from the previous camera a few frames until we start getting new frames from the device.
  const auto cameraSwap = [_captureSession cameraSwap:mediaCaptures];
  switch (cameraSwap) {
    case diamond::engine::CameraType::FrontFacing:
      _frontStreamImage->swapImage(*_backStreamImage);
      break;
    case diamond::engine::CameraType::RearFacing:
      _backStreamImage->swapImage(*_frontStreamImage);
      break;
    case diamond::engine::CameraType::None:
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::CameraType, cameraSwap);
      break;
  }

  dispatch_async(_consistencyQueue, ^{
    [self _updateWithMediaCaptures:mediaCaptures];
  });
}

static DEPatchIndexPathModel *recorderKey(const diamond::engine::CaptureSettings &settings)
{
  return [DEPatchIndexPathModel modelWithEnginePatchIndexPath:settings.recorderPath];
}

- (void)_updateWithMediaCaptures:(diamond::engine::MediaCaptures)mediaCaptures
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Bail early if there is nothing related to media capture.
  if (!_stateForConsistencyQueue.recorders.count && mediaCaptures.settings.empty()) {
    return;
  }

  BOOL hasNewFrontCamera = NO;
  BOOL hasNewRearCamera = NO;

  // Make sure that we have a recorder for each recording patch and determine which have gone away.
  NSMutableSet<DEPatchIndexPathModel *> *unreferencedRecorderKeys =
    [NSMutableSet setWithArray:_stateForConsistencyQueue.recorders.allKeys];
  for (const auto &settings : mediaCaptures.settings) {
    DEPatchIndexPathModel *key = recorderKey(settings);

    DRMediaCaptureRecorder *recorder = _stateForConsistencyQueue.recorders[key];
    if (recorder) {
      [unreferencedRecorderKeys removeObject:key];
    } else if (settings.recorderType == diamond::engine::RecorderType::CAMERA ||
               settings.recorderType == diamond::engine::RecorderType::MICROPHONE) {
      recorder = [[DRMediaCaptureRecorder alloc] initWithSettings:settings consistencyQueue:_consistencyQueue];
      recorder.delegate = self;
      _stateForConsistencyQueue.recorders[key] = recorder;
    } else if (settings.recorderType == diamond::engine::RecorderType::SCREEN) {
      // Already processed on the main thread
      continue;
    } else {
      DRMediaCaptureLog(@"Media Capture: Unknown recorderType %hhu. Unable to configure media capture.",
                        settings.recorderType);
      continue;
    }

    // Updates the basic information in the recorder that is needed to determine settings for the overall
    // capture session. Later, once the overall settings have been updated and recorders have been properly
    // enabled/disabled, we will update the recorders with any capture requests.
    BOOL cameraChanged = [recorder updateConfigWithSettings:settings];
    if (cameraChanged) {
      if (recorder.cameraType == diamond::engine::CameraType::FrontFacing) {
        hasNewFrontCamera = YES;
      } else if (recorder.cameraType == diamond::engine::CameraType::RearFacing) {
        hasNewRearCamera = YES;
      }
    }
  }

  // Stop and remove any previous recorders which no longer exist (likely were deleted).
  for (DEPatchIndexPathModel *key : unreferencedRecorderKeys) {
    DRMediaCaptureRecorder *recorder = _stateForConsistencyQueue.recorders[key];
    recorder.enabled = NO;
    [_stateForConsistencyQueue.recorders removeObjectForKey:key];
  }

  // We will use the highest requested quality.
  diamond::engine::CameraQuality desiredCameraQuality = diamond::engine::CameraQuality::Low;

  // We need to sort the recorders based on preference, so that we can choose a candidate recorder with which
  // configure the overall capture session. We should prefer cameras over microphones, since microphones can
  // work with any camera's settings. We then arbitrarily prefer front-facing cameras to rear-facing.
  NSMutableArray *frontFacingCameras;
  NSMutableArray *rearFacingCameras;
  NSMutableArray *microphones;
#define DRMediaCaptureAddRecorderToArray(array, recorder)                                                              \
  if (array) {                                                                                                         \
    [array addObject:recorder];                                                                                        \
  } else {                                                                                                             \
    array = [NSMutableArray arrayWithObject:recorder];                                                                 \
  }
  for (id key : _stateForConsistencyQueue.recorders) {
    DRMediaCaptureRecorder *recorder = _stateForConsistencyQueue.recorders[key];
    if (!recorder.wantsToBeEnabled) {
      // Ignore recorders that do not want to be enabled.
    } else if (recorder.type == diamond::engine::RecorderType::CAMERA) {
      if (recorder.cameraType == diamond::engine::CameraType::FrontFacing) {
        DRMediaCaptureAddRecorderToArray(frontFacingCameras, recorder);
      } else if (recorder.cameraType == diamond::engine::CameraType::RearFacing) {
        DRMediaCaptureAddRecorderToArray(rearFacingCameras, recorder);
      }
      desiredCameraQuality = MAX(desiredCameraQuality, recorder.quality);
    } else if (recorder.type == diamond::engine::RecorderType::MICROPHONE) {
      DRMediaCaptureAddRecorderToArray(microphones, recorder);
    }
  }
  DRMediaCaptureRecorder *recorder;
  if (hasNewFrontCamera && frontFacingCameras.count) {
    recorder = frontFacingCameras.firstObject;
  } else if (hasNewRearCamera && rearFacingCameras.count) {
    recorder = rearFacingCameras.firstObject;
  } else {
    recorder = frontFacingCameras.firstObject ?: rearFacingCameras.firstObject ?: microphones.firstObject;
  }

  // Since we can only capture from one video input at a time, we use the first recorder we found to set the desired
  // setup for the overall capture session. Other recorders that need other inputs will not be enabled. If there are
  // no recorders at this point, we will disable the entire capture session.
  BOOL desiredVideoEnabled;
  BOOL desiredAudioEnabled;
  if (recorder && recorder.type == diamond::engine::RecorderType::CAMERA) {
    desiredVideoEnabled = YES;
    desiredAudioEnabled = YES;
  } else if (recorder && recorder.type == diamond::engine::RecorderType::MICROPHONE) {
    desiredVideoEnabled = NO;
    desiredAudioEnabled = YES;
  } else {
    recorder = nil;
    desiredVideoEnabled = NO;
    desiredAudioEnabled = NO;
  }

  // Confirm we have permissions, turning off desired state if currently unavailable.
  [self _confirmPermissionsForVideo:&desiredVideoEnabled andAudio:&desiredAudioEnabled];

  // Update capture session configuration to desired video/audio/camera.
  [_captureSession updateSessionWithMediaCaptures:mediaCaptures];

  // Update recorder enabled state based on current configuration.
  [self _updateRecordersEnabled];

  // Finally, update the recorders so that they will perform any captures requested with the capture
  // session changes in effect.
  for (const auto &settings : mediaCaptures.settings) {
    DEPatchIndexPathModel *key = recorderKey(settings);
    DRMediaCaptureRecorder *currentRecorder = _stateForConsistencyQueue.recorders[key];
    [currentRecorder updateCapturesWithSettings:settings mediaCapture:self];
  }
}

- (void)_confirmPermissionsForVideo:(BOOL *)desiredVideoEnabled andAudio:(BOOL *)desiredAudioEnabled
{
  if (desiredVideoEnabled && *desiredVideoEnabled) {
    DRMediaAuthorizationStatus videoStatus = [_authorizationManager authorizationStatusForDevice:DRMediaDeviceCamera];
    if (videoStatus == DRMediaAuthorizationStatusUndetermined) {
      [_authorizationManager requestAccessForDevice:DRMediaDeviceCamera];
    }
    *desiredVideoEnabled = [_authorizationManager deviceIsAuthorized:DRMediaDeviceCamera];
  }

  if (desiredAudioEnabled && *desiredAudioEnabled) {
    DRMediaAuthorizationStatus audioStatus =
      [_authorizationManager authorizationStatusForDevice:DRMediaDeviceMicrophone];
    if (audioStatus == DRMediaAuthorizationStatusUndetermined) {
      [_authorizationManager requestAccessForDevice:DRMediaDeviceMicrophone];
    }
    *desiredAudioEnabled = [_authorizationManager deviceIsAuthorized:DRMediaDeviceMicrophone];
  }
}

- (BOOL)_isRecording
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  __block BOOL isRecording = NO;
  [_stateForConsistencyQueue.recorders
    enumerateKeysAndObjectsUsingBlock:^(id key, DRMediaCaptureRecorder *recorder, BOOL *stop) {
      if (recorder.recording) {
        isRecording = YES;
        *stop = YES;
      }
    }];
  return isRecording;
}

- (void)_updateRecordersEnabled
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  [_stateForConsistencyQueue.recorders
    enumerateKeysAndObjectsUsingBlock:^(id key, DRMediaCaptureRecorder *recorder, BOOL *stop) {
      recorder.enabled =
        [recorder enabledWhenVideoEnabled:[self->_captureSession videoEnableForCamera:recorder.cameraType]
                             audioEnabled:self->_captureSession.audioEnabled];
    }];
}

- (void)reset
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _reset];
  });
}

- (void)_reset
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  [_stateForConsistencyQueue.recorders
    enumerateKeysAndObjectsUsingBlock:^(id key, DRMediaCaptureRecorder *recorder, BOOL *stop) {
      [recorder reset];
    }];
}

#pragma mark - DRMediaCaptureRecorderDelegate

- (NSURL *)recorder:(DRMediaCaptureRecorder *)recorder fileURLForWritingFileName:(NSString *)fileName
{
  return [self.delegate fileURLForCacheFileName:fileName];
}

- (CGSize)recorderSizeForVideo:(DRMediaCaptureRecorder *)recorder
{
  return [_captureSession videoSizeFromCamera:recorder.cameraType];
}

- (void)recorder:(DRMediaCaptureRecorder *)recorder
  capturedImageData:(NSData *)imageData
          imageSize:(CGSize)imageSize
      forRequestNum:(NSInteger)requestNum
{
  [self.delegate mediaCapture:self
            capturedImageData:imageData
                    imageSize:imageSize
                   resourceID:DIdentifierCreate()
                 recorderPath:recorder.recorderPath
            captureRequestNum:requestNum];
}

- (void)recorder:(DRMediaCaptureRecorder *)recorder captureImageFailedForRequestNum:(NSInteger)requestNum
{
  DRMediaCaptureLog(@"Media Capture: Failed to capture image request number %ld for patch %llu.",
                    (long)requestNum,
                    recorder.recorderPath.legacyPatchID());
}

- (void)recorder:(DRMediaCaptureRecorder *)recorder
  capturedVideoID:(DRIdentifier)videoID
  toCacheFileName:(NSString *)cacheFileName
    forRequestNum:(NSInteger)requestNum
{
  [self.delegate mediaCapture:self
              capturedVideoID:videoID
              toCacheFileName:cacheFileName
                 recorderPath:recorder.recorderPath
            captureRequestNum:requestNum];
}

- (void)recorder:(DRMediaCaptureRecorder *)recorder captureVideoFailedForRequestNum:(NSInteger)requestNum
{
  DRMediaCaptureLog(@"Media Capture: Failed to capture video request number %ld for patch %llu.",
                    (long)requestNum,
                    recorder.recorderPath.legacyPatchID());
}

- (void)recorder:(DRMediaCaptureRecorder *)recorder
  capturedSoundID:(DRIdentifier)soundID
  toCacheFileName:(NSString *)cacheFileName
    forRequestNum:(NSInteger)requestNum
{
  [self.delegate mediaCapture:self
              capturedSoundID:soundID
              toCacheFileName:cacheFileName
                 recorderPath:recorder.recorderPath
            captureRequestNum:requestNum];
}

- (void)recorder:(DRMediaCaptureRecorder *)recorder captureSoundFailedForRequestNum:(NSInteger)requestNum
{
  DRMediaCaptureLog(@"Media Capture: Failed to capture sound request number %ld for patch %llu.",
                    (long)requestNum,
                    recorder.recorderPath.legacyPatchID());
}

- (BOOL)recorder:(DRMediaCaptureRecorder *)recorder
  needsAudioMeteringForRecorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
{
  return [self.delegate mediaCapture:self needsAudioMeteringForRecorderPath:recorderPath];
}

#pragma mark - Notifications

- (BOOL)_shouldMonitorDevice:(AVCaptureDevice *)device
{
#if !TARGET_OS_IPHONE
  if (!DEPreferences.enableExternalCamera && device.deviceType == AVCaptureDeviceTypeExternalUnknown) {
    return NO;
  }
#endif

  // We only care about video/audio devices.
  return [device hasMediaType:AVMediaTypeVideo] || [device hasMediaType:AVMediaTypeAudio];
}

- (void)_captureDeviceConnected:(NSNotification *)n
{
  AVCaptureDevice *device = (AVCaptureDevice *)[n object];
  if (![self _shouldMonitorDevice:device]) {
    return;
  }

  [self _registerDevice:device];

  dispatch_async(_consistencyQueue, ^{
    [self _deviceAvailabilityChanged:device];
  });
}

- (void)_captureDeviceDisconnected:(NSNotification *)n
{
  AVCaptureDevice *device = (AVCaptureDevice *)[n object];
  if (![self _shouldMonitorDevice:device]) {
    return;
  }

  [self _unregisterDevice:device];

  dispatch_async(_consistencyQueue, ^{
    [self _deviceAvailabilityChanged:device];
  });
}

- (void)_registerDevice:(AVCaptureDevice *)device
{
  if (_hasBeenShutDown) {
    return; // No more registrations
  }

#if !TARGET_OS_IPHONE
  if ([_registeredDevices doesContain:device]) {
    DEReportMustFix(@"DRMediaCapture was told about connected device that we already considered connected: %@", device);
    return;
  }

  [_registeredDevices addObject:device];

  // When suspended property changes on AVCaptureDevice on Mac, we need to check if we need to
  // start or stop using the specified device.
  [device addObserver:self forKeyPath:NSStringFromSelector(@selector(suspended)) options:0 context:NULL];
#endif
}

- (void)_unregisterDevice:(AVCaptureDevice *)device
{
#if !TARGET_OS_IPHONE
  // Check that this device was already registered. If we try to remove an
  // observer on a device that we did not add an observer for, things crash.
  if (![_registeredDevices containsObject:device]) {
    DEReportMustFix(
      @"DRMediaCapture was told about disconnected device that we had not registered as connected before: %@", device);
    return;
  }

  [_registeredDevices removeObject:device];

  [device removeObserver:self forKeyPath:NSStringFromSelector(@selector(suspended)) context:NULL];
#endif
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSString *, id> *)change
                       context:(void *)context
{
#if !TARGET_OS_IPHONE
  if ([object isKindOfClass:[AVCaptureDevice class]]) {
    if ([keyPath isEqualToString:NSStringFromSelector(@selector(suspended))]) {
      dispatch_async(_consistencyQueue, ^{
        [self _deviceAvailabilityChanged:(AVCaptureDevice *)object];
      });
    }
  }
#endif
}

- (void)_deviceAvailabilityChanged:(AVCaptureDevice *)device
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  if (![self _isRecording]) {
    [_captureSession updateSessionWithDeviceAvailability:device];
  }
}

#pragma mark - DRCaptureSessionDelegate

- (void)videoSampleBuffer:(CMSampleBufferRef)sampleBuffer
               fromOutput:(AVCaptureVideoDataOutput *)output
                   camera:(diamond::engine::CameraType)camera
               connection:(AVCaptureConnection *)connection
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  // Grab image for streams
  [self _captureStreamImageFromSampleBuffer:sampleBuffer camera:camera];

  // Forward to any recorders that want video data
  [_stateForConsistencyQueue.recorders
    enumerateKeysAndObjectsUsingBlock:^(id key, DRMediaCaptureRecorder *recorder, BOOL *stop) {
      if (recorder.wantsVideoData) {
        [recorder captureOutput:output didOutputSampleBuffer:sampleBuffer fromConnection:connection];
      }
    }];
}

- (void)audioSampleBuffer:(CMSampleBufferRef)sampleBuffer
               fromOutput:(AVCaptureAudioDataOutput *)output
               connection:(AVCaptureConnection *)connection
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  // Forward to any recorders that want audio data
  [_stateForConsistencyQueue.recorders
    enumerateKeysAndObjectsUsingBlock:^(id key, DRMediaCaptureRecorder *recorder, BOOL *stop) {
      if (recorder.wantsAudioData) {
        [recorder captureOutput:output didOutputSampleBuffer:sampleBuffer fromConnection:connection];
      }

      [self.delegate mediaCapture:self
          updateAudioMeteringInfo:recorder.audioMeteringInfo
                     recorderPath:recorder.recorderPath];

      [self.delegate mediaCapture:self
         updateAudioStreamingInfo:recorder.audioStreamingInfo
                     recorderPath:recorder.recorderPath];
    }];
}

- (void)_captureStreamImageFromSampleBuffer:(CMSampleBufferRef)sampleBuffer camera:(diamond::engine::CameraType)camera
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  static NSInteger frame = 1;
  bool needsMirroring = false;

  // Mirroring doesn't work on the connection on Mac, so we do it here on the raw image.
#if !TARGET_OS_IPHONE
  needsMirroring = true;
#endif

  if (camera == diamond::engine::CameraType::FrontFacing) {
    _frontStreamImage->updatePixelBuffer(sampleBuffer, needsMirroring, frame, camera);
  } else if (camera == diamond::engine::CameraType::RearFacing) {
    _backStreamImage->updatePixelBuffer(sampleBuffer, false, frame, camera);
  }

  frame++;
}

@end
