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

#import "DRMediaCaptureRecorder.h"

#import <algorithm>

#import <AVFoundation/AVFoundation.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEIdentifier.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DEFFTAnalyzer.h>
#import <Utils/DSetterDefines.h>
#import <diamond/core/didentifier.h>
#import <diamond/foundation/types.h>

#if TARGET_OS_IPHONE
#import <ImageIO/ImageIO.h>
#import <MobileCoreServices/UTCoreTypes.h>
#endif

#import "AVAudioPCMBuffer+Convert.h"
#import "DRMediaCapture.h"

@interface DRMediaCaptureRecorder ()

// Asset Capture
@property (nonatomic, readwrite, assign) DRIdentifier recordingIdentifier;
@property (nonatomic, readwrite, assign) NSInteger recordingRequestNum;
@property (nonatomic, readwrite, assign) NSInteger lastRecordedRequestNum;

// Image Capture
@property (nonatomic, readwrite, assign) NSInteger lastCapturedImageRequestNum;

@end

@implementation DRMediaCaptureRecorder {
  dispatch_queue_t _consistencyQueue;
  BOOL _sessionStarted;

  AVAssetWriter *_assetWriter;
  AVAssetWriterInput *_audioAssetWriterInput;
  AVAssetWriterInput *_videoAssetWriterInput;

  std::unique_ptr<diamond::audio::DEFFTAnalyzer> _fftAnalyzer;
  BOOL _installedTapOnBus;

  diamond::engine::RecorderOutput _desiredOutput;
}

#pragma mark - DRMediaCaptureRecorder

- (instancetype)initWithSettings:(const diamond::engine::CaptureSettings &)settings
                consistencyQueue:(dispatch_queue_t)consistencyQueue
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _recorderPath = settings.recorderPath;

  _consistencyQueue = consistencyQueue;
  DEMarkQueue(_consistencyQueue);

  _type = settings.recorderType;
  _cameraType = diamond::engine::CameraType::None;
  _quality = diamond::engine::CameraQuality::Medium;
  _desiredOutputAudioFormat = settings.desiredOutputAudioFormat;
  _desiredOutput = settings.desiredOutput;

  self->_audioMeteringInfo = std::nullopt;
  self->_audioStreamingInfo = std::nullopt;
  return self;
}

- (BOOL)wantsAudioData
{
  return self.recording;
}

- (BOOL)wantsVideoData
{
  return self.recording && _type == diamond::engine::RecorderType::CAMERA;
}

- (void)setEnabled:(BOOL)enabled
{
  DSetterReturnIfSameValue(_enabled, enabled);

  _enabled = enabled;

  // Make sure that we stop asset capture cleanly if disabled.
  if (!_enabled && self.recording) {
    [self stopAssetCapture];
  }
}

- (BOOL)updateConfigWithSettings:(const diamond::engine::CaptureSettings &)settings
{
  BOOL becameEnabled = settings.enabled && !_wantsToBeEnabled;

  _wantsToBeEnabled = settings.enabled;
  _quality = settings.quality;

  BOOL cameraChanged = NO;
  if (_type == diamond::engine::RecorderType::CAMERA && _cameraType != settings.cameraType) {
    _cameraType = settings.cameraType;
    cameraChanged = YES;
  }

  _desiredOutputAudioFormat = settings.desiredOutputAudioFormat;
  _desiredOutput = settings.desiredOutput;

  return becameEnabled || (cameraChanged && _wantsToBeEnabled);
}

