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

#import "DEMovieFileScreenRecorder.h"

#import <AVFoundation/AVFoundation.h>

#import <Common/DPlatformDefines.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEGraphicsUtils.h>

#import "DEViewerView.h"

NS_ASSUME_NONNULL_BEGIN

/// Get the region that needs to be recorded based on the sourceConfig
/// This method also returns the true size of the video in pixels not points in the second and third parameter of the tuple (width and height in that order)
/// @param viewerView to determine the size of the view we're about to capture.
/// @param sourceConfig is a struct that contains the rules of what section we want to capture, for example the whole screen or just the Device.
static std::tuple<NSRect, size_t, size_t> regionToBeRecorded(DEViewerView *const viewerView,
                                                             const DERecordSourceConfig &sourceConfig)
{
  // Determine the frame of the device screen
  NSRect recordingRect = NSZeroRect;
  // For screen rect we only need the size, position must be 0,0
  // because we are operating only on that screen. macOS on multiple screens adds offsets to position but that's only useful if trying to capture all screens as one, but that's not what we need to do here.
  const NSRect screenRect = {NSZeroPoint, viewerView.window.frame.size};

  DERecordSource source = sourceConfig.source;

  // If hands are showing, force record full screen to avoid clipping.
  if (source == DERecordSourceDeviceAndScreen && viewerView.showHand) {
    source = DERecordSourceFullScreen;
  }

  switch (source) {
    case DERecordSourceScreenOnly:
      recordingRect = [viewerView convertRect:viewerView.screenRect toView:nil];
      break;

    case DERecordSourceDeviceAndScreen: {
      recordingRect = [viewerView convertRect:viewerView.deviceRect toView:nil];

      // The renderedPadding from the viewerView should fit on screen, but if it somehow doesn't, we
      // will end up being unable to record the full size and the end result will be stretched to
      // fit the video, causing the video to look squished or stretched.
      CGFloat devicePadding = viewerView.renderedPadding;
      devicePadding = MIN(devicePadding, CGRectGetMinX(recordingRect) - CGRectGetMinX(screenRect)); // left
      devicePadding = MIN(devicePadding, CGRectGetMaxX(screenRect) - CGRectGetMaxX(recordingRect)); // right
      devicePadding = MIN(devicePadding, CGRectGetMinY(recordingRect) - CGRectGetMinY(screenRect)); // bottom
      devicePadding = MIN(devicePadding, CGRectGetMaxY(screenRect) - CGRectGetMaxY(recordingRect)); // top

      DEEdgeInsets paddingInsets = DEEdgeInsetsMakeWithSameInset(-devicePadding);
      recordingRect = DEEdgeInsetsInsetRect(recordingRect, paddingInsets);
      break;
    }

    case DERecordSourceFullScreen:
      recordingRect = screenRect;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DERecordSource, source);
      break;
  }

  // AVCaptureScreenInput always captures frames at the resolution of the screen.
  // Setting captureScreenInput.scaleFactor doesn't seem to change the size of the CMSampleBuffers
  CGFloat captureScale = viewerView.window.backingScaleFactor;

  size_t width = (size_t)floor(recordingRect.size.width * captureScale);
  size_t height = (size_t)floor(recordingRect.size.height * captureScale);

  // Snap to even numbers for best results per AVVideoWidthKey/AVVideoHeightKey documentation.
  if (width % 2 == 1) {
    width--;
    recordingRect.size.width = (CGFloat)width / captureScale;
  }
  if (height % 2 == 1) {
    height--;
    recordingRect.size.height = (CGFloat)height / captureScale;
  }

  return std::make_tuple(recordingRect, width, height);
}

static NSError *_createRecorderError(NSString *description)
{
  return [NSError errorWithDomain:@"com.meta.origami.recordingSession"
                             code:0
                         userInfo:@ {
                           NSLocalizedRecoverySuggestionErrorKey : description,
                           NSLocalizedDescriptionKey : @"Recording Session",
                         }];
}

@interface DEMovieFileScreenRecorder () <AVCaptureFileOutputRecordingDelegate, AVCaptureFileOutputDelegate>
@property (nullable, nonatomic, copy) void (^completion)(NSError *_Nullable error, NSURL *_Nullable fileURL);
@property (nullable, nonatomic, copy) void (^sessionReadyBlock)(NSError *_Nullable error);
@end

