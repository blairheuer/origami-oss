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

#import "DRCaptureSession.h"

#include <unordered_set>

#if TARGET_OS_IPHONE
#import <AVFoundation/AVAudioEngine.h>
#import <CoreMedia/CoreMedia.h>
#import <UIKit/UIKit.h>
#endif

#if TARGET_OS_OSX
#import <AVFoundation/AVAudioEngine.h>
#import <CoreMedia/CoreMedia.h>
#endif

#import <mach/mach_time.h>

#import <AudioToolbox/AudioToolbox.h>

#import <Common/DCameraConstants.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DRMediaCapture.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <diamond/utils/hash.h>

// Turn on if you want to test the old capture session on recent phones.
#define DR_CAPTURE_FORCE_LEGACY_SESSION 0

NS_ASSUME_NONNULL_BEGIN

@interface DRCaptureSession () <AVCaptureVideoDataOutputSampleBufferDelegate,
                                AVCaptureAudioDataOutputSampleBufferDelegate>
@end

@implementation DRCaptureSession {
  AVCaptureMultiCamSession *_multiCamSession API_UNAVAILABLE(macos);
  AVCaptureSession *_captureSession;
  BOOL _audioEnabled;
  BOOL _audioDeviceNeedsUpdate;
  BOOL _cameraHasBeenChanged;

  std::optional<diamond::engine::CameraQuality> _frontCameraQuality;
  std::optional<diamond::engine::CameraQuality> _rearCameraQuality;

  AVCaptureDeviceInput *_audioInput;
  AVCaptureAudioDataOutput *_audioOutput;

  AVCaptureDeviceInput *_frontCameraDeviceInput;
  AVCaptureVideoDataOutput *_frontCameraVideoOutput;

  AVCaptureDeviceInput *_rearCameraDeviceInput;
  AVCaptureVideoDataOutput *_rearCameraVideoOutput;

  CGSize _frontCameraVideoSize;
  CGSize _rearCameraVideoSize;

  dispatch_queue_t _consistencyQueue;

  std::optional<DRIdentifier> _errorStream;
  BOOL _wantsMultiCam;

  // Voice Processing I/O Audio Unit for echo cancellation (used on both iOS and macOS)
  // This provides AEC by knowing what's being played (output) and captured (input).
  AudioComponentInstance _voiceProcessingIOUnit;
  CMAudioFormatDescriptionRef _audioUnitFormatDescription;
  AudioStreamBasicDescription _audioUnitASBD;
  CMSampleTimingInfo _lastAudioSampleTiming;
  BOOL _voiceProcessingActive;
}

- (instancetype)initWithSampleBufferQueue:(dispatch_queue_t)sampleBufferQueue
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _frontCameraQuality = std::nullopt;
  _rearCameraQuality = std::nullopt;

  _audioEnabled = NO;
  _errorStream = std::nullopt;
  _wantsMultiCam = NO;
  _audioDeviceNeedsUpdate = NO;
  _cameraHasBeenChanged = NO;

  _frontCameraVideoSize = [self _defaultVideoSize];
  _rearCameraVideoSize = _frontCameraVideoSize;

  _consistencyQueue = sampleBufferQueue;

  return self;
}

static BOOL prefersMultiCamSession()
{
#if TARGET_OS_IPHONE && !DR_CAPTURE_FORCE_LEGACY_SESSION
  return [AVCaptureMultiCamSession isMultiCamSupported];
#endif
  return NO;
}

static BOOL supportsMultiCamera()
{
#if TARGET_OS_IPHONE
  return prefersMultiCamSession();
#endif
  // on macOS we'll always support multicam.
  return YES;
}

- (__kindof AVCaptureSession *)_currentSession
{
#if TARGET_OS_IPHONE
  if (prefersMultiCamSession()) {
    return _multiCamSession;
  }
#endif
  return _captureSession;
}

- (void)_initializeCurrentSession
{
#if TARGET_OS_IPHONE
  if (prefersMultiCamSession()) {
    _multiCamSession = [AVCaptureMultiCamSession new];
    return;
  }
#endif
  _captureSession = [AVCaptureSession new];
}

// Devices can only be suspended on OS X (iOS does not expose this property), so treat all
// devices as active on iOS if connected and also check isSuspended on OS X.
NS_INLINE BOOL DRMediaCaptureDeviceActive(AVCaptureDevice *device)
{
#if TARGET_OS_IPHONE
  return device.isConnected;
#else
  return device.isConnected && !device.isSuspended;
#endif
}

- (diamond::engine::CameraType)cameraSwap:(diamond::engine::MediaCaptures)mediaCaptures
{
  BOOL needsFrontCamera = NO;
  BOOL needsRearCamera = NO;

  for (const auto &settings : mediaCaptures.settings) {
    switch (settings.recorderType) {
      case diamond::engine::RecorderType::CAMERA:
        if (settings.cameraType == diamond::engine::CameraType::FrontFacing) {
          needsFrontCamera = YES;
        } else if (settings.cameraType == diamond::engine::CameraType::RearFacing) {
          needsRearCamera = YES;
        }
        break;
      case diamond::engine::RecorderType::MICROPHONE:
      case diamond::engine::RecorderType::INVALID:
      case diamond::engine::RecorderType::SCREEN:
      default:
        break;
    }
  }

  // Swap From Rear to Front
  if (!_frontCameraQuality.has_value() && needsFrontCamera && !needsRearCamera && _rearCameraQuality.has_value()) {
    return diamond::engine::CameraType::FrontFacing;
  }

  // Swap From Front to Rear
  if (!_rearCameraQuality.has_value() && needsRearCamera && !needsFrontCamera && _frontCameraQuality.has_value()) {
    return diamond::engine::CameraType::RearFacing;
  }

  return diamond::engine::CameraType::None;
}

