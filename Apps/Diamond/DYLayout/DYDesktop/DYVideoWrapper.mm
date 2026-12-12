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

#import "DYVideoWrapper.h"

#import <AVFoundation/AVFoundation.h>

#import <Utils/DSetterDefines.h>
#import <diamond/utils/math.h>

@implementation DYVideoWrapper {
  AVPlayerLayer *_playerLayer;
  // We will use the player as a mask of the color if playerIsColorMask = YES
  CALayer *_colorLayer;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _playerLayer = [AVPlayerLayer new];
  _playerLayer.backgroundColor = NSColor.clearColor.CGColor;
  _playerLayer.videoGravity = kCAGravityCenter;
  _playerLayer.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _playerLayer.player = _player;
  [self.layer addSublayer:_playerLayer];
  return self;
}

- (void)setPlayer:(AVPlayer *)player
{
  DSetterReturnIfEqualObjects(_player, player);
  _player = player;
  _playerLayer.player = player;
}

- (void)setVideoGravity:(AVLayerVideoGravity)videoGravity
{
  _playerLayer.videoGravity = videoGravity;
}

- (AVLayerVideoGravity)videoGravity
{
  return _playerLayer.videoGravity;
}

#pragma mark - Color Mask

- (void)setPlayerIsColorMask:(BOOL)playerIsColorMask
{
  DSetterReturnIfSameValue(_playerIsColorMask, playerIsColorMask);
  _playerIsColorMask = playerIsColorMask;
  if (playerIsColorMask) {
    if (!_colorLayer) {
      _colorLayer = [CALayer new];
      _colorLayer.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    }
    [_playerLayer removeFromSuperlayer];
    _colorLayer.mask = _playerLayer;
    [self.layer addSublayer:_colorLayer];
  } else {
    [_colorLayer removeFromSuperlayer];
    _colorLayer.mask = nil;
    [self.layer addSublayer:_playerLayer];
  }
}

- (void)setColor:(NSColor *)color duration:(NSTimeInterval)duration
{
  CGColorRef currentColor = _colorLayer.presentationLayer.backgroundColor;
  CGColorRef toColor = color.CGColor;
  NSString *const animationKey = @"color-fade";
  // Remove any current color animation
  [_colorLayer removeAnimationForKey:animationKey];
  if (diamond::comparisons::isEqual(duration, 0)) {
    _colorLayer.backgroundColor = toColor;
    return;
  }
  CABasicAnimation *const fadeAnimation = [CABasicAnimation animationWithKeyPath:@"backgroundColor"];
  fadeAnimation.fromValue = (__bridge id)currentColor;
  fadeAnimation.toValue = (__bridge id)toColor;
  fadeAnimation.duration = duration;
  _colorLayer.backgroundColor = toColor;
  [_colorLayer addAnimation:fadeAnimation forKey:animationKey];
}

@end