@implementation DEMovieFileScreenRecorder {
  AVCaptureSession *_captureSession;
  AVCaptureMovieFileOutput *_movieFileOutput;
  dispatch_queue_t _sessionQueue;
  NSDictionary *_screenDescription;
  NSRect _recordingRect;
  BOOL _capturesCursor;
  DERecordSourceConfig _sourceConfig;
  BOOL _shouldStartRecording;
}

- (instancetype)initWithViewerView:(DEViewerView *)viewerView
                            device:(DEDeviceInfo *)device
                      sourceConfig:(const DERecordSourceConfig &)sourceConfig
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _sessionQueue = dispatch_queue_create("com.meta.origami.recordingSessionQueue", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_sessionQueue);

  _screenDescription = [viewerView.window.screen deviceDescription];
  NSRect recordingRect = NSZeroRect;
  std::tie(recordingRect, std::ignore, std::ignore) = regionToBeRecorded(viewerView, sourceConfig);
  _recordingRect = recordingRect;
  _capturesCursor = device.mouseInput;
  _sourceConfig = sourceConfig;

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(sessionReady:)
                                               name:AVCaptureSessionDidStartRunningNotification
                                             object:nil];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(sessionRuntimeError:)
                                               name:AVCaptureSessionRuntimeErrorNotification
                                             object:nil];

  _shouldStartRecording = NO;

  return self;
}

- (BOOL)_configureSession:(NSError **)error
{
  DEReportMustFixIfNotOnMarkedQueue(_sessionQueue);
  // Create The Session
  _captureSession = [AVCaptureSession new];
  _captureSession.sessionPreset = DERecordingQualityToAVSessionPreset(_sourceConfig.quality);

  // Create and Configure the Screen Input
  CGDirectDisplayID screenID = [[_screenDescription objectForKey:@"NSScreenNumber"] unsignedIntValue];
  AVCaptureScreenInput *captureScreenInput = [[AVCaptureScreenInput alloc] initWithDisplayID:screenID];
  captureScreenInput.capturesCursor = _capturesCursor;

  [captureScreenInput setCropRect:_recordingRect];
  [captureScreenInput setMinFrameDuration:CMTimeMake(1, 60)];

  if ([_captureSession canAddInput:captureScreenInput]) {
    [_captureSession addInput:captureScreenInput];
  } else {
    *error = _createRecorderError(@"Failed to setup capture session for screen recording.");
    DEReportMustFix(@"%@", *error);
    return NO;
  }

  // Set the Output
  _movieFileOutput = [[AVCaptureMovieFileOutput alloc] init];
  if ([_captureSession canAddOutput:_movieFileOutput]) {
    [_captureSession addOutput:_movieFileOutput];
    _movieFileOutput.delegate = self;
  } else {
    *error = _createRecorderError(@"Failed to setup capture session for screen recording.");
    DEReportMustFix(@"%@", *error);
    return NO;
  }

  [_movieFileOutput setOutputSettings:@{AVVideoCodecKey : DERecordCodecToAVCodecType(_sourceConfig.codec)}
                        forConnection:[_movieFileOutput connectionWithMediaType:AVMediaTypeVideo]];

  // Configure Audio Input if needed
  AVCaptureDeviceInput *audioInput = nil;
  if (_sourceConfig.audioDeviceID) {
    AVCaptureDevice *audioDevice = [AVCaptureDevice deviceWithUniqueID:_sourceConfig.audioDeviceID];
    if (audioDevice) {
      NSError *audioDeviceError = nil;
      audioInput = [AVCaptureDeviceInput deviceInputWithDevice:audioDevice error:&audioDeviceError];
      if (!audioInput) {
        DEReportMustFix(@"Failed to get audio input for specified audio device for screen recording.");
        // NOTE: If the desired audio source is not available for some reason, we will still record.
      }
    }
  }

  // If we have an audio input, then configure it.
  if (audioInput) {
    if ([_captureSession canAddInput:audioInput]) {
      [_captureSession addInput:audioInput];
    } else {
      *error = _createRecorderError(@"Failed to add audio input for specified audio device for screen recording.");
      DEReportMustFix(@"%@", *error);
      return NO;
    }
  }

  // This method is blocking and takes a while, this is the reason to call it from another queue to avoid blocking the main.
  [_captureSession startRunning];

  return YES;
}