- (void)updateSessionWithMediaCaptures:(diamond::engine::MediaCaptures)mediaCaptures
{
  BOOL videoCaptureEnabled = NO;
  BOOL audioCaptureEnabled = NO;

  std::optional<diamond::engine::CameraQuality> frontCameraQuality = std::nullopt;
  std::optional<diamond::engine::CameraQuality> rearCameraQuality = std::nullopt;

  auto updateCameraQuality = [](std::optional<diamond::engine::CameraQuality> op,
                                diamond::engine::CameraQuality q) -> diamond::engine::CameraQuality {
    if (op.has_value()) {
      return std::max(op.value(), q);
    }
    return q;
  };

  for (const auto &settings : mediaCaptures.settings) {
    switch (settings.recorderType) {
      case diamond::engine::RecorderType::CAMERA:
        videoCaptureEnabled = YES;
        audioCaptureEnabled = YES;

        if (settings.cameraType == diamond::engine::CameraType::FrontFacing) {
          frontCameraQuality = updateCameraQuality(frontCameraQuality, settings.quality);
        } else if (settings.cameraType == diamond::engine::CameraType::RearFacing) {
          rearCameraQuality = updateCameraQuality(rearCameraQuality, settings.quality);
        }
        break;
      case diamond::engine::RecorderType::MICROPHONE:
        audioCaptureEnabled = YES;
        break;
      case diamond::engine::RecorderType::INVALID:
      case diamond::engine::RecorderType::SCREEN:
      default:
        break;
    }
  }

  BOOL shouldHaveCaptureSession = videoCaptureEnabled || audioCaptureEnabled;

  if (!shouldHaveCaptureSession && !self._currentSession) {
    // We don't want a capture session and we don't have a capture session, so we are good to go!
    return;
  }

  _wantsMultiCam = (frontCameraQuality.has_value() && rearCameraQuality.has_value());

  // We need to disable one of the cameras if multicamera support is not available.
  if (_wantsMultiCam && !supportsMultiCamera()) {
    DRMediaCaptureLog(
      @"Media Capture: Trying to configure multiple cameras in a system/device that does not support it. Disabling the rear camera.");
    rearCameraQuality = std::nullopt;
  }

  if ((frontCameraQuality == _frontCameraQuality ||
       ![self _preferredVideoDeviceWithCameraType:diamond::engine::CameraType::FrontFacing]) &&
      (rearCameraQuality == _rearCameraQuality ||
       ![self _preferredVideoDeviceWithCameraType:diamond::engine::CameraType::RearFacing]) &&
      _audioEnabled == audioCaptureEnabled && !_audioDeviceNeedsUpdate && !_cameraHasBeenChanged) {
    return;
  }

  if (_cameraHasBeenChanged) {
    _frontCameraQuality = std::nullopt;
    _rearCameraQuality = std::nullopt;
    _cameraHasBeenChanged = NO;
  }

  BOOL needsToStartCaptureSession = NO;
  if (!self._currentSession && shouldHaveCaptureSession) {
    [self _initializeCurrentSession];
    needsToStartCaptureSession = YES;
  }

  [self._currentSession beginConfiguration];

  [self _configureFrontCamera:frontCameraQuality onSession:self._currentSession];

  [self _configureRearCamera:rearCameraQuality onSession:self._currentSession];

  [self _enableAudio:audioCaptureEnabled onSession:self._currentSession];

  [self._currentSession commitConfiguration];

  // At this point we tried to set the values respecting the user settings
  // However the system might not be able to handle that configuration
  // so we need to check the system cost and make adjustments if needed.
  [self updateSessionConfigurationIfNeeded];

  // If this was disabling everything, then remove the capture session, too.
  if (!shouldHaveCaptureSession) {
    [self shutdown];
    _rearCameraVideoSize = _frontCameraVideoSize = [self _defaultVideoSize];
  } else {
    if (needsToStartCaptureSession) {
      [self _addObservers];
      [self _startRunning];
    } else {
      [self _enableHaptics];
    }
  }
}

static NSString *AVPresetFromCameraQuality(diamond::engine::CameraQuality cameraQuality)
{
  switch (cameraQuality) {
    case diamond::engine::CameraQuality::Low:
      return AVCaptureSessionPresetLow;
    case diamond::engine::CameraQuality::Medium:
      return AVCaptureSessionPresetMedium;
    case diamond::engine::CameraQuality::High:
      return AVCaptureSessionPresetHigh;
    case diamond::engine::CameraQuality::Full:
    default:
      return AVCaptureSessionPresetPhoto;
  }
}

static NSComparisonResult compareCMVideoDimensions(const CMVideoDimensions &d1, const CMVideoDimensions &d2)
{
  if (d1.width == d2.width && d1.height == d2.height) {
    return NSOrderedSame;
  } else if ((d1.width + d1.height) < (d2.width + d2.height)) {
    return NSOrderedAscending;
  } else {
    return NSOrderedDescending;
  }
}

static BOOL isFormatSupportedDirectly(AVCaptureDeviceFormat *format)
{
  const auto pxFmt = CMFormatDescriptionGetMediaSubType(format.formatDescription);

  return (pxFmt == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange ||
          pxFmt == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange || pxFmt == kCVPixelFormatType_422YpCbCr8 ||
          pxFmt == kCVPixelFormatType_422YpCbCr8 || pxFmt == kCVPixelFormatType_32BGRA);
}

static AVCaptureDeviceFormat *_Nullable formatFromQuality(AVCaptureDevice *device,
                                                          diamond::engine::CameraQuality cameraQuality)
{
  NSMutableArray<AVCaptureDeviceFormat *> *tmpFormats = [NSMutableArray new];
  std::unordered_set<size_t> hashedDimensions;

  // Lambda to get a hash from dimensions, so we can use it in the set.
  auto hashFn = [](const CMVideoDimensions &dimensions) {
    size_t seed = 0;
    diamond::hash_combine(seed, dimensions.width);
    diamond::hash_combine(seed, dimensions.height);
    return seed;
  };

  auto bestPixelFormat = [](const FourCharCode p) -> bool {
    return (p == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange ||
            p == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange);
  };

  auto secondBestPixelFormat = [](const FourCharCode p) -> bool {
    return (p == kCVPixelFormatType_422YpCbCr8 || p == kCVPixelFormatType_422YpCbCr8);
  };

  auto failSafePixelFormat = [](const FourCharCode p) -> bool { return (p == kCVPixelFormatType_32BGRA); };

  std::function<bool(const FourCharCode)> filterBestAvailablePixelFormat;
  bool secondFormatUsed = false;

  // First we try to figure out if the camera has any configuration that matches better the format we want, to avoid too much conversion on the Pixel buffers.
  for (AVCaptureDeviceFormat *fmt in device.formats) {
#if TARGET_OS_IPHONE
    if (!fmt.multiCamSupported) {
      continue;
    }
#endif
    const auto pixelFormat = CMFormatDescriptionGetMediaSubType(fmt.formatDescription);
    // It doesn't get better than this, so as soon as we confirm the camera supports our preferred format, we exit the loop.
    if (bestPixelFormat(pixelFormat)) {
      filterBestAvailablePixelFormat = bestPixelFormat;
      break;
    } else if (secondBestPixelFormat(pixelFormat) && !secondFormatUsed) {
      filterBestAvailablePixelFormat = secondBestPixelFormat;
      secondFormatUsed = true;
    } else if (!secondFormatUsed) {
      filterBestAvailablePixelFormat = failSafePixelFormat;
    }
  }

  // First we get all the unique sizes that are in the formats that matched the best available pixel format.
  for (AVCaptureDeviceFormat *fmt in device.formats) {
    const auto pixelFormat = CMFormatDescriptionGetMediaSubType(fmt.formatDescription);
#if TARGET_OS_IPHONE
    if (!fmt.multiCamSupported) {
      continue;
    }
#endif
    if (!filterBestAvailablePixelFormat(pixelFormat)) {
      continue;
    }

    const auto dimensions = CMVideoFormatDescriptionGetDimensions(fmt.formatDescription);
    const size_t seed = hashFn(dimensions);
    if (hashedDimensions.count(seed) == 0) {
      hashedDimensions.insert(seed);
      [tmpFormats addObject:fmt];
    }
  }

  // Then we sort them by size.
  NSArray<AVCaptureDeviceFormat *> *formats =
    [tmpFormats sortedArrayUsingComparator:^NSComparisonResult(AVCaptureDeviceFormat *_Nonnull obj1,
                                                               AVCaptureDeviceFormat *_Nonnull obj2) {
      const auto d1 = CMVideoFormatDescriptionGetDimensions(obj1.formatDescription);
      const auto d2 = CMVideoFormatDescriptionGetDimensions(obj2.formatDescription);
      return compareCMVideoDimensions(d1, d2);
    }];

  if (formats.count <= 1) {
    return formats.firstObject;
  }

  // Finally divide the whole array in the number of Quality options
  // and pick the one corresponding to that index.
  const NSInteger size = formats.count;
  const NSInteger length = size - 1;
  const NSInteger factor = static_cast<NSInteger>(diamond::engine::CameraQuality::MAX);

  const NSInteger index = round(length / factor * static_cast<NSInteger>(cameraQuality));
  return formats[index];
}