- (void)updateCapturesWithSettings:(const diamond::engine::CaptureSettings &)settings
                      mediaCapture:(DRMediaCapture *)mediaCapture
{
  if (!_enabled) {
    // Don't do anything when disabled.
  } else if (_type == diamond::engine::RecorderType::CAMERA) {
    // Image Capture
    if (settings.captureImageRequestNum && settings.captureImageRequestNum != self.lastCapturedImageRequestNum) {
      [self captureImageWithRequestNum:settings.captureImageRequestNum
                            cameraType:settings.cameraType
                          mediaCapture:mediaCapture];
    }

    // Movie Capture
    if (!self.recording && settings.recordVideoRequestNum &&
        settings.recordVideoRequestNum != self.lastRecordedRequestNum &&
        settings.recordVideoRequestNum != self.recordingRequestNum) {
      [self startAssetCaptureWithRequestNum:settings.recordVideoRequestNum];
    } else if (self.recording && !settings.recordVideoRequestNum && self.recordingRequestNum) {
      [self stopAssetCapture];
    }
  } else if (_type == diamond::engine::RecorderType::MICROPHONE) {
    // Sound Capture
    if (!self.recording && settings.recordSoundRequestNum &&
        settings.recordSoundRequestNum != self.lastRecordedRequestNum &&
        settings.recordSoundRequestNum != self.recordingRequestNum) {
      [self startAssetCaptureWithRequestNum:settings.recordSoundRequestNum];
    } else if (self.recording && !settings.recordSoundRequestNum && self.recordingRequestNum) {
      [self stopAssetCapture];
    }
  }
}

- (BOOL)enabledWhenVideoEnabled:(BOOL)videoEnabled audioEnabled:(BOOL)audioEnabled
{
  if (!_wantsToBeEnabled) {
    return NO;
  } else if (_type == diamond::engine::RecorderType::CAMERA) {
    return videoEnabled && audioEnabled;
  } else if (_type == diamond::engine::RecorderType::MICROPHONE) {
    return audioEnabled;
  } else {
    return NO;
  }
}

- (void)reset
{
  self.lastCapturedImageRequestNum = 0;
  self.lastRecordedRequestNum = 0;
  self.recordingRequestNum = 0;
}

#pragma mark - Image Capture

- (void)captureImageWithRequestNum:(NSInteger)requestNum
                        cameraType:(diamond::engine::CameraType)cameraType
                      mediaCapture:(DRMediaCapture *)mediaCapture
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _captureImageWithRequestNum:requestNum cameraType:cameraType mediaCapture:mediaCapture];
  });
}

- (void)_captureImageWithRequestNum:(NSInteger)requestNum
                         cameraType:(diamond::engine::CameraType)cameraType
                       mediaCapture:(DRMediaCapture *)mediaCapture
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Skip if image already captured.
  if (self.lastCapturedImageRequestNum >= requestNum) {
    return;
  }

  self.lastCapturedImageRequestNum = requestNum;

  DRMediaCaptureLog(@"Media Capture: Performing image capture for request number %ld.", (long)requestNum);

  void (^failed)(void) = ^void(void) {
    [self.delegate recorder:self captureImageFailedForRequestNum:requestNum];
  };

  CGImageRef lastStreamImage = [mediaCapture lastImageFromCameraType:cameraType];
  if (lastStreamImage == NULL) {
    failed();
    return;
  }

  // Grab the latest captured image from mediaCapture and shovel it into a PNG.
  CFMutableDataRef imageData = CFDataCreateMutable(NULL, 0);
  CGImageDestinationRef imageDestination =
    CGImageDestinationCreateWithData(imageData, (__bridge CFStringRef)UTTypePNG.identifier, 1, NULL);
  if (!imageDestination) {
    CGImageRelease(lastStreamImage);
    CFRelease(imageData);
    failed();
    return;
  }

  NSDictionary *props = @{
    (__bridge NSString *)kCGImageDestinationLossyCompressionQuality : @1.0,
    (__bridge NSString *)kCGImagePropertyOrientation : @(kCGImagePropertyOrientationUp),
  };
  CGImageDestinationAddImage(imageDestination, lastStreamImage, (CFDictionaryRef)props);
  if (CGImageDestinationFinalize(imageDestination)) {
    [self.delegate recorder:self
          capturedImageData:(__bridge NSData *)imageData
                  imageSize:[mediaCapture videoSizeFromCamera:cameraType]
              forRequestNum:requestNum];
  } else {
    failed();
  }
  CGImageRelease(lastStreamImage);
  CFRelease(imageData);
  CFRelease(imageDestination);
}

