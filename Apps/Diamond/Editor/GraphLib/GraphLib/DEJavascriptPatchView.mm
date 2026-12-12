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

#import "DEJavascriptPatchView.h"

#import <AVFoundation/AVFoundation.h>

#import <DYDesktop/DYVideoWrapper.h>
#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEJavascriptPatchView {
  DYVideoWrapper *_processingIndicator;
  AVPlayer *_processingVideoPlayer;
  id _processingLoopObserverToken;
  BOOL _isProcessingAIRequest;
}

- (void)setupViewsAndLayers
{
  [super setupViewsAndLayers];

  _processingIndicator = [DYVideoWrapper new];
  _processingIndicator.playerIsColorMask = YES;
  [_processingIndicator setColor:NSColor.whiteColor duration:0];
  _processingIndicator.videoGravity = kCAGravityResizeAspect;
  _processingIndicator.hidden = YES;

  NSURL *const birdVideoURL = [[NSBundle mainBundle] URLForResource:@"bird-loader-white-small"
                                                      withExtension:@"mov"
                                                       subdirectory:@"LoadingIndicatorResources"];
  if (birdVideoURL) {
    _processingVideoPlayer = [[AVPlayer alloc] initWithURL:birdVideoURL];
    [_processingVideoPlayer play];
    [_processingVideoPlayer pause];
    auto __weak weakSelf = self;
    _processingLoopObserverToken =
      [NSNotificationCenter.defaultCenter addObserverForName:AVPlayerItemDidPlayToEndTimeNotification
                                                      object:_processingVideoPlayer.currentItem
                                                       queue:NSOperationQueue.mainQueue
                                                  usingBlock:^(NSNotification *_Nonnull notification) {
                                                    [weakSelf _restartVideoLoopIfNeeded];
                                                  }];
    _processingIndicator.player = _processingVideoPlayer;
  }

  [self addSubview:_processingIndicator];
}

- (void)updateLayer
{
  [super updateLayer];

  NSColor *indicatorColor = [NSColor deIsDarkMode] ? NSColor.whiteColor : NSColor.blackColor;
  [_processingIndicator setColor:indicatorColor duration:0];
}

- (void)remeasureTitleAndBackground:(DEDefaultPatchViewLayout *)patchLayout
{
  [super remeasureTitleAndBackground:patchLayout];

  static const CGFloat kProcessingIndicatorSize = 14;
  static const CGFloat kProcessingIndicatorPadding = 5;
  CGRect titleBar = patchLayout.titleBackgroundViewFrame;
  _processingIndicator.frame =
    CGRectMake(CGRectGetMaxX(titleBar) - kProcessingIndicatorSize - kProcessingIndicatorPadding,
               titleBar.origin.y + (titleBar.size.height - kProcessingIndicatorSize) / 2,
               kProcessingIndicatorSize,
               kProcessingIndicatorSize);
}

- (void)_restartVideoLoopIfNeeded
{
  if (_isProcessingAIRequest) {
    [_processingVideoPlayer seekToTime:kCMTimeZero];
    [_processingVideoPlayer play];
  }
}

- (void)setIsProcessingAIRequest:(BOOL)isProcessingAIRequest
{
  if (_isProcessingAIRequest == isProcessingAIRequest) {
    return;
  }
  _isProcessingAIRequest = isProcessingAIRequest;
  _processingIndicator.hidden = !isProcessingAIRequest;
  if (isProcessingAIRequest) {
    [_processingVideoPlayer seekToTime:kCMTimeZero];
    [_processingVideoPlayer play];
  } else {
    [_processingVideoPlayer pause];
  }
}

- (void)dealloc
{
  if (_processingLoopObserverToken) {
    [NSNotificationCenter.defaultCenter removeObserver:_processingLoopObserverToken];
  }
}

@end

NS_ASSUME_NONNULL_END