static CMTime closestAvailableFrameRateFromTarget(AVCaptureDeviceFormat *format, Float64 targetFrameRate)
{
  static const Float64 tolerance =
    -0.01; // As there are some fractional frame rates that could be very close to 30fps we allow this tolerance.
  for (AVFrameRateRange *range in format.videoSupportedFrameRateRanges) {
    const Float64 delta = targetFrameRate - range.maxFrameRate;
    if (delta >= tolerance) {
      return range.maxFrameDuration;
    }

    if (range.minFrameRate <= targetFrameRate && range.maxFrameRate >= targetFrameRate) {
      int64_t target = static_cast<int64_t>(targetFrameRate * 100);
      return CMTimeMake(100, target);
    }
  }

  return format.videoSupportedFrameRateRanges.firstObject.maxFrameDuration;
}

- (void)_configureQuality:(diamond::engine::CameraQuality)quality
           forDeviceInput:(AVCaptureDeviceInput *)deviceInput
                onSession:(__kindof AVCaptureSession *)session
{
  if (supportsMultiCamera()) {
    AVCaptureDevice *device = deviceInput.device;
    auto newFormat = formatFromQuality(device, quality);
    NSError *error = nil;
    if ([device lockForConfiguration:&error] && newFormat) {
      [device setActiveFormat:newFormat];

      // In Origami we force the camera to be @ 30fps
      const CMTime defaultFPS = closestAvailableFrameRateFromTarget(newFormat, 30.);
      device.activeVideoMaxFrameDuration = defaultFPS;
      [device unlockForConfiguration];
    } else {
      DEReportWarning(@"Error setting the quality %@ on device", error);
    }
  } else {
    session.sessionPreset = AVPresetFromCameraQuality(quality);
  }
}

- (nullable AVCaptureInputPort *)_addInput:(AVCaptureDeviceInput *)input
                                 forDevice:(AVCaptureDevice *)device
                                 onSession:(__kindof AVCaptureSession *)session
{
  [session addInputWithNoConnections:input];
#if TARGET_OS_IPHONE
  return [input portsWithMediaType:AVMediaTypeVideo
                  sourceDeviceType:device.deviceType
              sourceDevicePosition:device.position]
    .firstObject;
#else
  return input.ports.firstObject;
#endif
}

- (nullable AVCaptureConnection *)_addOutput:(AVCaptureVideoDataOutput *)output
                                   inputPort:(nullable AVCaptureInputPort *)inputPort
                                   forDevice:(AVCaptureDevice *)device
                                   onSession:(__kindof AVCaptureSession *)session
{
  [session addOutputWithNoConnections:output];
  if (!inputPort) {
    return nil;
  }

  AVCaptureConnection *videoConnection = [AVCaptureConnection connectionWithInputPorts:@[ inputPort ] output:output];

  if (![session canAddConnection:videoConnection]) {
    return nil;
  } else {
    [session addConnection:videoConnection];
    return videoConnection;
  }
}

- (void)_configureCamera:(AVCaptureDevice *)videoDevice
                settings:(std::optional<diamond::engine::CameraQuality>)settings
               mirroring:(BOOL)mirroring
               onSession:(__kindof AVCaptureSession *)session
             deviceInput:(inout AVCaptureDeviceInput **)deviceInput
              dataOutput:(inout AVCaptureVideoDataOutput **)dataOutput
{
  // Remove existing video source, since it is changing.
  if (*deviceInput != nil) {
    [session removeInput:*deviceInput];
    *deviceInput = nil;
  }
  if (*dataOutput != nil) {
    [session removeOutput:*dataOutput];
    *dataOutput = nil;
  }

  // If it's not enabled, don't need to do anything else.
  if (!settings.has_value()) {
    return;
  }

  AVCaptureInputPort *videoInputPort = nil;
  CGSize videoSize = CGSizeZero;

  if (!videoDevice) {
    DRMediaCaptureLog(@"Media Capture: No video input available.");
  } else {
    NSError *error;
    *deviceInput = [AVCaptureDeviceInput deviceInputWithDevice:videoDevice error:&error];
    [self _configureQuality:settings.value() forDeviceInput:*deviceInput onSession:session];
    if (error || ![session canAddInput:*deviceInput]) {
      DRMediaCaptureLog(@"Media Capture: Failed to setup video input.");
      *deviceInput = nil;
    } else {
      videoInputPort = [self _addInput:*deviceInput forDevice:videoDevice onSession:session];
      videoSize = [self _updateVideoSizeForVideoInput:*deviceInput];
    }

    *dataOutput = [[AVCaptureVideoDataOutput alloc] init];
    (*dataOutput).alwaysDiscardsLateVideoFrames = NO;

    NSDictionary *pixelBufferAttributes = @{
      (NSString *)kCVPixelBufferWidthKey : @(videoSize.width),
      (NSString *)kCVPixelBufferHeightKey : @(videoSize.height)
    };

    // If the current camera format is not supported by default by our Rendering infra.
    // We need to ask AVFoundation to do some conversion for us.
    if (!isFormatSupportedDirectly((*deviceInput).device.activeFormat)) {
      NSDictionary *pixelBufferConversionDict =
        @{(NSString *)kCVPixelBufferPixelFormatTypeKey : @(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)};

      pixelBufferAttributes = [pixelBufferAttributes dictionaryByAddingDictionary:pixelBufferConversionDict];
    }

    (*dataOutput).videoSettings = pixelBufferAttributes;
    if ([session canAddOutput:*dataOutput]) {
      [*dataOutput setSampleBufferDelegate:self queue:_consistencyQueue];

      AVCaptureConnection *videoConnection = [self _addOutput:*dataOutput
                                                    inputPort:videoInputPort
                                                    forDevice:videoDevice
                                                    onSession:session];

      if (videoConnection) {
        if ([videoConnection isVideoOrientationSupported]) {
          [videoConnection setVideoOrientation:AVCaptureVideoOrientationPortrait];
        }

        if ([videoConnection isVideoMirroringSupported] && mirroring) {
          videoConnection.automaticallyAdjustsVideoMirroring = NO;
          [videoConnection setVideoMirrored:YES];
        }
      } else {
        *dataOutput = nil;
      }
    } else {
      DRMediaCaptureLog(@"Media Capture: Failed to setup video output.");
      *dataOutput = nil;
    }
  }
}