#pragma mark - Asset Capture

- (void)startAssetCaptureWithRequestNum:(NSInteger)requestNum
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _startAssetCaptureWithRequestNum:requestNum];
  });
}

- (void)_startAssetCaptureWithRequestNum:(NSInteger)requestNum
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Skip if already handled.
  if (self.recording || self.recordingRequestNum >= requestNum) {
    return;
  }

  DRMediaCaptureLog(@"Media Capture: Starting asset capture for request number %ld.", (long)requestNum);

  self.recordingRequestNum = requestNum;
  self.recordingIdentifier = DIdentifierCreate();

  void (^failed)(void) = ^void(void) {
    if (self->_type == diamond::engine::RecorderType::CAMERA) {
      [self.delegate recorder:self captureVideoFailedForRequestNum:requestNum];
    } else if (self->_type == diamond::engine::RecorderType::MICROPHONE) {
      [self.delegate recorder:self captureSoundFailedForRequestNum:requestNum];
    }
    [self _resetCaptureState];
  };

  // Setup the movie writer
  if (_type == diamond::engine::RecorderType::CAMERA) {
    _assetWriter = [self _movieAssetWriterForID:self.recordingIdentifier];
  } else if (_type == diamond::engine::RecorderType::MICROPHONE) {
    _assetWriter = [self _soundAssetWriterForID:self.recordingIdentifier];

    _audioMeteringInfo = std::nullopt;
    _audioStreamingInfo = std::nullopt;
    _fftAnalyzer = std::make_unique<diamond::audio::DEFFTAnalyzer>();
  } else {
    _assetWriter = nil; // Shouldn't reach here, but just to be sure.
  }
  if (!_assetWriter) {
    failed();
    return;
  }

  // Setup the video input, if camera
  if (_type == diamond::engine::RecorderType::CAMERA) {
    _videoAssetWriterInput = [self _videoAssetWriterInput];
    if ([_assetWriter canAddInput:_videoAssetWriterInput]) {
      [_assetWriter addInput:_videoAssetWriterInput];
    } else {
      _videoAssetWriterInput = nil;
    }
    if (!_videoAssetWriterInput) {
      failed();
      return;
    }
  } else {
    _videoAssetWriterInput = nil; // Shouldn't be set, but just to be sure.
  }

  // Setup the audio input
  _audioAssetWriterInput = [self _createAudioAssetWriterInput];
  if ([_assetWriter canAddInput:_audioAssetWriterInput]) {
    [_assetWriter addInput:_audioAssetWriterInput];
  } else {
    _audioAssetWriterInput = nil;
  }
  if (!_audioAssetWriterInput) {
    failed();
    return;
  }

  if (![_assetWriter startWriting]) {
    failed();
    return;
  }

  _sessionStarted = NO; // Will get started with the first sample.
  self.recording = YES; // Will start data flowing to our delegate methods.
}

- (void)stopAssetCapture
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _stopAssetCapture];
  });
}

- (void)_stopAssetCapture
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  _audioMeteringInfo = std::nullopt;
  _audioStreamingInfo = std::nullopt;

  // Skip if already stopped or stopping.
  if (!self.recording) {
    return;
  }

  // Setting this to NO will stop sending new samples to our captureQueue and prevent future calls from
  // re-entering this logic (since this will be called on every update until we finish the capture).
  self.recording = NO;

  [_videoAssetWriterInput markAsFinished];
  [_audioAssetWriterInput markAsFinished];

  auto __weak weakSelf = self;
  [_assetWriter finishWritingWithCompletionHandler:^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    dispatch_async(strongSelf->_consistencyQueue, ^{
      [weakSelf _finishWritingWithCompletionHandlerCallback];
    });
  }];
}

