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

#import "DEPushAnimator.h"

#import <QuartzCore/QuartzCore.h>

#import <DEView/DEView.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kPushAnimationDuration = 0.33;
static const CGFloat kPushAnimationAlpha = 0.2;

// The factor of movement on the bottom view is only one quarter.
// based on observing the behavior on macOS App Store App.
static const CGFloat kPushAnimationBottomViewOffsetFactor = 1. / 4.;

@implementation DEPushAnimator {
  // This will hold the original superview of the whole hierarchy.
  NSView *_superview;

  // We need this container view to be able to have the fromViewController and viewController views
  // as siblings instead of child-parent because in this animation we want to move the two of them
  DEView *_containerView;

  // In this transition we add an overlay view to obscure the previous view a bit.
  DEView *_overlayView;
}

- (void)animatePresentationOfViewController:(NSViewController *)viewController
                         fromViewController:(NSViewController *)fromViewController
{
  const auto fromFrame = fromViewController.view.frame;

  _overlayView = [DEView new];
  _overlayView.backgroundColor = [NSColor blackColor];
  _overlayView.frame = {NSZeroPoint, fromFrame.size};
  _overlayView.alphaValue = 0;
  _containerView = [DEView new];
  _containerView.frame = {NSZeroPoint, fromFrame.size};
  _superview = fromViewController.view.superview;
  [fromViewController.view removeFromSuperview];
  [_containerView addSubview:fromViewController.view];
  [_containerView addSubview:_overlayView];
  [_containerView addSubview:viewController.view];
  [_superview addSubview:_containerView];

  const NSRect startFrame = {{fromFrame.size.width, 0}, fromFrame.size};
  const NSRect destinationFrame = {NSZeroPoint, fromFrame.size};
  const NSRect bottomViewFrame = {{(fromFrame.size.width * -kPushAnimationBottomViewOffsetFactor), 0}, fromFrame.size};

  viewController.view.frame = startFrame;

  viewController.view.wantsLayer = YES;
  viewController.view.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;

  [NSAnimationContext
    runAnimationGroup:^(NSAnimationContext *context) {
      context.duration = kPushAnimationDuration;
      context.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
      viewController.view.animator.frame = destinationFrame;
      fromViewController.view.animator.frame = bottomViewFrame;
      _overlayView.animator.alphaValue = kPushAnimationAlpha;
    }
    completionHandler:nil];
}

- (void)animateDismissalOfViewController:(NSViewController *)viewController
                      fromViewController:(NSViewController *)fromViewController
{
  const auto fromFrame = fromViewController.view.frame;

  const NSRect startFrame = {NSZeroPoint, fromFrame.size};
  const NSRect destinationFrame = {{fromFrame.size.width, 0}, fromFrame.size};
  const NSRect bottomViewFrame = startFrame;

  viewController.view.frame = startFrame;

  viewController.view.wantsLayer = YES;
  viewController.view.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;

  _overlayView.alphaValue = kPushAnimationAlpha;

  auto __weak weakSelf = self;

  [NSAnimationContext
    runAnimationGroup:^(NSAnimationContext *context) {
      context.duration = kPushAnimationDuration;
      context.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
      viewController.view.animator.frame = destinationFrame;
      fromViewController.view.animator.frame = bottomViewFrame;
      _overlayView.animator.alphaValue = 0;
    }
    completionHandler:^{
      // Fix the layer hierarchy back to normality
      if (auto strongSelf = weakSelf) {
        [fromViewController.view removeFromSuperview];
        [viewController.view removeFromSuperview];
        [strongSelf->_overlayView removeFromSuperview];
        [strongSelf->_containerView removeFromSuperview];
        [strongSelf->_superview addSubview:fromViewController.view];
      }
    }];
}

@end

NS_ASSUME_NONNULL_END
