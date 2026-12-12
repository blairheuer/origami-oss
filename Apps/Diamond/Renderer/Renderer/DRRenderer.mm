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

#import "DRRenderer.h"
#import "DRRenderer+EngineBridge.h"

#import <chrono>

#import <AVFoundation/AVFoundation.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Renderer/DRCTScan.h>
#import <Renderer/DREvaluator.h>
#import <RendererBase/DRIdentifier.h>
#import <RendererBase/DRMediaManager.h>
#import <Utils/DDefines.h>
#import <Utils/DSetterDefines.h>
#import <diamond/foundation/device_orientation.h>

#import "DRDisplayLink.h"
#import "DRLocationManager.h"
#import "DRRendererEngineBridge.h"
#import "DRRendererInfo.h"
#import "DRTimedAction.h"

using diamond::toNSString;

NS_ASSUME_NONNULL_BEGIN

@implementation DRRenderer {
  diamond::engine::RendererBrowserInfo _wireInfo;
  BOOL _addedToDisplayLink;

  diamond::engine::PatchIndexPath _editingTextLayerPath;

  // Paused is always set from the RendererQueue, but it is often read from
  // other threads, such as the display link when stepping a frame.
  std::atomic<BOOL> _paused;

  // Tracked actions might be mutated from the background displayLink thread,
  // so they must be protected with this lock.
  std::mutex _trackedActionsMutex;
  NSMutableArray<DRTimedAction *> *_trackedActions;

  diamond::engine::DeviceOrientation _deviceOrientation;
  diamond::engine::InterfaceOrientation _interfaceOrientation;
  diamond::engine::InterfaceOrientationMask _supportedInterfaceOrientations;
  diamond::engine::InterfaceOrientation _defaultInterfaceOrientation;
  diamond::engine::DeviceOrientationMask _supportedDeviceOrientations;

  BOOL _shouldHandleMediaPlaybackAndCapture;
}

- (DRView *)outputView
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return nil;
}

- (BOOL)outputViewSupportsNativeInteraction
{
  return NO;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _screenScale = 2.0;
  _shouldRasterize = YES;
  _isPreview = NO;
  _shouldHandleMediaPlaybackAndCapture = NO;

  _deviceOrientation = diamond::engine::DeviceOrientationInvalid;
  _interfaceOrientation = diamond::engine::InterfaceOrientationInvalid;
  _supportedInterfaceOrientations = diamond::engine::InterfaceOrientationMask::InterfacePortraitMask;
  _defaultInterfaceOrientation = diamond::engine::InterfaceOrientationInvalid;

  return self;
}

- (BOOL)isRunning
{
  return _addedToDisplayLink && !_paused;
}

- (void)setShouldHandleMediaPlaybackAndCapture:(BOOL)shouldHandleMediaPlaybackAndCapture
{
  _shouldHandleMediaPlaybackAndCapture = shouldHandleMediaPlaybackAndCapture;
}

- (BOOL)shouldHandleMediaPlaybackAndCapture
{
  return _shouldHandleMediaPlaybackAndCapture;
}

- (void)setPaused:(BOOL)paused
{
  // This is an atomic way to update and determine if it changed. Probably overkill because
  // this setter should always be called on the renderQueue. It is atomic to handle
  // multithreaded reads.
  const BOOL wasPaused = _paused.exchange(paused);
  if (wasPaused == paused) {
    return;
  }

  if (_addedToDisplayLink && paused) {
    // When pausing the renderer, execute one more frame to notify media on the state change.
    [self.evaluator stepFrameForRenderers:@[ self ] completion:nil frameWasDroppedButCanStepNow:nil];
  }
}

- (BOOL)paused
{
  return _paused;
}

- (void)startRunning
{
  if (_addedToDisplayLink) {
    return;
  }

  [_evaluator.rendererEngineBridge rendererWillStartRunning];

  _addedToDisplayLink = YES;
  [[DRDisplayLink sharedDisplayLink] addRenderer:self];
}