- (void)_finishWritingWithCompletionHandlerCallback
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  DRMediaCaptureLog(@"Media Capture: Finished asset capture for request number %ld.", (long)self.recordingRequestNum);

  if (_type == diamond::engine::RecorderType::CAMERA) {
    if (_assetWriter.status != AVAssetWriterStatusCompleted) {
      [self.delegate recorder:self captureVideoFailedForRequestNum:self.recordingRequestNum];
    } else {
      [self.delegate recorder:self
              capturedVideoID:self.recordingIdentifier
              toCacheFileName:[self _movieCacheFileNameForID:self.recordingIdentifier]
                forRequestNum:self.recordingRequestNum];
    }
  } else if (_type == diamond::engine::RecorderType::MICROPHONE) {
    if (_desiredOutput == diamond::engine::RecorderOutput::RAW_DATA) {
      // Do not send back the sound file when capturing raw data
    } else if (_assetWriter.status != AVAssetWriterStatusCompleted) {
      [self.delegate recorder:self captureSoundFailedForRequestNum:self.recordingRequestNum];
    } else {
      [self.delegate recorder:self
              capturedSoundID:self.recordingIdentifier
              toCacheFileName:[self _soundCacheFileNameForID:self.recordingIdentifier]
                forRequestNum:self.recordingRequestNum];
    }
  }

  [self _resetCaptureState];
}

- (void)_resetCaptureState
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  self.recordingIdentifier = DRIdentifierInvalid;
  self.lastRecordedRequestNum = self.recordingRequestNum;

  _assetWriter = nil;
  _videoAssetWriterInput = nil;
  _audioAssetWriterInput = nil;

  _audioMeteringInfo = std::nullopt;
  _audioStreamingInfo = std::nullopt;
  _fftAnalyzer = NULL;
}

- (void)setRecording:(BOOL)recording
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  _recording = recording;
}

- (void)setRecordingIdentifier:(DRIdentifier)recordingIdentifier
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  _recordingIdentifier = recordingIdentifier;
}

- (void)setRecordingRequestNum:(NSInteger)recordingRequestNum
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  _recordingRequestNum = recordingRequestNum;
}

- (void)setLastRecordedRequestNum:(NSInteger)lastRecordedRequestNum
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  _lastRecordedRequestNum = lastRecordedRequestNum;
}

- (void)setLastCapturedImageRequestNum:(NSInteger)lastCapturedImageRequestNum
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  _lastCapturedImageRequestNum = lastCapturedImageRequestNum;
}

#pragma mark - Movie Capture

- (AVAssetWriter *)_movieAssetWriterForID:(DRIdentifier)movieIdentifier
{
  NSString *cacheFileName = [self _movieCacheFileNameForID:movieIdentifier];
  NSURL *fileURL = [self.delegate recorder:self fileURLForWritingFileName:cacheFileName];

  NSError *error;
  AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:fileURL fileType:AVFileTypeQuickTimeMovie error:&error];
  return error ? nil : writer;
}

- (NSString *)_movieCacheFileNameForID:(DRIdentifier)movieIdentifier
{
  return [NSString stringWithFormat:@"%llu.mov", movieIdentifier];
}

#pragma mark - Sound Capture

- (AVAssetWriter *)_soundAssetWriterForID:(DRIdentifier)soundIdentifier
{
  NSString *cacheFileName = [self _soundCacheFileNameForID:soundIdentifier];
  NSURL *fileURL = [self.delegate recorder:self fileURLForWritingFileName:cacheFileName];

  NSError *error;
  AVAssetWriter *writer = [AVAssetWriter assetWriterWithURL:fileURL fileType:AVFileTypeMPEG4 error:&error];
  return error ? nil : writer;
}

