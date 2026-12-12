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

#import "DVSoftKeyboardAnimator.h"

#import <UIKit/UIKit.h>

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DVSoftKeyboardAnimator ()
@property (nonatomic, readonly) CGFloat delta;
@end

@implementation DVSoftKeyboardAnimator {
  UIViewPropertyAnimator *_animator;
  DRView *_view;
  CGFloat _height;
  CGFloat _duration;
  NSInteger _curve;
  BOOL _isShow;
  BOOL _ended;
  CGFloat _startPosition;
}

- (instancetype)initWithView:(DRView *)view
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _view = view;
  // Duration and curve values taken from the current default values of iOS 15
  _height = 346.;
  _duration = 0.25;
  _curve = 7;
  _isShow = NO;
  _ended = NO;
  _keyboardIsTransitioning = NO;
  _startPosition = 0.0;

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(keyboardWillShowNotification:)
                                               name:UIKeyboardWillShowNotification
                                             object:nil];

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(keyboardWillHideNotification:)
                                               name:UIKeyboardWillHideNotification
                                             object:nil];

  return self;
}

- (CGFloat)delta
{
  return _isShow ? -_height : _height;
}

+ (instancetype)animatorWithView:(DRView *)view
{
  return [[self.class alloc] initWithView:view];
}

- (void)setupWithDictionary:(NSDictionary<NSString *, id> *)dictionary
{
  if (NSValue *keyboardFrameValue = dictionary[UIKeyboardFrameEndUserInfoKey]) {
    _height = [keyboardFrameValue CGRectValue].size.height;
  }

  if (NSNumber *durationNumber = DESafeNumber(dictionary[UIKeyboardAnimationDurationUserInfoKey])) {
    _duration = [durationNumber doubleValue];
  }

  if (NSNumber *curveNumber = DESafeNumber(dictionary[UIKeyboardAnimationCurveUserInfoKey])) {
    _curve = [curveNumber integerValue];
  }
}

- (void)startAnimation
{
  _keyboardIsTransitioning = YES;
  _ended = NO;
  auto __weak weakSelf = self;
  const auto oldFrame = _view.frame;
  _startPosition = oldFrame.origin.y;
  auto newFrame = CGRectMake(oldFrame.origin.x, _startPosition + self.delta, oldFrame.size.width, oldFrame.size.height);

  _animator = [[UIViewPropertyAnimator alloc] initWithDuration:_duration
                                                         curve:(UIViewAnimationCurve)7
                                                    animations:^() {
                                                      if (auto strongSelf = weakSelf) {
                                                        strongSelf->_view.frame = newFrame;
                                                      }
                                                    }];

  [_animator addCompletion:^(UIViewAnimatingPosition finalPosition) {
    if (finalPosition == UIViewAnimatingPositionEnd) {
      if (auto strongSelf = weakSelf) {
        strongSelf->_ended = YES;
      }
    }
  }];

  [_animator startAnimation];
}

- (CGFloat)currentKeyboardHeight
{
  if (_ended) {
    _keyboardIsTransitioning = NO;
    return _isShow ? _height : 0.0;
  }
  const CGRect frame = [[_view.layer presentationLayer] frame];
  const auto currentHeight = _startPosition - frame.origin.y;
  return _isShow ? currentHeight : _height + currentHeight;
}

- (CGFloat)progress
{
  return self.currentKeyboardHeight / _height;
}

- (BOOL)hasChangesInKeyboardFrame:(NSDictionary<NSString *, id> *)dictionary
{
  NSValue *startFrameValue = dictionary[UIKeyboardFrameBeginUserInfoKey];
  NSValue *endFrameValue = dictionary[UIKeyboardFrameEndUserInfoKey];
  // If we don't have any frames, let's just assume something has changed.
  if (startFrameValue == nil || endFrameValue == nil) {
    return YES;
  }

  CGRect startFrame = [startFrameValue CGRectValue];
  CGRect endFrame = [endFrameValue CGRectValue];
  return !CGRectEqualToRect(startFrame, endFrame);
}

#pragma mark - Keyboard Notifications

- (void)keyboardWillShowNotification:(NSNotification *)notification
{
  // Sometimes this notification fires even when the keyboard is already shown
  // we check if there are changes in the animation frames and if not, we do nothing.
  NSDictionary<NSString *, id> *dic = notification.userInfo;
  if (!dic) {
    return;
  }
  if (![self hasChangesInKeyboardFrame:dic]) {
    return;
  }
  _isShow = YES;
  [self setupWithDictionary:dic];
  [self startAnimation];
}

- (void)keyboardWillHideNotification:(NSNotification *)notification
{
  NSDictionary<NSString *, id> *dic = notification.userInfo;
  if (!dic) {
    return;
  }
  if (![self hasChangesInKeyboardFrame:dic]) {
    return;
  }
  _isShow = NO;
  [self setupWithDictionary:dic];
  [self startAnimation];
}

@end

NS_ASSUME_NONNULL_END
