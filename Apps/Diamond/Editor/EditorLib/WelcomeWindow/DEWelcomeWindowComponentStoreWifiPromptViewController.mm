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

#import "DEWelcomeWindowComponentStoreWifiPromptViewController.h"

#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorUtils/NSBundle+ImageLoading.h>

static NSString *const kDEWelcomeWindowWifiPromptTryAgain = @"try_again_clicked";
static NSString *const kDEWelcomeWindowWifiPromptCancel = @"cancel_clicked";
static NSString *const kDEWelcomeWindowWifiPromptPresented = @"presented";

@implementation DEWelcomeWindowComponentStoreWifiPromptViewController {
  __weak id<DEWelcomeWindowComponentStoreWifiPromptViewControllerDelegate> _delegate;
  DENotificationStyleView *_notificationView;
  BOOL _dismissedOnce;
}

- (instancetype)initWithDelegate:(id<DEWelcomeWindowComponentStoreWifiPromptViewControllerDelegate>)delegate
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _delegate = delegate;
  _dismissedOnce = NO;

  return self;
}

- (void)resetInternetNotification
{
  _dismissedOnce = NO;
}

- (void)viewDidLoad
{
  _notificationView = [[DENotificationStyleView alloc]
    initWithDelegate:self
               title:NSLocalizedString(@"No internet connection\nPlease check your connection.",
                                       @"Description for when internet not available")
         description:nil
           topButton:NSLocalizedString(@"Try Again", @"Button label for try again")
        bottomButton:NSLocalizedString(@"Dismiss", @"Button label for dismiss")
                icon:[self.class bundleImageNamed:@"no_wifi"]
           iconColor:nil];
  _notificationView.backgroundColor = [NSColor clearColor];
  self.view = _notificationView;
}

- (void)present
{
  if (_notificationView == nil && !_dismissedOnce) {
    CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"opacity"];
    animation.duration = 0.3;
    animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
    animation.fromValue = @0;
    animation.toValue = @1;
    [_notificationView.layer addAnimation:animation forKey:@"fadeIn"];
    [[DEFalcoAnalytics sharedAnalytics] logComponentStoreWifiToastAction:kDEWelcomeWindowWifiPromptPresented];
  }
}

- (void)bottomButtonClicked
{
  [self.view.window makeFirstResponder:_notificationView];
  _dismissedOnce = YES;
  [self hide];
  [[DEFalcoAnalytics sharedAnalytics] logComponentStoreWifiToastAction:kDEWelcomeWindowWifiPromptCancel];
}

- (void)hide
{
  if (_notificationView) {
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
      }];
      [_notificationView.layer addAnimation:animation forKey:@"fadeOut"];
    }
    [CATransaction commit];
  }
}

- (void)topButtonClicked
{
  [self.view.window makeFirstResponder:_notificationView];
  [_delegate topButtonClicked];
  [[DEFalcoAnalytics sharedAnalytics] logComponentStoreWifiToastAction:kDEWelcomeWindowWifiPromptTryAgain];
}

@end