- (void)_configureFrontCamera:(std::optional<diamond::engine::CameraQuality>)settings
                    onSession:(__kindof AVCaptureSession *)session
{
  // If settings have changed or haven't really been configure we must continue
  if ((settings == _frontCameraQuality) &&
      (!settings.has_value() || (_frontCameraDeviceInput != nil && _frontCameraVideoOutput != nil))) {
    return;
  }

  AVCaptureDevice *videoDevice = [self _preferredVideoDeviceWithCameraType:diamond::engine::CameraType::FrontFacing];

  BOOL mirroring = NO;
  // Mirroring works on the phone, but not the Mac, so we do it with the raw image on Mac.
#if TARGET_OS_IPHONE
  mirroring = YES;
#endif

  AVCaptureDeviceInput *deviceInput = _frontCameraDeviceInput;
  AVCaptureVideoDataOutput *dataOutput = _frontCameraVideoOutput;

  [self _configureCamera:videoDevice
                settings:settings
               mirroring:mirroring
               onSession:session
             deviceInput:&deviceInput
              dataOutput:&dataOutput];

  _frontCameraDeviceInput = deviceInput;
  _frontCameraVideoOutput = dataOutput;

  if (_frontCameraDeviceInput == nil || _frontCameraVideoOutput == nil) {
    _frontCameraQuality = std::nullopt;
  } else {
    _frontCameraQuality = settings;
  }
}

- (void)_configureRearCamera:(std::optional<diamond::engine::CameraQuality>)settings
                   onSession:(__kindof AVCaptureSession *)session
{
  // If settings have changed or haven't really been configure we must continue
  if ((settings == _rearCameraQuality) &&
      (!settings.has_value() || (_rearCameraDeviceInput != nil && _rearCameraVideoOutput != nil))) {
    return;
  }

  AVCaptureDevice *videoDevice = [self _preferredVideoDeviceWithCameraType:diamond::engine::CameraType::RearFacing];

  AVCaptureDeviceInput *deviceInput = _rearCameraDeviceInput;
  AVCaptureVideoDataOutput *dataOutput = _rearCameraVideoOutput;

  [self _configureCamera:videoDevice
                settings:settings
               mirroring:NO
               onSession:session
             deviceInput:&deviceInput
              dataOutput:&dataOutput];

  _rearCameraDeviceInput = deviceInput;
  _rearCameraVideoOutput = dataOutput;

  if (_rearCameraDeviceInput == nil || _rearCameraDeviceInput == nil) {
    _rearCameraQuality = std::nullopt;
  } else {
    _rearCameraQuality = settings;
  }
}

- (void)_enableAudio:(BOOL)enable onSession:(__kindof AVCaptureSession *)session
{
  if (_audioEnabled == enable) {
    return;
  }

  _audioEnabled = enable;

  // Remove existing audio source, since it is changing.
  if (_audioInput) {
    [session removeInput:_audioInput];
    _audioInput = nil;
  }
  if (_audioOutput) {
    [session removeOutput:_audioOutput];
    _audioOutput = nil;
  }

  // Stop voice processing audio engine when audio is disabled.
  if (!enable && DEPreferences.enableAudioEchoCancellation) {
    [self _stopVoiceProcessingAudioEngine];
  }

  if (enable) {
    if (DEPreferences.enableAudioEchoCancellation) {
#if TARGET_OS_IPHONE
      // Configure audio session for PlayAndRecord with voice chat mode.
      // This is required for AVAudioEngine voice processing to work properly.
      NSError *audioSessionError = nil;
      AVAudioSession *audioSession = [AVAudioSession sharedInstance];

      // First, try to set up for voice processing. VoiceChat mode enables
      // system-level echo cancellation, noise suppression, and AGC.
      [audioSession setCategory:AVAudioSessionCategoryPlayAndRecord
                           mode:AVAudioSessionModeVoiceChat
                        options:AVAudioSessionCategoryOptionDefaultToSpeaker | AVAudioSessionCategoryOptionMixWithOthers
                          error:&audioSessionError];
      if (audioSessionError) {
        DRMediaCaptureLog(@"Media Capture: Failed to configure audio session: %@", audioSessionError);
      }
      [audioSession setActive:YES error:&audioSessionError];
      if (audioSessionError) {
        DRMediaCaptureLog(@"Media Capture: Failed to activate audio session: %@", audioSessionError);
      }
#endif
      // Use AVAudioEngine with voice processing for echo cancellation.
      // AVCaptureAudioDataOutput captures raw audio and bypasses the voice processing
      // pipeline, so we must use AVAudioEngine for proper AEC.
      [self _startVoiceProcessingAudioEngine];
    } else {
      AVCaptureDevice *audioDevice = [self _preferredAudioDevice];

      NSError *error;
      _audioInput = [AVCaptureDeviceInput deviceInputWithDevice:audioDevice error:&error];
      if (error || ![session canAddInput:_audioInput]) {
        DRMediaCaptureLog(@"Media Capture: Failed to setup audio input.");
      } else {
        [session addInput:_audioInput];
      }

      _audioOutput = [[AVCaptureAudioDataOutput alloc] init];
      if ([session canAddOutput:_audioOutput]) {
        [_audioOutput setSampleBufferDelegate:self queue:_consistencyQueue];
        [session addOutput:_audioOutput];
      }
    }
  }
}

- (void)_startRunning
{
  [self._currentSession startRunning];
  [self _enableHaptics];
}

- (void)_enableHaptics
{
#if TARGET_OS_IPHONE
  NSError *error;
  if (![[AVAudioSession sharedInstance] setAllowHapticsAndSystemSoundsDuringRecording:YES error:&error]) {
    DLogDebug(@"Haptics during audio recording will not work due to error: %@", [error localizedDescription]);
  }
#endif
}

#pragma mark - Notifications

- (void)_addObservers
{
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_sessionRuntimeError:)
                                               name:AVCaptureSessionRuntimeErrorNotification
                                             object:self._currentSession];
#if TARGET_OS_IPHONE
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_sessionWasInterrupted:)
                                               name:AVCaptureSessionWasInterruptedNotification
                                             object:self._currentSession];

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_sessionInterruptionEnded:)
                                               name:AVCaptureSessionInterruptionEndedNotification
                                             object:self._currentSession];
#else
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_cameraChanged:)
                                               name:DFrontCameraHasChangedNotification
                                             object:nil];

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_cameraChanged:)
                                               name:DRearCameraHasChangedNotification
                                             object:nil];
#endif
}

- (void)_cameraChanged:(NSNotification *)notification
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    if (auto strongSelf = weakSelf) {
      strongSelf->_cameraHasBeenChanged = YES;
    }
  });
}

- (void)_sessionRuntimeError:(NSNotification *)notification
{
  NSError *error = notification.userInfo[AVCaptureSessionErrorKey];
#if TARGET_OS_IPHONE
  // If services were reset we try to restart it
  // otherwise we just show a runtime error.
  if (error && error.code == AVErrorMediaServicesWereReset) {
    [self _startRunning];
    return;
  }
  [self _enableHaptics];
#else
  // Devices can be disconnected in macOS and we have a proper handling so ignore this error.
  if (error && error.code == AVErrorDeviceWasDisconnected) {
    return;
  }
#endif

  _errorStream = diamond::engine::cameraVideoStreamRuntimeErrorID;
}

