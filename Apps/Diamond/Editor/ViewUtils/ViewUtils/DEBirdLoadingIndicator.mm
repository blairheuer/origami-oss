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

#import "DEBirdLoadingIndicator.h"

#import <AVFoundation/AVFoundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYVideoWrapper.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>

@implementation DEBirdLoadingIndicator {
  AVPlayer *_videoPlayer;
  DYNode *_containerNode;
  DYNode *_wrapperNode;
  DYVideoWrapper *_videoWrapper;
  id _observerToken;
  BOOL _isDarkMode;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  [self _configureLoadingAsset];
  return self;
}

- (NSColor *)_videoColorForDarkMode:(BOOL)darkMode
{
  return darkMode ? NSColor.whiteColor : NSColor.blackColor;
}

- (void)_configureLoadingAsset
{
  _videoWrapper = [DYVideoWrapper new];
  _videoWrapper.playerIsColorMask = YES;
  [_videoWrapper setColor:[self _videoColorForDarkMode:NO] duration:0];
  _videoWrapper.videoGravity = kCAGravityResizeAspect;
  _wrapperNode = [DYNode newWithView:(id<DYViewProtocol>)_videoWrapper];
  _size = {90, 90};
  _wrapperNode.size = [DYSize fromCGSize:_size];
  _wrapperNode.enable = NO;

  DYView *const loadingContainerView = [DYView new];
  loadingContainerView.userInteractionEnabled = NO;
  DYContainer *const loadingContainer = [DYContainer newWithView:loadingContainerView];
  loadingContainer.alignment = DYAlignmentCenter;
  loadingContainer.origin = DYPosition.Zero;
  loadingContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [loadingContainer addChild:_wrapperNode];
  _containerNode = loadingContainer;

  [self _reloadAsset];
}

- (void)_reloadAsset
{
  if (_observerToken) {
    [NSNotificationCenter.defaultCenter removeObserver:_observerToken];
    _observerToken = nil;
  }
  NSString *const assetName = _useSmallAsset ? @"bird-loader-white-small" : @"bird-loader-white";
  NSURL *const videoURL = [[NSBundle mainBundle] URLForResource:assetName
                                                  withExtension:@"mov"
                                                   subdirectory:@"LoadingIndicatorResources"];
  if (!videoURL) {
    DEReportMustFix(@"Failed to find bird loading asset in the bundle");
    return;
  }
  _videoPlayer = [[AVPlayer alloc] initWithURL:videoURL];
  // This will help initialize state now vs when we need to show this
  [_videoPlayer play];
  [_videoPlayer pause];
  // Observe when we get to the end so we can loop forever
  auto __weak weakSelf = self;
  _observerToken = [[NSNotificationCenter defaultCenter] addObserverForName:AVPlayerItemDidPlayToEndTimeNotification
                                                                     object:_videoPlayer.currentItem
                                                                      queue:NSOperationQueue.mainQueue
                                                                 usingBlock:^(NSNotification *_Nonnull notification) {
                                                                   [weakSelf _loopVideo];
                                                                 }];
  _videoWrapper.player = _videoPlayer;
}

- (void)setShowWhenNotLoading:(BOOL)showWhenNotLoading
{
  DSetterReturnIfSameValue(_showWhenNotLoading, showWhenNotLoading);
  _showWhenNotLoading = showWhenNotLoading;
  if (showWhenNotLoading) {
    _wrapperNode.enable = YES;
  } else {
    _wrapperNode.enable = _loading;
  }
}

- (void)setIsDarkMode:(BOOL)isDarkMode
{
  DSetterReturnIfSameValue(_isDarkMode, isDarkMode);
  _isDarkMode = isDarkMode;
  [_videoWrapper setColor:[self _videoColorForDarkMode:isDarkMode] duration:0];
}

- (BOOL)isDarkMode
{
  return _isDarkMode;
}

- (void)setSize:(CGSize)size
{
  if (CGSizeEqualToSize(_size, size)) {
    return;
  }
  _size = size;
  _wrapperNode.size = [DYSize fromCGSize:size];
}

- (void)setUseSmallAsset:(BOOL)useSmallAsset
{
  DSetterReturnIfSameValue(_useSmallAsset, useSmallAsset);
  _useSmallAsset = useSmallAsset;
  [self _reloadAsset];
}

- (void)_loopVideo
{
  [_videoPlayer seekToTime:kCMTimeZero];
  [_videoPlayer play];
}

- (void)setLoading:(BOOL)loading
{
  DSetterReturnIfSameValue(_loading, loading);
  _loading = loading;
  // Make sure we show ourself if we are always visble
  _wrapperNode.enable = _showWhenNotLoading || loading;
  [_containerNode.parent setNeedsLayout];
  // Always reset our frame
  [self _loopVideo];
  // Pause if we don't need to animate right now
  if (!loading) {
    [_videoPlayer pause];
  }
}

- (DYNode *)layoutNode
{
  return _containerNode;
}

- (void)animateToTintColor:(NSColor *)tintColor duration:(NSTimeInterval)duration
{
  if ([tintColor isEqual:NSColor.clearColor]) {
    tintColor = [self _videoColorForDarkMode:_isDarkMode];
  }
  [_videoWrapper setColor:tintColor duration:duration];
}

@end
