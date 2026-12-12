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

#import "DRStreamController.h"

#import <DeviceClient/worldtracking/IWorldTrackingManager.h>
#import <Renderer/DRMediaCapture.h>
#import <Renderer/DRMediaManagerImpl.h>
#import <diamond/MediaCore/DRPixelBuffer.h>
#import <diamond/MediaCore/VideoBuffImage.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/media_capture.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRStreamController {
  DRMediaCapture *_mediaCapture;
  id<DRMediaManager> _mediaManager;
  std::shared_ptr<diamond::client::worldtracking::IWorldTrackingManager> _worldTrackingManager;
}

- (instancetype)initWithMediaCapture:(nullable DRMediaCapture *)mediaCapture
                        mediaManager:(nullable id<DRMediaManager>)mediaManager
                worldTrackingManager:
                  (std::shared_ptr<diamond::client::worldtracking::IWorldTrackingManager>)worldTrackingManager
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _mediaCapture = mediaCapture;
  _mediaManager = mediaManager;
  _worldTrackingManager = worldTrackingManager;
  return self;
}

/// A Stream Identifier might need to change depending certain circumstances
/// For example:
/// We have a front camera stream, but the renderer requesting it is not primary, then we need to return a different stream id.
- (DRIdentifier)_properStreamIdentifier:(DRIdentifier)streamID
{
  if (!_mediaCapture && [self _isCameraStream:streamID]) {
    return diamond::engine::cameraVideoStreamRemoteID;
  }
  return streamID;
}

#pragma mark - Determine the type of Stream

- (BOOL)isStream:(DRIdentifier)streamID
{
  // Check if it's one of the fixed streams identifiers (camera and error)
  if (diamond::engine::identifierIsVideoStreamState(streamID)) {
    return YES;
  }

  return NO;
}

- (BOOL)isErrorStream:(DRIdentifier)streamIdentifier
{
  const auto streamID = [self _properStreamIdentifier:streamIdentifier];
  // If it's a fixed stream but not any of the cameras or world tracking, then is an error stream.
  return (diamond::engine::identifierIsVideoStreamState(streamID) && ![self _isCameraStream:streamID] &&
          ![self isWorldTrackingCameraStream:streamID]);
}

// method to avoid mutal recursion between isCameraStream and _properStreamIdentifier
- (BOOL)_isCameraStream:(DRIdentifier)streamID
{
  return (streamID == diamond::engine::cameraVideoStreamRearCameraID ||
          streamID == diamond::engine::cameraVideoStreamFrontCameraID);
}

- (BOOL)isCameraStream:(DRIdentifier)streamIdentifier
{
  const auto streamID = [self _properStreamIdentifier:streamIdentifier];
  return [self _isCameraStream:streamID];
}

- (BOOL)isWorldTrackingCameraStream:(DRIdentifier)streamID
{
  return streamID == diamond::engine::worldTrackingCameraStreamID;
}

- (void)setWorldTrackingViewportSize:(CGSize)size
{
  if (_worldTrackingManager) {
    _worldTrackingManager->setViewportSize(size.width, size.height);
  }
}

#pragma mark - Images

- (nullable CIImage *)coreImageFromStreamID:(DRIdentifier)streamID
{
  if ([self isCameraStream:streamID]) {
    return [_mediaCapture lastCoreImageFromStreamID:streamID];
  } else if ([self isWorldTrackingCameraStream:streamID]) {
    if (_worldTrackingManager) {
      return _worldTrackingManager->videoBuffImage()->coreImage();
    }

    return nil;
  }

  return nil;
}

- (std::shared_ptr<diamond::media::DRPixelBuffer>)pixelBufferFromStream:(DRIdentifier)streamID
{
  if ([self isCameraStream:streamID]) {
    return [_mediaCapture lastPixelBufferFromStreamID:streamID];
  } else if ([self isWorldTrackingCameraStream:streamID]) {
    if (_worldTrackingManager) {
      return _worldTrackingManager->videoBuffImage()->pixelBuffer();
    }
    return nullptr;
  } else if (const auto imagePixelBuffer = [_mediaManager pixelBufferFromImageID:streamID]) {
    return imagePixelBuffer;
  }

  return nullptr;
}

@end

NS_ASSUME_NONNULL_END
