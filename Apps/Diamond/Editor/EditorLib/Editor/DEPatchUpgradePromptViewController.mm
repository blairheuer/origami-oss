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

#import "DEPatchUpgradePromptViewController.h"

#import <EditorUtils/NSBundle+ImageLoading.h>

#import "DEPatchUpgradeController.h"
#import "NSViewController+DEAnalytics.h"

static const CGFloat kDEDisplacementAmount = 44;

@implementation DEPatchUpgradePromptViewController {
  __weak id<DEPatchUpgradePromptViewControllerDelegate> _delegate;
  DEPatchUpgradeController *_upgradeController;
  DENotificationStyleView *_notificationView;
  BOOL _displacedUp;
  BOOL _closing;
}

- (instancetype)initWithDelegate:(id<DEPatchUpgradePromptViewControllerDelegate>)delegate
               upgradeController:(nullable DEPatchUpgradeController *)upgradeController
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _delegate = delegate;
  _upgradeController = upgradeController;
  _displacedUp = NO;
  _closing = NO;

  return self;
}

- (void)present
{
  if (_notificationView == nil) {
    _notificationView = [[DENotificationStyleView alloc]
      initWithDelegate:self
                 title:NSLocalizedString(@"Component updates available", @"Description for when upgrades are available")
           description:nil
             topButton:NSLocalizedString(@"Review", @"Button label for reviewing upgrades")
          bottomButton:NSLocalizedString(@"Dismiss", @"Button label for dismiss")
                  icon:[self.class bundleImageNamed:@"component_icon"]
             iconColor:nil];
    self.view = _notificationView;
    [[_delegate presentingViewForNotification] addSubview:_notificationView];
    [self repositionNotification];

    CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
    animation.duration = 0.3;
    animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
    animation.fromValue = @0;
    animation.toValue = @1;
    [_notificationView.layer addAnimation:animation forKey:@"fadeIn"];
  }
}

- (void)repositionNotification
{
  if (_notificationView) {
    NSView *presentingView = [_delegate presentingViewForNotification];
    [_notificationView centerLowerFrameBasedOnParentFrame:presentingView.frame];
    if (_displacedUp) {
      CGRect frame = _notificationView.frame;
      _notificationView.frame =
        CGRectMake(frame.origin.x, frame.origin.y - kDEDisplacementAmount, frame.size.width, frame.size.height);
    }
  }
}

- (void)moveNotificationUp
{
  if (_notificationView && !_displacedUp) {
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *_Nonnull context) {
      context.duration = 0.3;
      CGRect frame = self->_notificationView.frame;
      frame.origin.y -= kDEDisplacementAmount;
      self->_notificationView.animator.frame = frame;
    }];
  }
  _displacedUp = YES;
}

- (void)moveNotificationDown
{
  if (_notificationView && _displacedUp) {
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *_Nonnull context) {
      context.duration = 0.3;
      CGRect frame = self->_notificationView.frame;
      frame.origin.y += kDEDisplacementAmount;
      self->_notificationView.animator.frame = frame;
    }];
  }
  _displacedUp = NO;
}

- (void)closeNotification:(BOOL)fromPromptInteraction
{
  if (_notificationView && !_closing) {
    _closing = YES;
    [CATransaction begin];
    CABasicAnimation *animation = (CABasicAnimation *)[_notificationView.layer animationForKey:@"fadeOut"];
    if (!animation) {
      animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
      animation.fillMode = kCAFillModeForwards;
      animation.duration = 0.3;
      animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
      animation.fromValue = @1;
      animation.toValue = @0;
      animation.removedOnCompletion = NO;
      animation.delegate = self;
      [CATransaction setCompletionBlock:^{
        if (self->_notificationView) {
          [self->_notificationView removeFromSuperview];
          self->_notificationView = nil;
        }
        self->_closing = NO;
      }];
      [_notificationView.layer addAnimation:animation forKey:@"fadeOut"];
    }
    [CATransaction commit];
    if (!fromPromptInteraction) {
      [self trackUpgradePrompt:DEUpgradePromptInteractionResultOtherwiseDismissed];
    }
  }
}

- (void)topButtonClicked
{
  [self closeNotification:YES]; // required to be called with YES so we don't log an extra interaction
  [self trackUpgradePrompt:DEUpgradePromptInteractionResultPressedReview];
  [_delegate showUpgradeSheet:DEUpgradeEntrypointPrompt];
}

- (void)bottomButtonClicked
{
  [self trackUpgradePrompt:DEUpgradePromptInteractionResultPressedDismiss];
  [self closeNotification:YES];
  [_delegate closeNotificationView];
}

@end
