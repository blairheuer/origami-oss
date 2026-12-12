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

#import "DRVideoLayer.h"

#import <CoreImage/CoreImage.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <RendererBase/DRContentMode.h>
#import <Utils/DSetterDefines.h>
#import <diamond/MediaCore/DRPixelBuffer.h>
#import <diamond/foundation/layer_defaults.h>
#import <diamond/foundation/media_capture.h>

#import "DRAVPlayerLayer.h"
#import "DRCAMetalLayer.h"
#import "DRImageDetector.h"
#import "DRStreamController.h"
#import "DRStreamErrorLayer.h"

@interface DRVideoLayer ()

@property (nonatomic, readonly, strong) DRStreamErrorLayer *streamErrorLayer;
@property (nonatomic, readonly, strong) DRCAMetalLayer *streamLayer;
@property (nonatomic, assign) CGSize naturalSize;
@end

@implementation DRVideoLayer

@synthesize playerLayer = _playerLayer;
@synthesize streamLayer = _streamLayer;
@synthesize streamErrorLayer = _streamErrorLayer;
@synthesize naturalSize = _naturalSize;

// Prevent actions on our sublayers
+ (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event
{
  return (id)[NSNull null];
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.delegate = (id<CALayerDelegate>)self.class;
  self.contentMode = diamond::engine::LayerDefaults::CONTENT_MODE_ENUM;
  _naturalSize = CGSizeMake(1920, 1080);

  return self;
}

- (CGSize)updateForStream:(DRIdentifier)streamIdentifier
         streamController:(DRStreamController *)streamController
                   freeze:(BOOL)freeze
                    scale:(CGFloat)scale
{
  // Default natural size to a device orientation since we don't have an actual capture session
  // to determine it from in most cases. This is a work in progress.
  CGSize naturalSize = CGSizeMake(1920, 1080);

  if ([streamController isErrorStream:streamIdentifier]) {
    self.streamErrorLayer.streamIdentifier = streamIdentifier;
    self.streamErrorLayer.contentsScale = scale;
  } else if (!freeze) {
    if ([_imageDetector needsImageDetectionForLayerPath:self.dr_patchIndexPath]) {
      if (auto cimage = [streamController coreImageFromStreamID:streamIdentifier]) {
        [_imageDetector runDetectorOnImage:cimage forLayerPath:self.dr_patchIndexPath];
      }
    }

    auto pixelBuffer = [streamController pixelBufferFromStream:streamIdentifier];
    if (pixelBuffer != nullptr) {
      naturalSize = diamond::toCGSize(pixelBuffer->size());
      [self.streamLayer updateImageBuffer:std::move(pixelBuffer)];

      if ([streamController isWorldTrackingCameraStream:streamIdentifier]) {
        CGSize layerSize = self.bounds.size;
        if (!CGSizeEqualToSize(layerSize, CGSizeZero)) {
          [streamController setWorldTrackingViewportSize:layerSize];
        }
      }
    }
  }

  if (!freeze) {
    self.naturalSize = naturalSize;
  }

  return naturalSize;
}

- (DRAVPlayerLayer *)playerLayer
{
  [self _removeStreamLayer];
  [self _removeStreamErrorLayer];

  if (!_playerLayer) {
    _playerLayer = [[DRAVPlayerLayer alloc] init];
    _playerLayer.videoGravity = DRContentModeToVideoGravity(self.contentMode);
    _playerLayer.delegate = (id<CALayerDelegate>)self.class;
    _playerLayer.associatedLayerPath = self.dr_patchIndexPath;
    _playerLayer.imageDetector = self.imageDetector;
    [self addSublayer:_playerLayer];
  }

  return _playerLayer;
}

- (void)_removePlayerLayer
{
  [_playerLayer removeFromSuperlayer];
  _playerLayer = nil;
}

- (DRCAMetalLayer *)streamLayer
{
  [self _removePlayerLayer];
  [self _removeStreamErrorLayer];

  if (!_streamLayer) {
    _streamLayer = [[DRCAMetalLayer alloc] init];
    _streamLayer.delegate = (id<CALayerDelegate>)self.class;
    [self addSublayer:_streamLayer];
  }

  return _streamLayer;
}

- (nullable DRImage *)snapshot
{
  if (_playerLayer) {
    return _playerLayer.snapshot;
  }
  if (_streamLayer) {
    return _streamLayer.snapshot;
  }

  return nil;
}

- (void)_removeStreamLayer
{
  [_streamLayer removeFromSuperlayer];
  _streamLayer = nil;
}

- (CALayer *)streamErrorLayer
{
  [self _removeStreamLayer];
  [self _removePlayerLayer];

  if (!_streamErrorLayer) {
    _streamErrorLayer = [DRStreamErrorLayer layer];
    _streamErrorLayer.delegate = (id<CALayerDelegate>)self.class;
    [self addSublayer:_streamErrorLayer];
  }

  return _streamErrorLayer;
}

- (void)_removeStreamErrorLayer
{
  [_streamErrorLayer removeFromSuperlayer];
  _streamErrorLayer = nil;
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  _playerLayer.frame = self.bounds;
  [self _updateStreamLayerSize];
  _streamErrorLayer.frame = self.bounds;
}

- (void)setContentMode:(diamond::engine::ContentMode)contentMode
{
  DSetterReturnIfSameValue(_contentMode, contentMode)

    _contentMode = contentMode;

  _playerLayer.videoGravity = DRContentModeToVideoGravity(_contentMode);
  [self _updateStreamLayerSize];
}

- (void)setNaturalSize:(CGSize)naturalSize
{
  if (CGSizeEqualToSize(_naturalSize, naturalSize)) {
    return;
  }

  _naturalSize = naturalSize;
  [self _updateStreamLayerSize];
}

- (void)_updateStreamLayerSize
{
  if (CGSizeEqualToSize(CGSizeZero, _naturalSize) || CGSizeEqualToSize(CGSizeZero, self.bounds.size)) {
    return;
  }
  const CGRect currentFrame = _streamLayer.frame;
  const CGRect proposedFrame = DRRectFromSizeWithContentMode(_naturalSize, self.bounds.size, _contentMode);
  if (!CGRectEqualToRect(currentFrame, proposedFrame)) {
    _streamLayer.frame = proposedFrame;
  }
}

@end