- (void)stopRunning
{
  if (!_addedToDisplayLink) {
    return;
  }

  [_evaluator.rendererEngineBridge rendererWillStopRunning];

  _addedToDisplayLink = NO;
  [[DRDisplayLink sharedDisplayLink] removeRenderer:self];
}

- (void)tearDown
{
}

- (BOOL)isReady
{
  // By default this is always true, but subclasses should override this property and return YES only when they are in a safe state to accept changes.
  return YES;
}

- (void)setReadinessCompletionHandler:(void (^_Nullable)(void))readinessCompletionHandler
{
  _readinessCompletionHandler = [readinessCompletionHandler copy];
  // If by this point is already ready, then call the block immediately.
  if (self.isReady) {
    readinessCompletionHandler();
    _readinessCompletionHandler = nil;
  }
}

- (const diamond::engine::TimedAssetInfoMap)timedAssetInfos
{
  DEReportMustFix(@"Must implement this method in your renderer");
  return {};
}

- (const diamond::engine::MapViewOutputMap)mapViewOutputs
{
  return {};
}

- (const diamond::engine::AudioMeteringInfoMap)audioMeteringInfos
{
  DEReportMustFix(@"Must implement this method in your renderer");
  return {};
}

- (const diamond::engine::AudioStreamingInfoMap)audioStreamingInfos
{
  DEReportMustFix(@"Must implement this method in your renderer");
  return {};
}

- (const diamond::engine::DetectedFeatureMap)detectedFeatures
{
  DEReportMustFix(@"Must implement this method in your renderer");
  return {};
}

- (void)updateInfo:(diamond::engine::RendererBrowserInfo)info
{
  if (_wireInfo == info) {
    return;
  }
  _wireInfo = info;
  _info =
    [[DRRendererInfo alloc] initWithShowBrowserChrome:info.showBrowserChrome
                                     enableBackButton:info.enableBackButton
                                  enableForwardButton:info.enableForwardButton
                                       addressBarText:[NSString stringWithUTF8String:info.addressBarText.c_str()]];

  [self.delegate renderer:self updatedInfo:_info];
}

- (void)requestsHaveFinishedForFrame:(int64_t)frameNumber
{
  [_evaluator.rendererEngineBridge requestDesiredResourceForMediaManager:self.mediaManager];
  [_delegate renderer:self didRenderFrameNumber:frameNumber];
}

- (void)evaluatorDidSendFrameRequests
{
  // Ignored
}

- (BOOL)needsRendererReset
{
  return NO;
}

- (void)updateWithEngineFrameNumber:(int64_t)frameNumber
{
  // Use the last frame number as the last processed frame if this is a later frame.
  // Otherwise, we are likely restarting and should reset the last processed frame.
  if (frameNumber > _frameNumber) {
    _lastProcessedFrame = _frameNumber;
  } else {
    _lastProcessedFrame = 0;
  }

  _frameNumber = frameNumber;
}

- (diamond::engine::FrameNumber)nextFrameNumber
{
  return _frameNumber + 1;
}

- (void)updateTextField:(const diamond::engine::RendererTextInputStatus &)rl
{
  const diamond::engine::PatchIndexPath &editingTextLayerPath = rl.editingTextLayerPath;

  if (_editingTextLayerPath != editingTextLayerPath) {
    // If we already had a text layer editing but the new editing layer is empty we just end it.
    // when both editing layers aren't empty means we're just switching to a different input.
    // finally the last case is just start the text editing.
    if (!_editingTextLayerPath.empty() && editingTextLayerPath.empty()) {
      [self.textInputDelegate renderer:self endedTextEditingForLayerPath:_editingTextLayerPath];
    } else if (!_editingTextLayerPath.empty() && !editingTextLayerPath.empty()) {
      [self.textInputDelegate renderer:self
        switchTextEditingInputFromLayer:_editingTextLayerPath
                                toLayer:editingTextLayerPath
                           startingText:toNSString(rl.currentText)
                              multiLine:false
                           keyboardType:rl.keyboard
                                  theme:rl.theme
                      spellcheckEnabled:rl.spellcheck];
    } else {
      [self.textInputDelegate renderer:self
              beganTextEditingWithText:toNSString(rl.currentText)
                             multiLine:false
                          keyboardType:rl.keyboard
                                 theme:rl.theme
                     spellcheckEnabled:rl.spellcheck
                          forLayerPath:editingTextLayerPath];
    }
  } else if (!editingTextLayerPath.empty()) {
    // Updating text
    [self.textInputDelegate renderer:self
                   updateEditingText:toNSString(rl.currentText)
                        forLayerPath:editingTextLayerPath];
  }

  _editingTextLayerPath = editingTextLayerPath;
}