- (NSString *)_soundCacheFileNameForID:(DRIdentifier)soundID
{
  return [NSString stringWithFormat:@"%llu.mp4", soundID];
}

#pragma mark - Video Data

- (AVAssetWriterInput *)_videoAssetWriterInput
{
  CGSize videoSize = [self.delegate recorderSizeForVideo:self];
  NSDictionary *videoSettings = @{
    AVVideoCodecKey : AVVideoCodecTypeH264,
    AVVideoWidthKey : @(videoSize.width),
    AVVideoHeightKey : @(videoSize.height),
  };

  AVAssetWriterInput *writerInput = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo
                                                                       outputSettings:videoSettings];
  writerInput.expectsMediaDataInRealTime = YES;
#if !TARGET_OS_IPHONE
  if (_cameraType == diamond::engine::CameraType::FrontFacing) {
    writerInput.transform = CGAffineTransformMakeScale(-1, 1);
  }
#endif
  return writerInput;
}

#pragma mark - Audio Data

// Calculate peak and average power levels from PCM buffer data (for Voice Processing I/O path)
// This is used when AVCaptureAudioChannel is not available (e.g., when using Voice Processing I/O for AEC)
// Note: AVCaptureAudioChannel uses Apple's internal metering algorithm which may apply normalization
// or use a different reference level. We apply a calibration offset to match its behavior more closely.
- (void)_calculateAudioLevelsFromBuffer:(AVAudioPCMBuffer *)buffer
                         peakPowerLevel:(Float32 *)outPeakPower
                      averagePowerLevel:(Float32 *)outAveragePower
{
  // Calibration offset to match AVCaptureAudioChannel behavior
  // Empirically determined based on comparing values between the two approaches
  static const Float32 kCalibrationOffset = 15.0f;

  *outPeakPower = -160.0f; // Default to silence
  *outAveragePower = -160.0f;

  if (!buffer || buffer.frameLength == 0) {
    return;
  }

  Float32 peak = 0.0f;
  Float32 sumOfSquares = 0.0f;
  UInt32 sampleCount = 0;

  // Handle Float32 format (most common for Voice Processing I/O)
  if (buffer.floatChannelData) {
    for (AVAudioChannelCount channel = 0; channel < buffer.format.channelCount; channel++) {
      Float32 *channelData = buffer.floatChannelData[channel];
      for (AVAudioFrameCount frame = 0; frame < buffer.frameLength; frame++) {
        Float32 sample = fabsf(channelData[frame]);
        if (sample > peak) {
          peak = sample;
        }
        sumOfSquares += sample * sample;
        sampleCount++;
      }
    }
  } else if (buffer.int16ChannelData) {
    // Handle Int16 format (convert to float for calculations)
    const Float32 scale = 1.0f / 32768.0f;
    for (AVAudioChannelCount channel = 0; channel < buffer.format.channelCount; channel++) {
      SInt16 *channelData = buffer.int16ChannelData[channel];
      for (AVAudioFrameCount frame = 0; frame < buffer.frameLength; frame++) {
        Float32 sample = fabsf((Float32)channelData[frame] * scale);
        if (sample > peak) {
          peak = sample;
        }
        sumOfSquares += sample * sample;
        sampleCount++;
      }
    }
  }

  // Convert to dB: dB = 20 * log10(amplitude)
  // Then apply calibration offset to match AVCaptureAudioChannel behavior
  if (peak > 0.0f) {
    *outPeakPower = 20.0f * log10f(peak) + kCalibrationOffset;
  }

  if (sampleCount > 0 && sumOfSquares > 0.0f) {
    Float32 rms = sqrtf(sumOfSquares / (Float32)sampleCount);
    *outAveragePower = 20.0f * log10f(rms) + kCalibrationOffset;
  }
}