#if TARGET_OS_IPHONE
- (void)_sessionWasInterrupted:(NSNotification *)notification
{
  NSNumber *reason = notification.userInfo[AVCaptureSessionInterruptionReasonKey];
  if (!reason) {
    _errorStream = diamond::engine::cameraVideoStreamRuntimeErrorID;
    return;
  }
  switch (reason.integerValue) {
    case AVCaptureSessionInterruptionReasonAudioDeviceInUseByAnotherClient:
    case AVCaptureSessionInterruptionReasonVideoDeviceInUseByAnotherClient:
      _errorStream = diamond::engine::cameraVideoStreamInUseByOtherClientID;
      break;
    case AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableInBackground:
    case AVCaptureSessionInterruptionReasonVideoDeviceNotAvailableWithMultipleForegroundApps:
      _errorStream = diamond::engine::cameraVideoStreamUnavailableMultipleAppsID;
      break;
    default:
      _errorStream = diamond::engine::cameraVideoStreamRuntimeErrorID;
      break;
  }
}

#endif

- (void)_sessionInterruptionEnded:(NSNotification *)notification API_UNAVAILABLE(macos)
{
  if (![self._currentSession isRunning]) {
    [self _startRunning];
  } else {
    [self _enableHaptics];
  }

  _errorStream = std::nullopt;
}

- (void)updateSessionWithDeviceAvailability:(AVCaptureDevice *)device
{
  if (DRMediaCaptureDeviceActive(device)) { // Device became available.
    // If the newly available device would be the preferred audio device, force audio to update to use it.
    if (_audioEnabled && [device hasMediaType:AVMediaTypeAudio]) {
      AVCaptureDevice *preferredAudioDevice = [self _preferredAudioDevice];
      if (device == preferredAudioDevice) {
        _audioDeviceNeedsUpdate = YES;
      }
    }

#if ORIGAMI_TARGET_STUDIO && TARGET_OS_OSX
    if ([device hasMediaType:AVMediaTypeVideo]) {
      const BOOL needsUpdateFromFrontCamera =
        _frontCameraQuality.has_value() && [device.uniqueID isEqualToString:DEPreferences.viewerFrontCameraDevice];
      const BOOL needsUpdateFromRearCamera =
        _rearCameraQuality.has_value() && [device.uniqueID isEqualToString:DEPreferences.viewerRearCameraDevice];
      _cameraHasBeenChanged = needsUpdateFromRearCamera || needsUpdateFromFrontCamera;
    }
#endif
  } else { // Device became unavailable.
    // If the unavailable device was being used for audio, force audio to update to find new device.
    if (_audioEnabled && [device hasMediaType:AVMediaTypeAudio]) {
      if (device == _audioInput.device) {
        _audioDeviceNeedsUpdate = YES;
      }
    }

    // If the unavailable device was being used for video. Make that camera unavailable.
    if ([device hasMediaType:AVMediaTypeVideo]) {
      if (device == _frontCameraDeviceInput.device) {
        [self._currentSession removeInput:_frontCameraDeviceInput];
        _frontCameraDeviceInput = nil;

        if (_frontCameraVideoOutput != nil) {
          [self._currentSession removeOutput:_frontCameraVideoOutput];
          _frontCameraVideoOutput = nil;
        }
      }

      if (device == _rearCameraDeviceInput.device) {
        [self._currentSession removeInput:_rearCameraDeviceInput];
        _rearCameraDeviceInput = nil;

        if (_rearCameraVideoOutput != nil) {
          [self._currentSession removeOutput:_rearCameraVideoOutput];
          _rearCameraVideoOutput = nil;
        }
      }
    }
  }
}

- (void)shutdown
{
  // Stop voice processing first to ensure audio callbacks complete
  [self _stopVoiceProcessingAudioEngine];

#if TARGET_OS_IPHONE
  [_multiCamSession stopRunning];
  _multiCamSession = nil;
#else
  [_captureSession stopRunning];
  _captureSession = nil;
#endif
}

- (void)dealloc
{
  // Ensure voice processing is stopped before deallocation
  // This prevents the audio callback from accessing deallocated memory
  [self _stopVoiceProcessingAudioEngine];
}

#if ORIGAMI_TARGET_STUDIO && TARGET_OS_OSX

static AVCaptureDevice *_Nullable preferredDeviceFromPreferences(NSString *_Nullable deviceID) API_UNAVAILABLE(ios)
{
  if (deviceID) {
    if ([deviceID isEqualToString:kDUnavailableCameraID]) {
      return nil;
    }
    return [AVCaptureDevice deviceWithUniqueID:deviceID];
  } else {
    // If no preferences has been set, just return the default device
    return [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
  }
}

#endif

- (nullable AVCaptureDevice *)_preferredVideoDeviceWithCameraType:(diamond::engine::CameraType)cameraType
{
#if ORIGAMI_TARGET_STUDIO && TARGET_OS_OSX
  // For Studio get the device based on the preferences.
  if (cameraType == diamond::engine::CameraType::FrontFacing) {
    return preferredDeviceFromPreferences(DEPreferences.viewerFrontCameraDevice);
  }

  if (cameraType == diamond::engine::CameraType::RearFacing) {
    return preferredDeviceFromPreferences(DEPreferences.viewerRearCameraDevice);
  }
#else
  AVCaptureDevicePosition position =
    cameraType == diamond::engine::CameraType::FrontFacing ? AVCaptureDevicePositionFront : AVCaptureDevicePositionBack;

  AVCaptureDevice *defaultDevice = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];

  // First, prefer the default device if it is not suspended and is the desired position.
  if (DRMediaCaptureDeviceActive(defaultDevice) && defaultDevice.position == position) {
    return defaultDevice;
  }

// Second, look through all devices to find the first that is not suspended and is the desired position.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  // TODO: migrate off of deprecated devicesWithMediaType:
  NSArray *devices = [AVCaptureDevice devicesWithMediaType:AVMediaTypeVideo];
#pragma clang diagnostic pop
  for (AVCaptureDevice *device : devices) {
    if (DRMediaCaptureDeviceActive(device) && device.position == position) {
      return device;
    }
  }
#endif
  // Finally, if we get here, we haven't found a viable device to use, so return nil.
  return nil;
}

- (AVCaptureDevice *)_preferredAudioDevice
{
  AVCaptureDevice *defaultDevice = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeAudio];

  // First, prefer the default device if it is not suspended.
  if (DRMediaCaptureDeviceActive(defaultDevice)) {
    return defaultDevice;
  }

// Second, look through all devices to find the first that is not suspended.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  // TODO: migrate off of deprecated devicesWithMediaType:
  NSArray *devices = [AVCaptureDevice devicesWithMediaType:AVMediaTypeAudio];
#pragma clang diagnostic pop
  for (AVCaptureDevice *device : devices) {
    if (DRMediaCaptureDeviceActive(device)) {
      return device;
    }
  }

  // Finally, if we get here, we haven't found a viable device to use, so return nil.
  return nil;
}

- (CGSize)_updateVideoSizeForVideoInput:(AVCaptureDeviceInput *)videoInput
{
  CGSize videoSize;

  AVCaptureDeviceFormat *format = videoInput.device.activeFormat;
  CMVideoDimensions dimensions = CMVideoFormatDescriptionGetDimensions(format.formatDescription);
  videoSize = CGSizeMake(dimensions.width, dimensions.height);

  // NOTE: We don't currently support other orientations, but portrait is rotated, so flip width/height.
#if TARGET_OS_IPHONE
  videoSize = CGSizeMake(videoSize.height, videoSize.width);
#endif
  return videoSize;
}