- (void)updateDeviceOrientationState:(const diamond::engine::DeviceOrientationState &)deviceOrientationState
{
  // default device orientation
  if (_defaultInterfaceOrientation != deviceOrientationState.defaultInterfaceOrientation) {
    _defaultInterfaceOrientation = deviceOrientationState.defaultInterfaceOrientation;
    [self.delegate renderer:self updatedDefaultInterfaceOrientation:_defaultInterfaceOrientation];
  }

  // device orientation
  if (_deviceOrientation != deviceOrientationState.deviceOrientation) {
    _deviceOrientation = deviceOrientationState.deviceOrientation;
    [self.delegate renderer:self updatedDeviceOrientation:_deviceOrientation];
  }

  // supported interface orientations
  if (_supportedInterfaceOrientations != deviceOrientationState.supportedInterfaceOrientations) {
    _supportedInterfaceOrientations = deviceOrientationState.supportedInterfaceOrientations;
    [self.delegate renderer:self updatedSupportedInterfaceOrientations:_supportedInterfaceOrientations];
  }

  // interface orientation
  if (_interfaceOrientation != deviceOrientationState.interfaceOrientation) {
    _interfaceOrientation = deviceOrientationState.interfaceOrientation;
    [self.delegate renderer:self updatedInterfaceOrientation:_interfaceOrientation];
  }

  // supported device orientations
  if (_supportedDeviceOrientations != deviceOrientationState.supportedDeviceOrientations) {
    _supportedDeviceOrientations = deviceOrientationState.supportedDeviceOrientations;
    [self.delegate renderer:self updatedSupportedDeviceOrientations:_supportedDeviceOrientations];
  }
}

#pragma mark - DRMediaCaptureDelegate

// Note: this method is usually invoked on a background queue
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
   capturedImageData:(NSData *)imageData
           imageSize:(CGSize)imageSize
          resourceID:(DRIdentifier)resourceID
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum
{
  const diamond::engine::ResourceFile file = {
    .type = diamond::engine::ResourceFileType::MAIN,
    .data = std::vector<uint8_t>((uint8_t *)imageData.bytes, (uint8_t *)imageData.bytes + imageData.length),
    .cacheFileName = [NSString stringWithFormat:@"%llu.png", resourceID].UTF8String,
  };

  NSURL *const fileURL = [self.mediaManager cacheFileURLForResourceFile:file];
  [imageData writeToURL:fileURL atomically:YES];

  const diamond::engine::ImageResourceData image = diamond::engine::ImageResourceData {
    .width = imageSize.width,
    .height = imageSize.height,
    .scale = self.screenScale,
    .format = diamond::engine::ImageFormat::PNG,
    .file = file,
  };

  [self.mediaManager addImage:image forOpaque:resourceID];
  [self.evaluator.rendererEngineBridge uploadImage:image
                                        resourceID:resourceID
                                      recorderPath:recorderPath
                                 captureRequestNum:captureRequestNum];
}

