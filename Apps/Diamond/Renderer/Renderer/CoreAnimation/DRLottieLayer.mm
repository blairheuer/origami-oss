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

#import "DRLottieLayer.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <LottieInteropObjcSwift/LottieInteropObjcSwift-Swift.h>
#import <RendererBase/DRContentMode.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <diamond/foundation/layer_defaults.h>

@implementation DRLottieLayer {
  NSURL *_fileURL;
  LottieOrigamiLayer *_lottieLayer;
  NSInteger _loopCount;
  CGFloat _duration;
  CGFloat _currentTime;
  CGSize _naturalSize;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _duration = 0;
  _loopCount = 0;
  return self;
}

- (void)setFileURL:(NSURL *)fileURL withBackgroundQueue:(dispatch_queue_t)backgroundQueue
{
  if (_fileURL == fileURL || [_fileURL isEqual:fileURL]) {
    return;
  } else if (![fileURL isKindOfClass:[NSURL class]]) {
    return;
  }

  _fileURL = fileURL;

  if ([fileURL.pathExtension isEqualToString:@"jlottie"]) {
    // Handle JSON
    [self _createLottieLayerFromJSON:fileURL];
  } else {
    // Handle DotLottie
    [self _createLottieLayerFromDotLottie:fileURL withBackgroundQueue:backgroundQueue];
  }
}

- (void)layoutSublayers
{
  [super layoutSublayers];
  [self _updateKFLayerFrame];
}

- (void)setContentMode:(diamond::engine::ContentMode)contentMode
{
  DSetterReturnIfSameValue(_contentMode, contentMode);
  _contentMode = contentMode;
  [self setNeedsLayout];
}

- (void)_updateKFLayerFrame
{
  if (!_lottieLayer || CGSizeEqualToSize(CGSizeZero, _naturalSize) || CGSizeEqualToSize(CGSizeZero, self.bounds.size)) {
    return;
  }

  const CGRect proposedFrame = DRRectFromSizeWithContentMode(_naturalSize, self.bounds.size, _contentMode);
  const CGRect currentFrame = _lottieLayer.viewFrame;
  if (!CGRectEqualToRect(currentFrame, proposedFrame)) {
    _lottieLayer.viewFrame = proposedFrame;
  }
}

- (CFTimeInterval)currentTime
{
  return _lottieLayer.currentTime;
}

- (void)_removeLottieLayer
{
  if (_lottieLayer) {
    [_lottieLayer removeFromSuperlayer];
    _lottieLayer = nil;
  }
}

- (void)_createLottieLayerFromJSON:(NSURL *)fileURL
{
  [self _removeLottieLayer];

  NSInputStream *inputStream = [NSInputStream inputStreamWithURL:fileURL];
  if (!inputStream) {
    return;
  }
  [inputStream open];

  NSError *err;
  NSDictionary<id, NSString *> *lottieJSON = [NSJSONSerialization JSONObjectWithStream:inputStream
                                                                               options:0
                                                                                 error:&err];

  if (!lottieJSON || err) {
    return;
  }

  _lottieLayer = [[LottieOrigamiLayer alloc] initWithDictionary:lottieJSON error:&err];

  if (!_lottieLayer || err) {
    return;
  }

  _duration = _lottieLayer.duration;
  _naturalSize = _lottieLayer.size;

  // Gross: but the type is not well inferred from the swift inheritance.
  [self addSublayer:(CALayer *)_lottieLayer.mainLayer];
}

- (void)_finishCreatingLottieLayer:(DotLottieOrigami *)dotLottie
{
  // TODO: dotLottie files support multiple animations in one file, so we need to be able to pass the id of the animation here instead of just using the "default"
  _lottieLayer = [[LottieOrigamiLayer alloc] initWithLottieFile:dotLottie animationId:nil];

  _duration = _lottieLayer.duration;
  _naturalSize = _lottieLayer.size;

  // Gross: but the type is not well inferred from the swift inheritance.
  [self addSublayer:(CALayer *)_lottieLayer.mainLayer];
}

- (void)_createLottieLayerFromDotLottie:(NSURL *)fileURL withBackgroundQueue:(dispatch_queue_t)backgroundQueue
{
  [self _removeLottieLayer];

  auto __weak weakSelf = self;
  [DotLottieOrigami loadDottieFileAsyncWithFilepath:fileURL.path
                                      dispatchQueue:backgroundQueue
                                         completion:^(DotLottieOrigami *_Nullable dotLottie, NSError *_Nullable error) {
                                           if (dotLottie && !error) {
                                             dispatch_async(dispatch_get_main_queue(), ^{
                                               [weakSelf _finishCreatingLottieLayer:dotLottie];
                                             });
                                           }
                                         }];
}

#pragma mark - Play/Pause

- (void)setRate:(double)rate
{
  DSetterReturnIfSameValue(_rate, rate);
  _rate = rate;
  _lottieLayer.animationSpeed = rate;
}

- (BOOL)shouldPlay
{
  return (_loop || _loopCount == 0) && !_lottieLayer.isAnimationPlaying;
}

- (void)_updateLoopCount:(BOOL)completed
{
  if (completed) {
    _loopCount++;
  } else {
    _loopCount = 0;
  }
}

- (void)play
{
  if (self.shouldPlay) {
    auto __weak weakSelf = self;
    [_lottieLayer playWithCompletion:^(BOOL completed) {
      [weakSelf _updateLoopCount:completed];
    }];
  }
}

- (void)pause
{
  [_lottieLayer pause];
}

- (void)seekToTime:(CFTimeInterval)time
{
  if (!diamond::math::FloatIsZero(self.rate)) {
    self.rate = 0.0;
  }
  if (time > _duration) {
    time = _duration;
  }
  if (time < 0.0) {
    time = 0.0;
  }

  double newProgress = std::max(0.0, std::min(time / _duration, 1.0));
  _loopCount = diamond::math::FloatsEqual(newProgress, 1.0) ? 1 : 0;
  _lottieLayer.currentProgress = newProgress;
}

- (void)setLoop:(BOOL)loop
{
  DSetterReturnIfSameValue(_loop, loop);
  _loop = loop;
  // whenever we change the loop mode, we need to restart the loop count.
  _loopCount = 0;
  _lottieLayer.loop = loop;
}

- (void)restart
{
  [_lottieLayer stop];
}

@end