#pragma mark - Props

- (CGSize)videoSizeFromCamera:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return _frontCameraVideoSize;
    case diamond::engine::CameraType::RearFacing:
      return _rearCameraVideoSize;
    case diamond::engine::CameraType::None:
    default:
      DEReportMustFix(@"API misuse. You should never request the size from camera type: none/invalid");
      return _frontCameraVideoSize;
  }
}

- (BOOL)videoEnableForCamera:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return _frontCameraQuality.has_value();
    case diamond::engine::CameraType::RearFacing:
      return _rearCameraQuality.has_value();
    case diamond::engine::CameraType::None:
    default:
      return NO;
  }
}

- (BOOL)isCameraAvailable:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return (_frontCameraDeviceInput.device ||
              [self _preferredVideoDeviceWithCameraType:diamond::engine::CameraType::FrontFacing] != nil);
    case diamond::engine::CameraType::RearFacing:
      return (_rearCameraDeviceInput.device ||
              [self _preferredVideoDeviceWithCameraType:diamond::engine::CameraType::RearFacing] != nil);
    case diamond::engine::CameraType::None:
    default:
      return NO;
  }
}

- (BOOL)anyCameraEnabled
{
  return _frontCameraQuality.has_value() || _rearCameraQuality.has_value();
}

- (BOOL)rearAndFrontCameraEnabled
{
  return _frontCameraQuality.has_value() && _rearCameraQuality.has_value();
}

- (std::optional<DRIdentifier>)errorStream
{
  return _errorStream;
}

- (CGSize)_defaultVideoSize
{
  // This is what a medium quality recording should provide by default.
  return CGSizeMake(480, 360);
}

- (BOOL)audioEnabled
{
  return _audioEnabled;
}

#pragma mark - System Cost

- (nullable AVCaptureDeviceInput *)deviceInputFromCamera:(diamond::engine::CameraType)cameraType
{
  switch (cameraType) {
    case diamond::engine::CameraType::FrontFacing:
      return _frontCameraDeviceInput;
    case diamond::engine::CameraType::RearFacing:
      return _rearCameraDeviceInput;
    case diamond::engine::CameraType::None:
    default:
      return nil;
  }
}

- (void)updateSessionConfigurationIfNeeded
{
  // We only need to worry about the possible cost problems when dealing with iOS as macOS has no problem with multiple cameras.
#if TARGET_OS_IPHONE
  [self _updateSessionConfigurationIfNeeded];
#endif
}

- (BOOL)_needsToReduceCameraSettings API_UNAVAILABLE(macos)
{
  /// If the configuration exceeds either the system or the hardware cost, then try to reduce
  if (_multiCamSession.systemPressureCost > 1.0 || _multiCamSession.hardwareCost > 1.0) {
    return YES;
  }
  return NO;
}

- (BOOL)_reduceFrameRateForCamera:(diamond::engine::CameraType)cameraType API_UNAVAILABLE(macos)
{
  AVCaptureDeviceInput *deviceInput = [self deviceInputFromCamera:cameraType];
  if (!deviceInput) {
    return NO;
  }
  AVCaptureDevice *device = deviceInput.device;

  const CMTime activeMinFrameDuration = device.activeVideoMinFrameDuration;
  double activeMaxFrameRate =
    static_cast<double>(activeMinFrameDuration.timescale) / static_cast<double>(activeMinFrameDuration.value);
  activeMaxFrameRate -= 5.0;

  // Don't allow frame rate tro drop below 15fps.
  if (activeMaxFrameRate <= 15.) {
    return NO;
  }

  NSError *error = nil;
  if ([device lockForConfiguration:&error]) {
    deviceInput.videoMinFrameDurationOverride = CMTimeMake(1, static_cast<int32_t>(activeMaxFrameRate));
    [device unlockForConfiguration];
  } else {
    DEReportWarning(@"Error decreasing the frame rate on device %@", error);
    return NO;
  }
  return YES;
}

- (BOOL)_decreaseResolutionForCamera:(diamond::engine::CameraType)cameraType API_UNAVAILABLE(macos)
{
  AVCaptureDeviceInput *deviceInput = [self deviceInputFromCamera:cameraType];
  if (!deviceInput) {
    return NO;
  }
  AVCaptureDevice *device = deviceInput.device;
  AVCaptureDeviceFormat *newFormat;
  const auto currentDimension = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription);

  for (AVCaptureDeviceFormat *fmt in device.formats.reverseObjectEnumerator) {
    if (!fmt.multiCamSupported) {
      continue;
    }
    const auto dimension = CMVideoFormatDescriptionGetDimensions(fmt.formatDescription);
    if (NSOrderedDescending == compareCMVideoDimensions(dimension, currentDimension)) {
      newFormat = fmt;
      break;
    }
  }

  if (!newFormat) {
    return NO;
  }

  NSError *error = nil;
  if ([device lockForConfiguration:&error]) {
    [device setActiveFormat:newFormat];
    [device unlockForConfiguration];
    // After changing the size make sure to still update the actual natural size.
    [self _updateVideoSizeForVideoInput:deviceInput];
  } else {
    DEReportWarning(@"Error decreasing the resolution on device %@", error);
    return NO;
  }
  return YES;
}

- (void)_updateSessionConfigurationIfNeeded API_UNAVAILABLE(macos)
{
  if (!self.rearAndFrontCameraEnabled || !prefersMultiCamSession()) {
    // bail early if we don't have two active cameras at the moment.
    return;
  }

  BOOL wasAbleToReduceSettings = NO;

  // First. Try to reduce the frame rate.
  if (self._needsToReduceCameraSettings) {
    wasAbleToReduceSettings =
      wasAbleToReduceSettings || [self _reduceFrameRateForCamera:diamond::engine::CameraType::FrontFacing];
  }

  if (self._needsToReduceCameraSettings) {
    wasAbleToReduceSettings =
      wasAbleToReduceSettings || [self _reduceFrameRateForCamera:diamond::engine::CameraType::RearFacing];
  }

  // If that was not enough try reducing the resolution
  if (self._needsToReduceCameraSettings) {
    wasAbleToReduceSettings =
      wasAbleToReduceSettings || [self _decreaseResolutionForCamera:diamond::engine::CameraType::FrontFacing];
  }

  if (self._needsToReduceCameraSettings) {
    wasAbleToReduceSettings =
      wasAbleToReduceSettings || [self _decreaseResolutionForCamera:diamond::engine::CameraType::RearFacing];
  }

  // In case this hasn't been enough, we restart the cycle again and try to reduce further down the settings.
  // If we weren't able to reduce the settings (for whatever reason) for ex, we already set it to the minimum values
  // so we cannot further reduce the configuration we must exit to avoid an infinite recursion.
  if (self._needsToReduceCameraSettings && wasAbleToReduceSettings) {
    [self updateSessionConfigurationIfNeeded];
  }
}

#pragma mark - AVCaptureVideoDataOutputSampleBufferDelegate
#pragma mark AVCaptureAudioDataOutputSampleBufferDelegate