// Note: this method is usually invoked on a background queue
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
     capturedVideoID:(DRIdentifier)resourceID
     toCacheFileName:(NSString *)cacheFileName
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum
{
  const diamond::engine::ResourceFile file = {
    .type = diamond::engine::ResourceFileType::MAIN,
    .data = std::vector<uint8_t>(),
    .cacheFileName = diamond::fromNSString(cacheFileName),
  };

  // Copy to keep around for the completion handler.
  const diamond::engine::PatchIndexPath copyRecorderPath = recorderPath;

  NSURL *const fileURL = [self.mediaManager fileURLForResourceFile:file];
  AVURLAsset *const asset = [AVURLAsset URLAssetWithURL:fileURL options:nil];
  [asset loadValuesAsynchronouslyForKeys:@[ @"tracks" ]
                       completionHandler:^{
                         AVAssetTrack *const track = [[asset tracksWithMediaType:AVMediaTypeVideo] firstObject];

                         // Determine size for preview image.
                         CGSize size = CGSizeApplyAffineTransform(track.naturalSize, track.preferredTransform);
                         size = CGSizeMake(fabs(size.width), fabs(size.height));

                         // Confirm that we recorded something!
                         const CMTime duration = track.asset.duration;
                         if (CMTimeCompare(duration, kCMTimeZero) == 0) {
                           DECReportMustFix(@"Attempted to capture video with zero duration.");
                           return;
                         }

                         // Generate a preview image for the video, using the middle of the video.
                         const CMTime midpoint = CMTimeMultiplyByRatio(duration, 1, 2);
                         AVAssetImageGenerator *const previewGenerator =
                           [[AVAssetImageGenerator alloc] initWithAsset:asset];
                         previewGenerator.appliesPreferredTrackTransform = YES;
                         CGImageRef gImage = [previewGenerator copyCGImageAtTime:midpoint actualTime:NULL error:NULL];
                         if (gImage == NULL) {
                           DECReportMustFix(@"Media capture failed to generate preview image, dropping capture.");
                           return;
                         }
#if TARGET_OS_IPHONE
                         UIImage *const image = [UIImage imageWithCGImage:gImage];
                         NSData *const previewImageData = UIImagePNGRepresentation(image);
#else
      NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithCGImage:gImage];
      [rep setSize:size];
      NSData *previewImageData = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@ {}];
#endif
                         CGImageRelease(gImage);

                         const diamond::engine::ResourceFile preview = {
                           .type = diamond::engine::ResourceFileType::PREVIEW,
                           .data = std::vector<uint8_t>((uint8_t *)previewImageData.bytes,
                                                        (uint8_t *)previewImageData.bytes + previewImageData.length),
                           .cacheFileName = [NSString stringWithFormat:@"%llu.preview.png", resourceID].UTF8String,
                         };

                         NSURL *const previewFileURL = [self.mediaManager cacheFileURLForResourceFile:preview];
                         [previewImageData writeToURL:previewFileURL atomically:YES];

                         const diamond::engine::VideoResourceData video = diamond::engine::VideoResourceData {
                           .width = static_cast<uint64_t>(size.width),
                           .height = static_cast<uint64_t>(size.height),
                           .container = diamond::engine::MediaContainer::MOV,
                           .duration = CMTimeGetSeconds(asset.duration),
                           .file = file,
                           .preview = preview,
                         };

                         [self.mediaManager addVideo:video forOpaque:resourceID];
                         [self.evaluator.rendererEngineBridge uploadVideo:video
                                                             videoFileURL:fileURL
                                                               resourceID:resourceID
                                                             recorderPath:copyRecorderPath
                                                        captureRequestNum:captureRequestNum];
                       }];
}

// Note: this method is usually invoked on a background queue
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
     capturedSoundID:(DRIdentifier)resourceID
     toCacheFileName:(NSString *)cacheFileName
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum
{
  const diamond::engine::ResourceFile file = {
    .type = diamond::engine::ResourceFileType::MAIN,
    .data = std::vector<uint8_t>(),
    .cacheFileName = diamond::fromNSString(cacheFileName),
  };

  // Copy to keep around for the completion handler.
  const diamond::engine::PatchIndexPath copyRecorderPath = recorderPath;

  NSURL *const fileURL = [self.mediaManager fileURLForResourceFile:file];
  AVURLAsset *const asset = [AVURLAsset URLAssetWithURL:fileURL options:nil];
  [asset loadValuesAsynchronouslyForKeys:@[ @"tracks" ]
                       completionHandler:^{
                         const diamond::engine::SoundResourceData sound = diamond::engine::SoundResourceData {
                           .container = diamond::engine::MediaContainer::MP3,
                           .duration = CMTimeGetSeconds(asset.duration),
                           .file = file,
                         };

                         [self.mediaManager addSound:sound forOpaque:resourceID];
                         [self.evaluator.rendererEngineBridge uploadSound:sound
                                                             soundFileURL:fileURL
                                                               resourceID:resourceID
                                                             recorderPath:copyRecorderPath
                                                        captureRequestNum:captureRequestNum];
                       }];
}