- (void)prepareForRecording:(void (^)(NSError *_Nullable error))completionBlock
{
  self.sessionReadyBlock = completionBlock;
  auto __weak weakSelf = self;
  dispatch_async(_sessionQueue, ^{
    NSError *error = nil;
    [weakSelf _configureSession:&error];
    if (error) {
      DESafeCallBlock(completionBlock, error);
    }
  });
}

- (void)willStartCapture
{
  if (_movieFileOutput.recording) {
    DEReportMustFix(@"Already recording, so should not want to start capturing.");
  } else if (_shouldStartRecording) {
    DEReportMustFix(@"Already knows to start capture, so should not want to start capturing.");
  } else {
    _shouldStartRecording = YES;
  }
}

- (void)startCaptureToURL:(NSURL *)outputURL
{
  // Only capture if we were told to start recording and that hasn't been cleared
  // by a stop in the meantime.
  if (_shouldStartRecording) {
    _shouldStartRecording = NO; // Clear as we will start recording.
  } else {
    return;
  }

  self.completion = nil;

  [_movieFileOutput startRecordingToOutputFileURL:outputURL recordingDelegate:self];
}

- (void)completeCaptureWithCompletion:(void (^)(NSError *_Nullable, NSURL *_Nullable))completion
{
  if (_shouldStartRecording) {
    // This was stopped before it even started, so bail and call completion.
    _shouldStartRecording = NO;
    NSError *error = _createRecorderError(@"Stopped recording before any frames were captured. Please try again.");
    DESafeCallBlock(completion, error, nil);
  } else if (_movieFileOutput.recording) {
    // Recording and we want to stop, so store completion and tell it to stop.
    self.completion = completion;
    [_movieFileOutput stopRecording];
  } else {
    // Not about to record and not recording, so just stop.
    NSError *error = _createRecorderError(@"Unknown issue recording. Please try again.");
    DESafeCallBlock(completion, error, nil);
  }
}

#pragma mark - AVCaptureSession Notifications

// There might be other capture sessions going on Origami (the regular camera patch for example)
// We need to make sure this notification when the session is ready correspond to the one related to the screen recording.
- (BOOL)sessionNotificationComesFromScreenRecording:(NSNotification *)notification
{
  return [notification.object isEqual:_captureSession];
}

- (void)sessionRuntimeError:(NSNotification *)notification
{
  if (![self sessionNotificationComesFromScreenRecording:notification]) {
    return;
  }

  NSError *err = DESafeCastToClass(notification.userInfo[AVCaptureSessionErrorKey], NSError);
  DESafeCallBlock(self.sessionReadyBlock, err);
}

- (void)sessionReady:(NSNotification *)notification
{
  if (![self sessionNotificationComesFromScreenRecording:notification]) {
    return;
  }

  DESafeCallBlock(self.sessionReadyBlock, nil);
}

#pragma mark - AVCaptureFileOutputDelegate

- (BOOL)captureOutputShouldProvideSampleAccurateRecordingStart:(nonnull AVCaptureOutput *)output
{
  return YES;
}

- (void)captureOutput:(AVCaptureFileOutput *)output
  didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
         fromConnection:(AVCaptureConnection *)connection
{
  // no-op
}

#pragma mark - AVCaptureFileOutputRecordingDelegate

- (void)captureOutput:(nonnull AVCaptureFileOutput *)output
  didFinishRecordingToOutputFileAtURL:(nonnull NSURL *)outputFileURL
                      fromConnections:(nonnull NSArray<AVCaptureConnection *> *)connections
                                error:(nullable NSError *)error
{
  auto __weak weakSelf = self;
  dispatch_async(_sessionQueue, ^{
    if (auto strongSelf = weakSelf) {
      [strongSelf->_captureSession stopRunning];
    }
  });

  // We need to wait for this delegate before calling the completion handler.
  DESafeCallBlock(self.completion, error, outputFileURL);
}

@end

NS_ASSUME_NONNULL_END