- (void)captureOutput:(AVCaptureOutput *)captureOutput
  didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
         fromConnection:(AVCaptureConnection *)connection
{
  if (AVCaptureAudioDataOutput *audioOutput = DESafeCastToClass(captureOutput, AVCaptureAudioDataOutput)) {
    [self.delegate audioSampleBuffer:sampleBuffer fromOutput:audioOutput connection:connection];
  } else if (AVCaptureVideoDataOutput *videoOutput = DESafeCastToClass(captureOutput, AVCaptureVideoDataOutput)) {
    diamond::engine::CameraType cameraType = diamond::engine::CameraType::None;

    CVImageBufferRef pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer);
    const CGSize videoSize = pixelBuffer ? CVImageBufferGetEncodedSize(pixelBuffer) : [self _defaultVideoSize];

    if (videoOutput == _frontCameraVideoOutput) {
      cameraType = diamond::engine::CameraType::FrontFacing;
      _frontCameraVideoSize = videoSize;
    } else if (videoOutput == _rearCameraVideoOutput) {
      cameraType = diamond::engine::CameraType::RearFacing;
      _rearCameraVideoSize = videoSize;
    }

    [self.delegate videoSampleBuffer:sampleBuffer fromOutput:videoOutput camera:cameraType connection:connection];
  }
}

#pragma mark - Voice Processing I/O Audio Unit

// Input callback - called when microphone input data is available
// This is where we receive echo-cancelled audio from the Voice Processing I/O unit
// IMPORTANT: This is called on a real-time audio thread - avoid allocations and logging
static OSStatus VoiceProcessingInputCallback(void *inRefCon,
                                             AudioUnitRenderActionFlags *ioActionFlags,
                                             const AudioTimeStamp *inTimeStamp,
                                             UInt32 inBusNumber,
                                             UInt32 inNumberFrames,
                                             AudioBufferList *ioData)
{
  DRCaptureSession *session = (__bridge DRCaptureSession *)inRefCon;
  if (!session || !session->_voiceProcessingActive || !session->_voiceProcessingIOUnit) {
    return noErr;
  }

  // Calculate buffer size
  UInt32 bufferByteSize = inNumberFrames * session->_audioUnitASBD.mBytesPerFrame;
  if (bufferByteSize == 0) {
    return noErr;
  }

  // Allocate our own buffer - we own this memory
  void *audioData = malloc(bufferByteSize);
  if (!audioData) {
    return noErr;
  }

  // Set up buffer list with our allocated buffer
  AudioBufferList bufferList;
  bufferList.mNumberBuffers = 1;
  bufferList.mBuffers[0].mNumberChannels = session->_audioUnitASBD.mChannelsPerFrame;
  bufferList.mBuffers[0].mDataByteSize = bufferByteSize;
  bufferList.mBuffers[0].mData = audioData;

  // Pull echo-cancelled audio from the Voice Processing I/O unit
  // inBusNumber should be 1 (the input bus)
  OSStatus status = AudioUnitRender(session->_voiceProcessingIOUnit,
                                    ioActionFlags,
                                    inTimeStamp,
                                    inBusNumber, // Use the bus number passed to callback (should be 1 for input)
                                    inNumberFrames,
                                    &bufferList);

  if (status != noErr) {
    free(audioData);
    return status;
  }

  // Check if we actually got data
  if (bufferList.mBuffers[0].mDataByteSize > 0) {
    // Convert to CMSampleBuffer and forward to delegate
    CMSampleBufferRef sampleBuffer = [session _createSampleBufferFromAudioBufferList:&bufferList
                                                                           numFrames:inNumberFrames
                                                                           timeStamp:inTimeStamp];
    if (sampleBuffer) {
      // Use __weak to avoid retain cycle and potential crash if session is deallocated
      __weak DRCaptureSession *weakSession = session;
      dispatch_queue_t queue = session->_consistencyQueue;
      dispatch_async(queue, ^{
        DRCaptureSession *strongSession = weakSession;
        if (strongSession) {
          [strongSession.delegate audioSampleBuffer:sampleBuffer fromOutput:nil connection:nil];
        }
        CFRelease(sampleBuffer);
      });
    }
  }

  // Free our buffer - we allocated it, we free it
  free(audioData);
  return noErr;
}

// Output render callback - provides silence to the output
// Required for Voice Processing I/O to function (it needs both input and output enabled)
static OSStatus VoiceProcessingOutputRenderCallback(void *inRefCon,
                                                    AudioUnitRenderActionFlags *ioActionFlags,
                                                    const AudioTimeStamp *inTimeStamp,
                                                    UInt32 inBusNumber,
                                                    UInt32 inNumberFrames,
                                                    AudioBufferList *ioData)
{
  // Output silence - the actual audio playback happens through AVAudioEngine in DRAudioPlayer
  if (ioData) {
    for (UInt32 i = 0; i < ioData->mNumberBuffers; i++) {
      memset(ioData->mBuffers[i].mData, 0, ioData->mBuffers[i].mDataByteSize);
    }
  }
  return noErr;
}

- (CMSampleBufferRef)_createSampleBufferFromAudioBufferList:(AudioBufferList *)audioBufferList
                                                  numFrames:(UInt32)numFrames
                                                  timeStamp:(const AudioTimeStamp *)timeStamp
{
  if (!audioBufferList || audioBufferList->mNumberBuffers == 0 || numFrames == 0) {
    return NULL;
  }

  // Create or update format description if needed
  if (!_audioUnitFormatDescription) {
    OSStatus status = CMAudioFormatDescriptionCreate(
      kCFAllocatorDefault, &_audioUnitASBD, 0, NULL, 0, NULL, NULL, &_audioUnitFormatDescription);
    if (status != noErr) {
      DRMediaCaptureLog(@"Media Capture: Failed to create audio format description: %d", (int)status);
      return NULL;
    }
  }

  // Calculate total data size
  size_t totalDataSize = audioBufferList->mBuffers[0].mDataByteSize;
  if (totalDataSize == 0) {
    return NULL;
  }

  // Create block buffer
  CMBlockBufferRef blockBuffer = NULL;
  OSStatus status = CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault,
                                                       NULL,
                                                       totalDataSize,
                                                       kCFAllocatorDefault,
                                                       NULL,
                                                       0,
                                                       totalDataSize,
                                                       kCMBlockBufferAssureMemoryNowFlag,
                                                       &blockBuffer);

  if (status != noErr || !blockBuffer) {
    return NULL;
  }

  // Copy audio data
  status = CMBlockBufferReplaceDataBytes(audioBufferList->mBuffers[0].mData, blockBuffer, 0, totalDataSize);

  if (status != noErr) {
    CFRelease(blockBuffer);
    return NULL;
  }

  // Calculate timing based on host time
  Float64 sampleRate = _audioUnitASBD.mSampleRate;
  CMTime presentationTime;

  if (timeStamp && (timeStamp->mFlags & kAudioTimeStampHostTimeValid)) {
    // Convert host time to seconds
    uint64_t hostTime = timeStamp->mHostTime;
    mach_timebase_info_data_t timebase;
    mach_timebase_info(&timebase);
    double seconds = (double)hostTime * timebase.numer / timebase.denom / 1e9;
    presentationTime = CMTimeMakeWithSeconds(seconds, (int32_t)sampleRate);
  } else {
    presentationTime = CMTimeMakeWithSeconds(CACurrentMediaTime(), (int32_t)sampleRate);
  }

  _lastAudioSampleTiming.presentationTimeStamp = presentationTime;
  _lastAudioSampleTiming.duration = CMTimeMake(numFrames, (int32_t)sampleRate);
  _lastAudioSampleTiming.decodeTimeStamp = kCMTimeInvalid;

  // Create sample buffer
  CMSampleBufferRef sampleBuffer = NULL;
  status = CMAudioSampleBufferCreateReadyWithPacketDescriptions(kCFAllocatorDefault,
                                                                blockBuffer,
                                                                _audioUnitFormatDescription,
                                                                (CMItemCount)numFrames,
                                                                presentationTime,
                                                                NULL,
                                                                &sampleBuffer);

  CFRelease(blockBuffer);

  if (status != noErr) {
    return NULL;
  }

  return sampleBuffer;
}