- (void)mediaCapture:(DRMediaCapture *)mediaCapture
  prepareSnapshotForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
                 recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
            captureRequestNum:(uint16_t)captureRequestNum
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)mediaCapture:(DRMediaCapture *)mediaCapture
  updateAudioMeteringInfo:(const std::optional<diamond::engine::AudioMeteringInfo> &)audioMeteringInfo
             recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)mediaCapture:(DRMediaCapture *)mediaCapture
  updateAudioStreamingInfo:(const std::optional<diamond::engine::AudioStreamingInfo> &)audioStreamingInfo
              recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (NSURL *)fileURLForCacheFileName:(NSString *)cacheFileName
{
  return [self.mediaManager fileURLForCacheFileName:cacheFileName];
}

- (BOOL)mediaCapture:(DRMediaCapture *)mediaCapture
  needsAudioMeteringForRecorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return NO;
}

#pragma mark - Preview

- (void)getPreviewFromRoot:(void (^)(DRImage *_Nullable))finally
{
  DEReportMustFix(@"Must be overridden by subclasses");
  finally(nil);
}

- (void)getPreviewFromRootFirstSublayer:(void (^)(DRImage *_Nullable))finally
{
  DEReportMustFix(@"Must be overridden by subclasses");
  finally(nil);
}

- (void)drawPreviewInContext:(CGContextRef)context completion:(void (^)(void))completion
{
  DEReportMustFix(@"Must be overridden by subclasses");
  completion();
}

- (nullable DRImage *)imageFromLegacyLayerID:(DRIdentifier)legacyLayerID
                                       scale:(CGFloat)scale
                                     flipped:(BOOL)flipped
                               updateShadows:(BOOL)shadowNeedsUpdate
                        shouldPauseExecution:(BOOL)shouldPauseExecution
                                      opaque:(BOOL)opaque
                                     maxSize:(CGSize)maxSize
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return nil;
}

- (nullable DRImage *)imageFromLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
                                   scale:(CGFloat)scale
                                 flipped:(BOOL)flipped
                           updateShadows:(BOOL)shadowNeedsUpdate
                    shouldPauseExecution:(BOOL)shouldPauseExecution
                                  opaque:(BOOL)opaque
                                 maxSize:(CGSize)maxSize
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return nil;
}

- (CGSize)naturalSize
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return CGSizeZero;
}

- (nullable DRImage *)imageFromRendererWithScale:(CGFloat)scale
                                         flipped:(BOOL)flipped
                                   updateShadows:(BOOL)shadowNeedsUpdate
                            shouldPauseExecution:(BOOL)shouldPauseExecution
                                          opaque:(BOOL)opaque
                                         maxSize:(CGSize)maxSize
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return nil;
}

- (nullable DRImage *)compositedImageWithScale:(CGFloat)scale
{
  DEReportMustFix(@"Must be overridden by subclasses");
  return nil;
}

- (void)showVideoFramesOfRenderer:(DRRenderer *)renderer
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)showMapsOfRenderer:(DRRenderer *)renderer completion:(void (^)(void))completion
{
  DEReportMustFix(@"Must be overridden by subclasses");
  completion();
}

