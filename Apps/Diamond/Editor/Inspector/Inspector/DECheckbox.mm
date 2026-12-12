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

#import "DECheckbox.h"

#import <QuartzCore/QuartzCore.h>

#import <DEView/DEView.h>
#import <EditorUtils/DEEditorDefines.h>
#import <Inspector/DEInspectorColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DECheckmarkPath.h>
#import <ViewUtils/DEControlStateUtils.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>

#import "DEHairlineBorderView.h"
#import "DEMixedLineView.h"

using namespace diamond;

@interface DECheckmarkView : DEView
@property (nonatomic, copy) NSColor *fillColor;
@end

@implementation DECheckmarkView {
  CAShapeLayer *_checkmark;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _checkmark = [CAShapeLayer new];
  [_checkmark de_disableActions];
  _checkmark.path = deCheckmarkPathLarge();
  _checkmark.bounds = CGRectIntegral(CGPathGetBoundingBox(_checkmark.path));
  [self.layer addSublayer:_checkmark];
  return self;
}

- (void)setFillColor:(NSColor *)fillColor
{
  DSetterReturnIfEqualObjects(_fillColor, fillColor);
  _fillColor = [fillColor copy];
  [self setNeedsDisplay:YES];
}

- (void)layout
{
  [super layout];
  _checkmark.position = DERectGetMid(self.bounds);
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  _checkmark.fillColor = _fillColor.CGColor;
}

@end

@implementation DECheckbox {
  DEHairlineBorderView *_background;
  DECheckmarkView *_checkmark;
  DEMixedLineView *_mixedLine;

  state_color_map _backgroundColors;
  state_color_map _borderColors;
  state_color_map _checkmarkColors;

  id _observer;
  DEInspectorCheckboxMode _mode;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  return [self initWithFrame:frame isDelegated:NO];
}

- (instancetype)initWithFrame:(CGRect)frame isDelegated:(BOOL)isDelegated
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _isDelegated = isDelegated;
  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  [self addSubview:_background];

  _checkmark = [[DECheckmarkView alloc] initWithFrame:CGRectZero];
  [self addSubview:_checkmark];

  _mixedLine = [[DEMixedLineView alloc] initWithFrame:CGRectZero];
  [self addSubview:_mixedLine];

  [self setBackgroundColor:(_isDelegated ? [NSColor deDelegatedBackground] : [NSColor deCheckboxUnselected])
                  forState:DEControlStateNormal];
  [self setBackgroundColor:(_isDelegated ? [NSColor deDelegatedBackground] : [NSColor fbeAccentColor])
                  forState:DEControlStateHighlighted];
  [self setBackgroundColor:(_isDelegated ? [NSColor deDelegatedBackground] : [NSColor fbeAccentColor])
                  forState:DEControlStateSelected];

  [self setBorderColor:[NSColor deCheckboxUnselected] forState:DEControlStateNormal];
  [self setBorderColor:(_isDelegated ? [NSColor deDelegatedPrimary] : [NSColor fbeAccentColor])
              forState:DEControlStateHighlighted];
  [self setBorderColor:(_isDelegated ? [NSColor deDelegatedPrimary] : [NSColor fbeAccentColor])
              forState:DEControlStateSelected];

  _mode = DEInspectorCheckboxModeDefault;

  return self;
}

#pragma mark - Properties

- (NSColor *)borderColorForState:(DEControlState)state
{
  return colorForState(_borderColors, state);
}

- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_borderColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (NSColor *)backgroundColorForState:(DEControlState)state
{
  return colorForState(_backgroundColors, state);
}

- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_backgroundColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (NSColor *)checkmarkColorForState:(DEControlState)state
{
  return colorForState(_checkmarkColors, state);
}

- (void)setCheckmarkColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_checkmarkColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(self.selected, selected);
  super.selected = selected;
  _mixed = NO;
  [self setNeedsDisplay:YES];
}

- (void)setMixed:(BOOL)mixed
{
  DSetterReturnIfSameValue(_mixed, mixed);
  _mixed = mixed;
  super.selected = NO;
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = 14, .height = 14};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;

  _background.frame = bounds;
  _background.cornerRadius = 4;

  _checkmark.frame = bounds;
  _mixedLine.frame = bounds;
}

- (void)_modeHasChanged:(BOOL)alternateMode
{
  _mode = alternateMode ? DEInspectorCheckboxModeAlternate : DEInspectorCheckboxModeDefault;
  if (_delegate) {
    [_delegate checkbox:self modeChanged:_mode];
  }
}

- (DEInspectorCheckboxMode)mode
{
  return _mode;
}

- (void)updateLayer
{
  [super updateLayer];

  NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
  if (self.mouseHover && _allowAlternateModeUpdates) {
    [self _modeHasChanged:(([NSApp currentEvent].modifierFlags & NSEventModifierFlagOption) != 0)];
    if (!_observer) {
      auto __weak weakSelf = self;
      _observer = [center
        addObserverForName:DEKeyboardFlagsChangedNotification
                    object:nil
                     queue:nil
                usingBlock:^(NSNotification *notification) {
                  [weakSelf _modeHasChanged:(([NSApp currentEvent].modifierFlags & NSEventModifierFlagOption) != 0)];
                }];
    }
  } else {
    if (_observer) {
      [center removeObserver:_observer];
      _observer = nil;
      [self _modeHasChanged:NO];
    }
  }

  _background.backgroundColor = [self backgroundColorForState:self.state];
  _background.borderColor = [self borderColorForState:self.state];

  _checkmark.hidden = _mixed || !self.selected;
  _checkmark.fillColor = [NSColor deUIWhite100];

  _mixedLine.hidden = !_mixed;
  _mixedLine.strokeColor = [self checkmarkColorForState:(self.state | DEControlStateSelected)];
}

#pragma mark - Focus Ring

- (void)drawFocusRingMask
{
  const CGFloat radius = _background.cornerRadius;
  [[NSBezierPath bezierPathWithRoundedRect:self.bounds xRadius:radius yRadius:radius] fill];
}

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

@end