- (void)_startVoiceProcessingAudioEngine
{
  if (_voiceProcessingIOUnit) {
    return;
  }

  DRMediaCaptureLog(@"Media Capture: Starting Voice Processing I/O Audio Unit");

  // Define the Voice Processing I/O Audio Unit
  AudioComponentDescription desc = {};
  desc.componentType = kAudioUnitType_Output;
  desc.componentSubType = kAudioUnitSubType_VoiceProcessingIO;
  desc.componentManufacturer = kAudioUnitManufacturer_Apple;
  desc.componentFlags = 0;
  desc.componentFlagsMask = 0;

  // Find and create the audio component
  AudioComponent component = AudioComponentFindNext(NULL, &desc);
  if (!component) {
    DRMediaCaptureLog(@"Media Capture: Voice Processing I/O component not found");
    return;
  }

  OSStatus status = AudioComponentInstanceNew(component, &_voiceProcessingIOUnit);
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to create Voice Processing I/O unit: %d", (int)status);
    return;
  }

  // Enable input (microphone) on bus 1
  UInt32 enableInput = 1;
  status = AudioUnitSetProperty(_voiceProcessingIOUnit,
                                kAudioOutputUnitProperty_EnableIO,
                                kAudioUnitScope_Input,
                                1, // Bus 1 is for input
                                &enableInput,
                                sizeof(enableInput));
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to enable input on Voice Processing I/O: %d", (int)status);
  }

  // Enable output on bus 0 (required for AEC to work - it needs to know what's being played)
  UInt32 enableOutput = 1;
  status = AudioUnitSetProperty(_voiceProcessingIOUnit,
                                kAudioOutputUnitProperty_EnableIO,
                                kAudioUnitScope_Output,
                                0, // Bus 0 is for output
                                &enableOutput,
                                sizeof(enableOutput));
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to enable output on Voice Processing I/O: %d", (int)status);
  }

  // Set up the audio format (mono float for voice processing)
  memset(&_audioUnitASBD, 0, sizeof(_audioUnitASBD));
  _audioUnitASBD.mSampleRate = 48000.0;
  _audioUnitASBD.mFormatID = kAudioFormatLinearPCM;
  _audioUnitASBD.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked;
  _audioUnitASBD.mBytesPerPacket = sizeof(Float32);
  _audioUnitASBD.mFramesPerPacket = 1;
  _audioUnitASBD.mBytesPerFrame = sizeof(Float32);
  _audioUnitASBD.mChannelsPerFrame = 1;
  _audioUnitASBD.mBitsPerChannel = 32;

  // Set input format (from microphone, on bus 1, output scope)
  status = AudioUnitSetProperty(_voiceProcessingIOUnit,
                                kAudioUnitProperty_StreamFormat,
                                kAudioUnitScope_Output,
                                1, // Bus 1
                                &_audioUnitASBD,
                                sizeof(_audioUnitASBD));
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to set input format: %d", (int)status);
  }

  // Set output format (to speaker, on bus 0, input scope)
  status = AudioUnitSetProperty(_voiceProcessingIOUnit,
                                kAudioUnitProperty_StreamFormat,
                                kAudioUnitScope_Input,
                                0, // Bus 0
                                &_audioUnitASBD,
                                sizeof(_audioUnitASBD));
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to set output format: %d", (int)status);
  }

  // Set up output render callback (to provide audio data for playback)
  AURenderCallbackStruct outputCallbackStruct;
  outputCallbackStruct.inputProc = VoiceProcessingOutputRenderCallback;
  outputCallbackStruct.inputProcRefCon = (__bridge void *)self;

  status = AudioUnitSetProperty(_voiceProcessingIOUnit,
                                kAudioUnitProperty_SetRenderCallback,
                                kAudioUnitScope_Input,
                                0, // Bus 0 (output)
                                &outputCallbackStruct,
                                sizeof(outputCallbackStruct));
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to set output render callback: %d", (int)status);
  }

  // Set up input callback - this is called when microphone data is available
  // Element 1 is the voice-processing I/O unit's input bus.
  AURenderCallbackStruct inputCallbackStruct;
  inputCallbackStruct.inputProc = VoiceProcessingInputCallback;
  inputCallbackStruct.inputProcRefCon = (__bridge void *)self;

  status = AudioUnitSetProperty(_voiceProcessingIOUnit,
                                kAudioOutputUnitProperty_SetInputCallback,
                                kAudioUnitScope_Global,
                                1, // Element 1 (input bus)
                                &inputCallbackStruct,
                                sizeof(inputCallbackStruct));
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to set input callback: %d", (int)status);
    AudioComponentInstanceDispose(_voiceProcessingIOUnit);
    _voiceProcessingIOUnit = NULL;
    return;
  }

  // Initialize the audio unit
  status = AudioUnitInitialize(_voiceProcessingIOUnit);
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to initialize Voice Processing I/O: %d", (int)status);
    AudioComponentInstanceDispose(_voiceProcessingIOUnit);
    _voiceProcessingIOUnit = NULL;
    return;
  }

  // Start the audio unit
  status = AudioOutputUnitStart(_voiceProcessingIOUnit);
  if (status != noErr) {
    DRMediaCaptureLog(@"Media Capture: Failed to start Voice Processing I/O: %d", (int)status);
    AudioUnitUninitialize(_voiceProcessingIOUnit);
    AudioComponentInstanceDispose(_voiceProcessingIOUnit);
    _voiceProcessingIOUnit = NULL;
    return;
  }

  _voiceProcessingActive = YES;
  DRMediaCaptureLog(@"Media Capture: Voice Processing I/O Audio Unit started successfully");
}

- (void)_stopVoiceProcessingAudioEngine
{
  if (_voiceProcessingIOUnit) {
    // Set flag to NO FIRST so any in-flight callbacks exit early
    // This must happen before AudioOutputUnitStop to prevent race conditions
    _voiceProcessingActive = NO;

    // AudioOutputUnitStop is synchronous and waits for pending callbacks to complete
    AudioOutputUnitStop(_voiceProcessingIOUnit);
    AudioUnitUninitialize(_voiceProcessingIOUnit);
    AudioComponentInstanceDispose(_voiceProcessingIOUnit);
    _voiceProcessingIOUnit = NULL;
    DRMediaCaptureLog(@"Media Capture: Voice Processing I/O Audio Unit stopped");
  }

  if (_audioUnitFormatDescription) {
    CFRelease(_audioUnitFormatDescription);
    _audioUnitFormatDescription = NULL;
  }
}

@end
NS_ASSUME_NONNULL_END
