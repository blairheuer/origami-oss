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

#import "DEPulseButton.h"

#import <EditorLib/DEStyle.h>
#import <OrigamiStyles/DEColor.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DEMouseDownGestureRecognizer.h>
#import <ViewUtils/DESimpleMouseDownGestureRecognizer.h>
#import <ViewUtils/NSView+LightweightMouseEntered.h>

const CFAbsoluteTime dotTime = 1.6;
const CFAbsoluteTime backgroundTime = 0.2;
const CGFloat dotRadius = 2.5;

@implementation DEPulseButton {
  BOOL _checked;
  CALayer *_outline;
  CALayer *_background;
  CALayer *_dot;
}

+ (CGSize)defaultSize
{
  return (CGSize) {10, 10};
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];

  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;

  _outline = [CALayer new];
  [_outline de_disableActions];
  _outline.cornerRadius = 2;
  [self.layer addSublayer:_outline];

  _background = [CALayer new];
  [_background de_disableActions];
  _background.cornerRadius = 2;
  [self.layer addSublayer:_background];

  _dot = [CALayer layer];
  [_dot de_disableActions];
  _dot.cornerRadius = dotRadius;
  const CGFloat s = 2 * dotRadius;
  _dot.bounds = (CGRect) {.size = {s, s}};
  [self.layer addSublayer:_dot];

  NSGestureRecognizer *sg;
  if (@available(macOS 26.0, *)) {
    sg = [[DEMouseDownGestureRecognizer alloc] initWithTarget:self action:@selector(_selectForToggle:)];
  } else {
    sg = [[DESimpleMouseDownGestureRecognizer alloc] initWithTarget:self action:@selector(_selectForToggle:)];
  }
  [self addGestureRecognizer:sg];

  return self;
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return self.enabled ? [super hitTest:aPoint] : nil;
}

- (BOOL)isFlipped
{
  return YES;
}

- (BOOL)wantsLightweightMouseEnteredExitedEvents
{
  return YES;
}

- (void)setStyle:(DEPortValueComponentStylingAttributes)style
{
  _style = style;
  [self setNeedsDisplay];
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  const CGSize size = [DEPulseButton defaultSize];
  const CGRect valueFrame = (CGRect) {.size = size};

  _outline.frame = valueFrame;
  _background.frame = valueFrame;
  _dot.position = (CGPoint) {.x = CGRectGetMidX(valueFrame), .y = CGRectGetMidY(valueFrame)};

  if (deColorEnabled()) {
    _background.backgroundColor = _style.parentBackground.CGColor;
    _outline.borderColor = [_style.fieldColor colorWithAlphaComponent:0.5].CGColor;
    _outline.borderWidth = .5;
    if (self.checked) {
      _dot.backgroundColor = _style.fieldPrimaryColor.CGColor;
    } else {
      _dot.backgroundColor = _style.fieldSecondaryColor.CGColor;
    }
  } else {
    _background.backgroundColor = [NSColor colorWithWhite:1. alpha:(_hovered ? 0.5 : 0.3)].CGColor;
    _outline.borderColor = [NSColor clearColor].CGColor;
    _outline.borderWidth = 0.;
    if (self.checked) {
      _dot.backgroundColor = _style.fieldColor.CGColor;
    } else {
      _dot.backgroundColor = _style.parentBackground.CGColor;
    }
  }
}

- (void)_scheduleAnimation
{
  // Animate colors
  [self _cancelAnimation];

  CAMediaTimingFunction *const tf = [[CAMediaTimingFunction alloc] initWithControlPoints:0.19:1:0.22:1];

  CABasicAnimation *const dotColor = [CABasicAnimation animationWithKeyPath:@"backgroundColor"];
  if (deColorEnabled()) {
    [self.effectiveAppearance performAsCurrentDrawingAppearance:^{
      dotColor.fromValue = (id)_style.fieldPrimaryColor.CGColor;
      dotColor.toValue = (id)_style.fieldSecondaryColor.CGColor;
    }];
  } else {
    dotColor.fromValue = (id)_style.fieldColor.CGColor;
    dotColor.toValue = (id)_style.parentBackground.CGColor;
  }
  dotColor.timingFunction = tf;
  dotColor.duration = dotTime;
  [_dot addAnimation:dotColor forKey:@"untick"];

  if (deColorEnabled()) {
    CABasicAnimation *const backgroundColor = [CABasicAnimation animationWithKeyPath:@"backgroundColor"];
    [self.effectiveAppearance performAsCurrentDrawingAppearance:^{
      backgroundColor.fromValue = (id)[_style.fieldColor colorWithAlphaComponent:0.5].CGColor;
      backgroundColor.toValue = (id)_style.parentBackground.CGColor;
    }];
    backgroundColor.timingFunction = tf;
    backgroundColor.duration = dotTime;
    [_background addAnimation:backgroundColor forKey:@"untick"];
  } else {
    CABasicAnimation *const backgroundOpacity = [CABasicAnimation animationWithKeyPath:@"opacity"];
    backgroundOpacity.fromValue = @1.0;
    backgroundOpacity.toValue = @0.2;
    backgroundOpacity.timingFunction = tf;
    backgroundOpacity.duration = backgroundTime;
    [_background addAnimation:backgroundOpacity forKey:@"untick"];
  }
}

- (void)_cancelAnimation
{
  [_background removeAnimationForKey:@"untick"];
  [_dot removeAnimationForKey:@"untick"];
}

- (void)setChecked:(BOOL)checked
{
  DSetterReturnIfSameValue(_checked, checked);

  _checked = checked;

  if (checked) {
    [self _cancelAnimation];
  } else {
    [self _scheduleAnimation];
  }

  [self setNeedsDisplay];
}

- (void)mouseEntered:(NSEvent *)theEvent
{
  self.hovered = YES;
  [self setNeedsDisplay];
}

- (void)mouseExited:(NSEvent *)theEvent
{
  self.hovered = NO;
  [self setNeedsDisplay];
}

- (void)_selectForToggle:(NSGestureRecognizer *)r
{
  if (r.state == NSGestureRecognizerStateBegan) {
    self.checked = YES;
    [self sendAction:self.action to:self.target];
  } else if (r.state == NSGestureRecognizerStateRecognized) {
    self.checked = NO;
    [self sendAction:self.action to:self.target];
  }
}

@end