- (void)updateWithLayersResponse:(const diamond::engine::WireGetLayersResponse &)layersResponse
                     renderState:(const diamond::engine::RenderState &)renderState
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateWithSounds:(const diamond::engine::PlayingSounds &)sounds
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateWithHaptics:(const diamond::engine::ReadyAndPlayingHaptics &)sounds
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateWithMediaCaptures:(const diamond::engine::MediaCaptures &)mediaCaptures
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateWithImageDetectorRequests:
  (const folly::F14FastMap<diamond::engine::PatchIndexPath, diamond::engine::ImageDetectorRequest> &)
    imageDetectorRequests
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateWithAudioMeteringRequests:
  (const folly::F14FastSet<diamond::engine::PatchIndexPath> &)audioMeteringRequests
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateNeedsPhotoLibrary:(BOOL)needsPhotoLibrary
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateNeedsGPS:(BOOL)needsGPS
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateWithMouseCursor:(const diamond::engine::MouseCursorInfo &)mouseCursorInfo
{
}

- (void)updateOpenURL:(NSString *)urlString
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateRendererForPreview:(void (^)(void))completion
{
  // We step two frames. When the first one comes back the renderer will know which resources to request
  // and will request them. When the second one comes back those requested resources will be used.
  [self updateRendererForPreview:completion bySteppingNumberOfFrames:2];
}

- (void)updateRendererForPreview:(void (^)(void))completion bySteppingNumberOfFrames:(NSUInteger)framesToStep
{
  // If no more frames to step, then call completion and return.
  if (framesToStep == 0) {
    completion();
    return;
  }

  // Step one frame and call this method again with one less frame to step.
  [self.evaluator stepFrameForRenderers:@[ self ]
                             completion:^(BOOL) {
                               // Retaining self to make sure we keep this alive while stepping.
                               [self updateRendererForPreview:completion bySteppingNumberOfFrames:(framesToStep - 1)];
                             }
           frameWasDroppedButCanStepNow:nil];
}

- (void)trackAction:(DRTimedAction *)timedAction
{
  if (timedAction.state != DRTimedActionStateStarted && timedAction.state != DRTimedActionStateSentToEngine) {
    if (timedAction.state != DRTimedActionStateCancelled) {
      // Cancelled is okay, but any other state shouldn't be passed to this function
      DEReportMustFix(
        @"A timed action must be in state Started, SentToEngine or Cancelled before the Renderer can track it");
    }
    return;
  }

  {
    const std::lock_guard<std::mutex> g(_trackedActionsMutex);
    if (!_trackedActions) {
      _trackedActions = [NSMutableArray array];
    }
    [_trackedActions addObject:timedAction];
  }
}

- (void)markTimedActionsAsSentToEngine
{
  const std::lock_guard<std::mutex> g(_trackedActionsMutex);
  for (DRTimedAction *action in _trackedActions) {
    [action transitionToStateIfAppropriate:DRTimedActionStateSentToEngine];
  }
}

- (void)transferOwnershipOfTimedActionsAlreadySentToEngine:(NSMutableArray<DRTimedAction *> *)timedActions
{
  const std::lock_guard<std::mutex> g(_trackedActionsMutex);

  // Go through our tracked actions and figure out which ones to remove and which ones to keep
  [_trackedActions filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(DRTimedAction *_Nullable evaluatedObject,
                                                                              NSDictionary<NSString *, id> *) {
                     BOOL remove = NO;

                     if (evaluatedObject.state == DRTimedActionStateSentToEngine) {
                       [timedActions addObject:evaluatedObject];
                       // Remove this one because someone else owns it now
                       remove = YES;
                     } else if (evaluatedObject.state == DRTimedActionStateFinished ||
                                evaluatedObject.state == DRTimedActionStateCancelled) {
                       // These are finished. We don't need to transfer ownership, but we should still remove them
                       remove = NO;
                     }
                     return !remove;
                   }]];
}

#pragma mark - DRPhotoLibraryDelegate

- (void)photoLibraryHasBeenUpdated:(const diamond::engine::PhotoLibrary &)photoLibrary
{
  [self.evaluator threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
    input.photoLibrary = photoLibrary;
  }];
}

#pragma mark - DRLocationManagerDelegate

- (void)locationManager:(DRLocationManager *)locationManager
  locationInfoHasBeenUpdated:(diamond::engine::LocationInfo &)locationInfo
{
  [self.evaluator threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
    input.locationInfo = locationInfo;
  }];
}

@end

NS_ASSUME_NONNULL_END
