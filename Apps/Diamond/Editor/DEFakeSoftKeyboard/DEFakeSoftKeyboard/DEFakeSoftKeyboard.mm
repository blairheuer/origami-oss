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

#import "DEFakeSoftKeyboard.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEView/DEView.h>

#import "DEFakeKeyboardView.h"
#import "DESoftKeyboardAnimator.h"
#import "DESoftKeyboardDeviceType.h"
#import "DESoftKeyboardProps+Creation.h"

NS_ASSUME_NONNULL_BEGIN

@interface DEFakeSoftKeyboard () <NSAnimationDelegate>
@end

@implementation DEFakeSoftKeyboard {
  DEView *_containerView;
  DEFakeKeyboardView *_keyboardView;
  DESoftKeyboardAnimator *_animator;
  BOOL _isPresented;
  BOOL _isPresenting;
  BOOL _isDismissing;
  BOOL _ended;
  BOOL _wantsToBePresented;
  CGFloat _height;

  diamond::engine::KeyboardType _keyboardType;
  diamond::engine::KeyboardTheme _theme;
  BOOL _spellcheckEnabled;
}

- (instancetype)initWithDevice:(DEDeviceInfo *)device
             currentAppearance:(const diamond::engine::DeviceAppearance)appearance
          interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
                  keyboardType:(const diamond::engine::KeyboardType)keyboardType
                         theme:(const diamond::engine::KeyboardTheme)theme
             spellcheckEnabled:(BOOL)spellcheckEnabled
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _containerView = [[DEView alloc] initWithFrame:NSMakeRect(0, device.screenSize.height, device.screenSize.width, 0)];
  _keyboardIsTransitioning = NO;
  _isPresented = NO;
  _ended = NO;
  _isPresenting = NO;
  _isDismissing = NO;
  _wantsToBePresented = NO;
  _enable = YES;
  _height = 0.;

  [self reconfigureForDevice:device
           currentAppearance:appearance
        interfaceOrientation:interfaceOrientation
                keyboardType:keyboardType
                       theme:theme
           spellcheckEnabled:spellcheckEnabled];

  return self;
}

- (void)reconfigureForDevice:(DEDeviceInfo *)device
           currentAppearance:(const diamond::engine::DeviceAppearance)appearance
        interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
                keyboardType:(const diamond::engine::KeyboardType)keyboardType
                       theme:(const diamond::engine::KeyboardTheme)theme
           spellcheckEnabled:(BOOL)spellcheckEnabled
{
  _keyboardType = keyboardType;
  _theme = theme;
  _spellcheckEnabled = spellcheckEnabled;

  auto kbProps = [DESoftKeyboardProps createSoftKeyboardPropsFromDevice:device
                                                      currentAppearance:appearance
                                                   interfaceOrientation:interfaceOrientation
                                                           keyboardType:keyboardType
                                                                  theme:theme];

  [_keyboardView removeFromSuperview];

  _keyboardView = [[DEFakeKeyboardView alloc] initWithKeyboardProps:kbProps
                                                         deviceInfo:device
                                                  spellcheckEnabled:spellcheckEnabled];

  const auto size = _keyboardView.frame.size;
  _height = size.height;
  const CGFloat position = _isPresented ? device.screenSize.height - _height : device.screenSize.height;
  _containerView.frame = NSMakeRect(0, position, size.width, size.height);
  if (_keyboardView) {
    [_containerView addSubview:_keyboardView];
  }

  // If the keyboard is already presented inform that it might have changes.
  if (_isPresented) {
    _keyboardIsTransitioning = YES;
  }
}

- (void)reconfigureForDevice:(DEDeviceInfo *)device
           currentAppearance:(const diamond::engine::DeviceAppearance)appearance
        interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
{
  [self reconfigureForDevice:device
           currentAppearance:appearance
        interfaceOrientation:interfaceOrientation
                keyboardType:_keyboardType
                       theme:_theme
           spellcheckEnabled:_spellcheckEnabled];
}

- (NSView *)view
{
  return _containerView;
}

- (CGFloat)currentKeyboardHeight
{
  if (_ended) {
    _keyboardIsTransitioning = NO;
    return _isPresented ? _height : 0.0;
  }
  return _animator.currentValue;
}

- (CGFloat)progress
{
  return self.currentKeyboardHeight / _height;
}

- (void)present
{
  // if it's not enabled don't present it, but keep the state that wants to be presented otherwise.
  if (!_enable) {
    _wantsToBePresented = YES;
    return;
  }

  if (_isPresented) {
    return;
  }

  _animator = [DESoftKeyboardAnimator initForPresentingWithView:self.view andHeight:_height];
  _animator.delegate = self;
  _isPresenting = YES;
  _keyboardIsTransitioning = YES;
  _ended = NO;
  [_animator startAnimation];
}

- (void)dismiss
{
  if (!_enable) {
    _wantsToBePresented = NO;
  }

  if (!_isPresented) {
    return;
  }

  _animator = [DESoftKeyboardAnimator initForDismissingWithView:self.view andHeight:_height];
  _animator.delegate = self;
  _isDismissing = YES;
  _keyboardIsTransitioning = YES;
  _ended = NO;

  [_animator startAnimation];
}

- (void)show
{
  [_containerView setHidden:NO];
}

- (void)setEnable:(BOOL)enable
{
  _enable = enable;

  // if it's presented just dismiss, if it's not that call would be ignored.
  if (!_enable) {
    [self dismiss];
    if (_isPresented) {
      _wantsToBePresented = YES;
    }
  } else if (_wantsToBePresented) {
    [self present];
  }
}

- (BOOL)isVisible
{
  return (!_containerView.hidden && _isPresented && _enable);
}

- (BOOL)needsToCaptureTouchEventAtPoint:(const CGPoint)p
{
  if (!self.isVisible) {
    return NO;
  }

  return CGRectContainsPoint(_containerView.frame, p);
}

#pragma mark - NSAnimationDelegate

- (void)animationDidEnd:(NSAnimation *)animation
{
  _ended = YES;

  if (_isPresenting) {
    _isPresented = YES;
  }
  if (_isDismissing) {
    _isPresented = NO;
  }

  _isPresenting = NO;
  _isDismissing = NO;
}

- (NSImage *)imageRepresentation
{
  NSRect bounds = _containerView.bounds;
  NSSize size = bounds.size;
  NSSize imgSize = size;

  NSBitmapImageRep *bir = [_containerView bitmapImageRepForCachingDisplayInRect:bounds];
  [bir setSize:imgSize];
  [_containerView cacheDisplayInRect:bounds toBitmapImageRep:bir];

  NSImage *image = [[NSImage alloc] initWithSize:imgSize];
  [image addRepresentation:bir];
  return image;
}

@end

NS_ASSUME_NONNULL_END
