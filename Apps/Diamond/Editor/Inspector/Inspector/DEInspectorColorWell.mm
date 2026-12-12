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

#import "DEInspectorColorWell.h"

#import <ColorSyncManager/DEColorSyncManager.h>
#import <Common/DEGradientColor+JSON.h>
#import <Common/DRColor+MainColorSpace.h>
#import <Inspector/DEInspectorColor.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <RendererBase/DRGradientLayer.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DECheckerboardView.h"
#import "DEHairlineBorderView.h"
#import "DEInspectorColorPalette.h"

using namespace diamond::inspector;
using namespace origami::ui::core;

@interface DEInspectorColorWell ()
/**
 IDK why but changing the value of UIControl.highlighted doesn't work.
 Therefore we make our own private version.
 */
@property (nonatomic, assign) BOOL highlight;
@end

@implementation DEInspectorColorWell {
  NSColor *_backgroundColor;
  DEHairlineBorderView *_background;
  DECheckerboardView *_checkerboard;
  DEHairlineBorderView *_foreground;
  DEColorSyncManager *_colorSyncManager;
  DRGradientLayer *_gradientLayer;
  __weak id _clickTarget;
  SEL _clickAction;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 4;
  _backgroundColor = [NSColor deTextFieldBackground];
  _background.backgroundColor = _backgroundColor;
  _background.borderColor = [NSColor clearColor];
  [self addSubview:_background];

  _checkerboard = [[DECheckerboardView alloc] initWithFrame:CGRectZero];
  _checkerboard.cornerRadius = 2;
  _checkerboard.primaryColor = palette::checkerboard();
  [self addSubview:_checkerboard];

  _foreground = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _foreground.cornerRadius = 2;
  _foreground.borderColor = palette::wellBorder();
  [self addSubview:_foreground];

  _colorSyncManager = [DEColorSyncManager sharedManager];
  return self;
}

#pragma mark - Properties

- (void)setHighlight:(BOOL)highlight
{
  DSetterReturnIfSameValue(_highlight, highlight) _highlight = highlight;
  [self setNeedsDisplay:YES];
}

- (void)activate:(BOOL)exclusive
{
  [super activate:exclusive];
  self.highlight = YES;

  DEColorSyncManager *const colorSyncManager = _colorSyncManager;
  [colorSyncManager updateColors:^(NSError *error) {
    if (error) {
      [colorSyncManager presentRecoveryForError:error];
    }
  }];
}

- (void)deactivate
{
  [super deactivate];
  self.highlight = NO;
  [self setNeedsDisplay:YES];
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _background.borderColor = borderColor;
}

- (NSColor *)borderColor
{
  return _background.borderColor;
}

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  DSetterReturnIfEqualObjects(_backgroundColor, backgroundColor);
  _backgroundColor = [backgroundColor copy];
  [self setNeedsDisplay:YES];
}

- (NSColor *)backgroundColor
{
  return _background.backgroundColor;
}

- (void)setTarget:(id)target forClickAction:(SEL)action
{
  _clickTarget = target;
  _clickAction = action;
}

- (void)setSelected:(BOOL)selected
{
  if (_selected == selected) {
    return;
  }

  _selected = selected;

  if (selected) {
    self.backgroundColor = [NSColor controlAccentColor];
  } else {
    self.backgroundColor = [NSColor deTextFieldBackground];
  }
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 22};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  _background.frame = bounds;
  const CGFloat inset = 3;
  CGRect foregroundFrame = bounds;
  if (self.bounds.size.width > inset * 2 && self.bounds.size.height > inset * 2) {
    // If you try to inset a rect that is too small it gets +inf origin
    foregroundFrame = CGRectInset(bounds, inset, inset);
  }
  _checkerboard.frame = foregroundFrame;
  _foreground.frame = foregroundFrame;
  _gradientLayer.frame = _foreground.bounds;
}

- (void)updateLayer
{
  [super updateLayer];
  _background.backgroundColor = _highlight ? palette::border() : _backgroundColor;

  DEValue *value = self.value;
  if (value) {
    const auto gradientColor = value.gradientColorValue;
    if (gradientColor.type != diamond::engine::GradientColorType::NONE && gradientColor.gradientStops.size() >= 2) {
      [self _updateGradientLayer:gradientColor];
      _highlight = NO;
      return;
    }
  }

  [self _removeGradientLayer];
  _foreground.backgroundColor = [DRColor colorWithMainColorSpace:self.color];
  _highlight = NO;
}

- (void)_updateGradientLayer:(const diamond::engine::GradientColor &)gradientColor
{
  if (!_gradientLayer) {
    _gradientLayer = [DRGradientLayer layer];
    _gradientLayer.cornerRadius = _foreground.cornerRadius;
    _gradientLayer.masksToBounds = YES;
    [_foreground.layer addSublayer:_gradientLayer];
  }
  _gradientLayer.frame = _foreground.bounds;
  [_gradientLayer configureWithGradientColor:gradientColor];
  _foreground.backgroundColor = nil;
}

- (void)_removeGradientLayer
{
  [_gradientLayer removeFromSuperlayer];
  _gradientLayer = nil;
}

#pragma mark - Focus Ring

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:2 yRadius:2] fill];
}

#pragma mark - Event Handling

- (void)mouseDown:(NSEvent *)event
{
  // TODO (cherieliu): revisit once second solid-only popover is implemented
  if (self.enabled && _clickTarget && _clickAction) {
    [NSApp sendAction:_clickAction to:_clickTarget from:self];
  } else if (self.enabled) {
    self.highlight = YES;
    [super mouseDown:event];
  }
}

- (void)keyDown:(NSEvent *)event
{
  if (!self.enabled) {
    [super keyDown:event];
    return;
  }
  if ([[event charactersIgnoringModifiers] isEqualToString:@" "]) {
    [self performClick:self];
  } else {
    [self interpretKeyEvents:@[ event ]];
  }
}

- (void)doCommandBySelector:(SEL)selector
{
  if ([self respondsToSelector:selector]) {
    [super doCommandBySelector:selector];
  } else {
    NSBeep();
  }
}

- (void)cancelOperation:(id)sender
{
  [self.window makeFirstResponder:nil];
}

- (void)insertTab:(id)sender
{
  [self.window selectNextKeyView:self];
}

- (void)insertBacktab:(id)sender
{
  [self.window selectPreviousKeyView:self];
}

- (void)popoverWillShow:(NSNotification *)notification
{
}

- (void)popoverDidClose:(NSNotification *)notification
{
  [super popoverDidClose:notification];
}

@end