- (AVAssetWriterInput *)_createAudioAssetWriterInput
{
  NSDictionary *audioSettings = @{
    AVSampleRateKey : @44100.0,
    AVNumberOfChannelsKey : @2,
    AVFormatIDKey : @(kAudioFormatMPEG4AAC),
    AVChannelLayoutKey : [NSData data],
  };

  AVAssetWriterInput *writerInput = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeAudio
                                                                       outputSettings:audioSettings];
  writerInput.expectsMediaDataInRealTime = YES;
  return writerInput;
}

#pragma mark - AVCaptureVideoDataOutputSampleBufferDelegate
#pragma mark AVCaptureAudioDataOutputSampleBufferDelegate

- (void)captureOutput:(AVCaptureOutput *)captureOutput
  didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
         fromConnection:(AVCaptureConnection *)connection
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Ignore any samples that come after we stop recording.
  if (!self.recording) {
    DEReportMustFix(@"Received sample buffer for recording after stopping recording. Ignoring.");
    return;
  }

  BOOL isVideoSample = [captureOutput isKindOfClass:[AVCaptureVideoDataOutput class]];
  BOOL expectsVideoSamples = [self wantsVideoData];

  // If recording a movie, we will only start on the first video sample to avoid black frames
  // at the start of the movie.
  if (!expectsVideoSamples || isVideoSample) {
    if (!_sessionStarted) {
      _sessionStarted = YES;
      CMTime sourceTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer);
      [_assetWriter startSessionAtSourceTime:sourceTime];
    }
  }

  if (isVideoSample) {
    if (_videoAssetWriterInput.readyForMoreMediaData) {
      [_videoAssetWriterInput appendSampleBuffer:sampleBuffer];
    } else {
      DRMediaCaptureLog(@"Media Capture: Dropped video frame!");
    }
  } else if ([captureOutput isKindOfClass:[AVCaptureAudioDataOutput class]] ||
             (DEPreferences.enableAudioEchoCancellation && captureOutput == nil)) {
    // Handle both AVCaptureAudioDataOutput and Voice Processing I/O audio (nil output when AEC is enabled)
    if (expectsVideoSamples && !_sessionStarted) {
      // Ignore audio samples until session started if we expect video samples to avoid black frames.
      DRMediaCaptureLog(@"Media Capture: Ignoring audio frame before video frame!");
    } else if (_audioAssetWriterInput.readyForMoreMediaData) {
      [_audioAssetWriterInput appendSampleBuffer:sampleBuffer];

      // Shared audio data used by audio metering and audio streaming
      __block AVAudioFormat *format = nil;
      __block AVAudioPCMBuffer *buffer = nil;
      void (^needsAudioData)(void) = ^(void) {
        CMFormatDescriptionRef formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer);
        if (!formatDescription) {
          DECReportMustFix(@"Media Capture: Unable to get format description from audio sample buffer.");
          return;
        }

        format = [[AVAudioFormat alloc] initWithCMAudioFormatDescription:formatDescription];
        if (!format) {
          DECReportMustFix(@"Media Capture: Unable to create AVAudioFormat from format description.");
          return;
        }

        // AVAudioPCMBuffer only works with PCM formats
        if (!format.streamDescription || format.streamDescription->mFormatID != kAudioFormatLinearPCM) {
          DRMediaCaptureLog(@"Media Capture: Audio format is not PCM, skipping buffer conversion.");
          format = nil;
          return;
        }

        // The FFT only takes in AVAudioPCMBuffer, so convert the CMSampleRef as needed.
        CMItemCount numSamples = CMSampleBufferGetNumSamples(sampleBuffer);
        if (numSamples <= 0) {
          DRMediaCaptureLog(@"Media Capture: No samples in audio buffer.");
          format = nil;
          return;
        }

        buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:(AVAudioFrameCount)numSamples];
        if (!buffer) {
          DECReportMustFix(@"Media Capture: Unable to create AVAudioPCMBuffer with format: %@", format);
          format = nil;
          return;
        }
        buffer.frameLength = buffer.frameCapacity;

        const OSStatus status = CMSampleBufferCopyPCMDataIntoAudioBufferList(
          sampleBuffer, 0, (int32_t)numSamples, buffer.mutableAudioBufferList);
        if (status != noErr) {
          buffer = nil;
          DECReportMustFix(
            @"Media Capture: Unable to convert audio stream, it may be using a format that is unsupported. Please investigate!");
        }
      };

      // Audio Metering
      if ([self.delegate recorder:self needsAudioMeteringForRecorderPath:_recorderPath]) {
        needsAudioData();

        Float32 peakPower = -160.0f;
        Float32 averagePower = -160.0f;

        if (connection != nil) {
          // Traditional AVCaptureAudioDataOutput path - use AVCaptureAudioChannel
          AVCaptureAudioChannel *const microphoneChannel = connection.audioChannels[0];
          if (microphoneChannel != nil) {
            peakPower = microphoneChannel.peakHoldLevel;
            averagePower = microphoneChannel.averagePowerLevel;
          }
        } else if (buffer != nil) {
          // Voice Processing I/O path - calculate levels from PCM buffer
          [self _calculateAudioLevelsFromBuffer:buffer peakPowerLevel:&peakPower averagePowerLevel:&averagePower];
        }

        if (_fftAnalyzer) {
          _audioMeteringInfo = {
            .peakPowerLevel = peakPower,
            .averagePowerLevel = averagePower,
          };

          _fftAnalyzer->performFFTOnBuffer(format, buffer);

          if (!_fftAnalyzer->outputFFT.empty()) {
            _audioMeteringInfo->fftData = std::vector<Float32>(_fftAnalyzer->outputFFT);
          }
        }
      } else {
        _audioMeteringInfo = std::nullopt;
      }

      // Audio Streaming
      if (_desiredOutput == diamond::engine::RecorderOutput::RAW_DATA) {
        needsAudioData();

        // Buffer Format
        NSString *const formatString = [AVAudioPCMBuffer avAudioCommonFormatToString:format.commonFormat];
        diamond::engine::AudioStreamingFormat outputStreamingFormat = {
          .channels = format.channelCount,
          .sampleRate = format.sampleRate,
          .sampleType = diamond::fromNSString(formatString),
        };

        // Raw Data
        std::unique_ptr<folly::IOBuf> ioBuf = nullptr;
        {
          // validate desired output format
          AVAudioCommonFormat outputCommonFormat =
            [AVAudioPCMBuffer stringToAVAudioCommonFormat:diamond::toNSString(_desiredOutputAudioFormat.sampleType)];
          if (outputCommonFormat == AVAudioOtherFormat) {
            outputCommonFormat = format.commonFormat;
          }

          const double outputSampleRate = _desiredOutputAudioFormat.sampleRate ?: format.sampleRate;

          const AVAudioChannelCount outputChannels = _desiredOutputAudioFormat.channels
            ? std::clamp(_desiredOutputAudioFormat.channels, UINT64_C(1), UINT64_C(2))
            : format.channelCount;

          ioBuf = [buffer rawDataWithCommonFormat:outputCommonFormat
                                       sampleRate:outputSampleRate
                                         channels:outputChannels];
          if (ioBuf) {
            outputStreamingFormat = {
              .channels = outputChannels,
              .sampleRate = outputSampleRate,
              .sampleType = diamond::fromNSString([AVAudioPCMBuffer avAudioCommonFormatToString:outputCommonFormat]),
            };
          }
        }

        _audioStreamingInfo = {
          .format = outputStreamingFormat,
          .rawData = diamond::engine::RawData(std::move(ioBuf)),
        };
      } else {
        _audioStreamingInfo = std::nullopt;
      }
    } else {
      DRMediaCaptureLog(@"Media Capture: Dropped audio frame!");
    }
  }
}

@end
