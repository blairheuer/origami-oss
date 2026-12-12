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

#import "DEInspectorAnchorView.h"

#import <array>
#import <vector>

#import <QuartzCore/QuartzCore.h>

#import <EditorUtils/DEEditorDefines.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DECircleView.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEHairlineBorderView.h"

static const int columns = 3;
static const int anchorPointCount = columns * columns;
static const CGFloat radius = 4;

@interface DEInspectorAnchorView ()
@property (nonatomic, assign) NSUInteger highlightedIndex; // [0, 9]
@property (nonatomic, assign) NSUInteger selectionIndex;
@end

@implementation DEInspectorAnchorView {
  DEHairlineBorderView *_background;
  std::array<DECircleView *, anchorPointCount> _circleViews;
  DECircleView *_floatingCircle;
  BOOL _mouseTracking;
  id _observer;
  DEInspectorAnchorMode _mode;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _highlightedIndex = NSNotFound;
  _mode = DEInspectorAnchorModeDefault;

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.backgroundColor = [NSColor clearColor];
  _background.borderColor = [NSColor deAnchorViewOutline];
  [self addSubview:_background];

  for (int i = 0; i < anchorPointCount; i++) {
    DECircleView *circle = [[DECircleView alloc] initWithFrame:CGRectZero];

    [circle setBackgroundColor:[NSColor deWashLightest] forState:DEControlStateNormal];
    [circle setBackgroundColor:[NSColor deTextPrimary] forState:DEControlStateSelected];
    [circle setBackgroundColor:[NSColor lightGrayColor] forState:DEControlStateHighlighted];

    [circle setBorderColor:[NSColor deAnchorViewOutline] forState:DEControlStateNormal];
    [circle setBorderColor:[NSColor deAnchorViewOutline] forState:DEControlStateSelected];
    [circle setBorderColor:[NSColor lightGrayColor] forState:DEControlStateHighlighted];

    _circleViews[i] = circle;
    [self addSubview:circle];
  }

  _floatingCircle = [[DECircleView alloc] initWithFrame:CGRectZero];
  [_floatingCircle setBackgroundColor:[NSColor deAnchorViewSelectedCircle] forState:DEControlStateNormal];
  [_floatingCircle setBorderColor:[NSColor deAnchorViewSelectedCircle] forState:DEControlStateNormal];
  [self addSubview:_floatingCircle];

  return self;
}

#pragma mark - Properties

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  // no op, the background color shouldn't change
}

- (NSColor *)backgroundColor
{
  return _background.backgroundColor;
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _background.borderColor = borderColor;
  [self _enumerateGrid:^(DECircleView *circle, NSUInteger i, BOOL *stop) {
    [circle setBorderColor:borderColor forState:DEControlStateNormal];
  }];
}

- (NSColor *)borderColor
{
  return _background.borderColor;
}

- (void)setSelectedColor:(NSColor *)selectedColor
{
  [_floatingCircle setBackgroundColor:selectedColor forState:DEControlStateNormal];
  [_floatingCircle setBorderColor:selectedColor forState:DEControlStateNormal];
}

- (NSColor *)selectedColor
{
  return [_floatingCircle backgroundColorForState:DEControlStateNormal];
}

- (void)setHighlightedIndex:(NSUInteger)highlightedIndex
{
  DSetterReturnIfSameValue(_highlightedIndex, highlightedIndex);
  _highlightedIndex = highlightedIndex;
  [self _enumerateGrid:^(DECircleView *circle, NSUInteger i, BOOL *stop) {
    circle.highlighted = (self->_highlightedIndex == i);
  }];
  [self noteFocusRingMaskChanged];
  [self setNeedsDisplay:YES];
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

static NSUInteger _indexFromPoint(const CGPoint &point)
{
  const std::vector<CGPoint> points = {
    {0, 0},
    {0.5, 0},
    {1, 0},
    {0, 0.5},
    {0.5, 0.5},
    {1, 0},
    {0, 1},
    {0.5, 1},
    {1, 1},
  };
  for (NSUInteger i = 0; i < points.size(); i++) {
    if (CGPointEqualToPoint(point, points[i])) {
      return i;
    }
  }
  return NSNotFound;
}

- (void)setPoint:(CGPoint)point
{
  if (!CGPointEqualToPoint(_point, point)) {
    _point = point;
    _selectionIndex = _indexFromPoint(_point);
    [self setNeedsLayout:YES];
  }
}

static CGPoint _pointForGridIndex(NSUInteger i)
{
  CGPoint p = {.x = (CGFloat)(i % columns) / (columns - 1), .y = (CGFloat)(i / columns) / (columns - 1)};
  return p;
}

- (void)setSelectionIndex:(NSUInteger)selectionIndex
{
  DSetterReturnIfSameValue(_selectionIndex, selectionIndex);
  _selectionIndex = selectionIndex;
  _point = _pointForGridIndex(_selectionIndex);
  [self sendActionsForControlEvent:DEControlEventValueChanged];
  [self setNeedsLayout:YES];
}

- (void)setMixed:(BOOL)mixed
{
  DSetterReturnIfSameValue(_mixed, mixed);
  _mixed = mixed;
  [self setNeedsLayout:YES];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {40, INFINITY}, .height = 27};
}

- (CGRect)_gridBounds
{
  const CGRect bounds = CGRectInset(self.bounds, radius, radius);
  const CGFloat scale = self.de_backingScaleFactor;
  const CGFloat inset = 1 / (2 * scale);
  return CGRectInset(bounds, inset, inset);
}

- (CGPoint)_originForSelectionIndex:(NSUInteger)i
{
  return _circleViews[i].frame.origin;
}

static CGPoint _scale(const CGPoint &point, const CGSize &size)
{
  return {.x = point.x * size.width, .y = point.y * size.height};
}

- (void)layout
{
  [super layout];
  _background.frame = CGRectInset(self.bounds, radius, radius);
  _floatingCircle.hidden = _mixed;
  [self _layoutCirclesInRect:[self _gridBounds]];
}

- (void)_layoutCirclesInRect:(CGRect)rect
{
  const CGSize size = {radius * 2, radius * 2};
  [self _enumerateGrid:^(DECircleView *circle, NSUInteger i, BOOL *stop) {
    circle.frame = {.origin =
                      {
                        .x = (rect.origin.x + (i % columns * rect.size.width / (columns - 1)) - radius),
                        .y = (rect.origin.y + (i / columns * rect.size.height / (columns - 1)) - radius),
                      },
                    .size = size};
  }];
  _floatingCircle.frame = {.origin = (_selectionIndex == NSNotFound) ? _scale(_point, rect.size)
                                                                     : [self _originForSelectionIndex:_selectionIndex],
                           .size = size};
  [self noteFocusRingMaskChanged];
}

#pragma mark - Focus Ring

/**
 We can get our subview to draw for us, but it will draw in **its** bounds,
 i.e with an origin of 0,0.
 Therefore we have to translate our context.
 */
- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithOvalInRect:_floatingCircle.frame] fill];
}

- (NSRect)focusRingMaskBounds
{
  return _floatingCircle.frame;
}

#pragma mark - Event Handling

- (BOOL)acceptsFirstResponder
{
  return self.enabled;
}

- (BOOL)becomeFirstResponder
{
  BOOL success = [super becomeFirstResponder];
  if (success) {
    [self noteFocusRingMaskChanged];
  }
  return success;
}

/**
 If keys are pressed when using the mouse we need to discard them.
 This is done by pretending we've handled them.
 https://developer.apple.com/library/content/documentation/Cocoa/Conceptual/EventOverview/HandlingMouseEvents/HandlingMouseEvents.html
 */
- (BOOL)performKeyEquivalent:(NSEvent *)event
{
  if (!self.enabled) {
    return NO;
  }
  if (_mouseTracking) {
    return YES;
  }
  return NO;
}

- (void)keyDown:(NSEvent *)event
{
  if (self.enabled) {
    [self interpretKeyEvents:@[ event ]];
  } else {
    [super keyDown:event];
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

- (void)moveLeft:(id)sender
{
  [self _changeSelectedIndexBy:-1];
}

- (void)moveRight:(id)sender
{
  [self _changeSelectedIndexBy:1];
}

- (void)moveUp:(id)sender
{
  [self _changeSelectedIndexBy:-columns];
}

- (void)moveDown:(id)sender
{
  [self _changeSelectedIndexBy:columns];
}

- (void)insertTab:(id)sender
{
  [self.window selectNextKeyView:self];
}

- (void)insertBacktab:(id)sender
{
  [self.window selectPreviousKeyView:self];
}

static CGFloat _roundDown(CGFloat value)
{
  return value > 0.5 ? 0.5 : 0;
}

static CGFloat _roundUp(CGFloat value)
{
  return value < 0.5 ? 0.5 : 1;
}

- (void)_changeSelectedIndexBy:(NSInteger)change
{
  if (_selectionIndex == NSNotFound) {
    if (!NSPointInRect(_point, CGRectMake(0, 0, 1, 1))) {
      // The selection is outside the grid. Any change moves it to the top-left.
      self.selectionIndex = 0;
    } else {
      CGPoint point = _point;
      if (change == -1) { // left
        point.x = _roundDown(point.x);
        point.y = roundToFactor(point.y, 0.5);
      } else if (change == 1) { // right
        point.x = _roundUp(point.x);
        point.y = roundToFactor(point.y, 0.5);
      } else if (change == -columns) { // up
        point.x = roundToFactor(point.x, 0.5);
        point.y = _roundDown(point.y);
      } else if (change == columns) { // down
        point.x = roundToFactor(point.x, 0.5);
        point.y = _roundUp(point.y);
      }
      self.selectionIndex = _indexFromPoint(point);
    }
  } else {
    NSInteger result = (NSInteger)_selectionIndex + change;
    if (result >= 0 && result < anchorPointCount) {
      self.selectionIndex += change;
    } else {
      NSBeep();
    }
  }
}

static CGRect _hitArea(CGRect frame)
{
  return CGRectInset(frame, -radius, 0);
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];

  if (!self.enabled) {
    return;
  }

  _mouseTracking = YES;
  const CGPoint location = [self convertPoint:[event locationInWindow] fromView:nil];
  [self _enumerateGrid:^(DECircleView *circle, NSUInteger i, BOOL *stop) {
    const CGRect hitArea = _hitArea(circle.frame);
    if ([self mouse:location inRect:hitArea]) {
      self.mixed = NO;
      self.selectionIndex = i;
    }
  }];
}

- (void)mouseDragged:(NSEvent *)event
{
  if (!self.enabled) {
    self.highlightedIndex = NSNotFound;
    [super mouseDragged:event];
    return;
  }
  const CGPoint location = [self convertPoint:[event locationInWindow] fromView:nil];
  __block BOOL found = NO;
  [self _enumerateGrid:^(DECircleView *circle, NSUInteger i, BOOL *stop) {
    const CGRect hitArea = _hitArea(circle.frame);
    if ([self mouse:location inRect:hitArea]) {
      self.selectionIndex = i;
      self.mixed = NO;
      *stop = found = YES;
    }
  }];
  if (!found) {
    self.highlightedIndex = NSNotFound;
  }
}

- (void)mouseUp:(NSEvent *)event
{
  _mouseTracking = NO;
  [super mouseUp:event];
}

- (void)_modeHasChangedToPositionUpdate:(BOOL)positionUpdate
{
  _mode = positionUpdate ? DEInspectorAnchorModePositionUpdate : DEInspectorAnchorModeDefault;
  [_delegate anchorView:self modeChanged:_mode];
}

- (DEInspectorAnchorMode)mode
{
  return _mode;
}

- (void)updateLayer
{
  [super updateLayer];
  NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
  if (self.mouseHover && _allowPositionUpdate) {
    [self _modeHasChangedToPositionUpdate:(([NSApp currentEvent].modifierFlags & NSEventModifierFlagOption) != 0)];
    if (_observer) {
      auto __weak weakSelf = self;
      _observer = [center addObserverForName:DEKeyboardFlagsChangedNotification
                                      object:nil
                                       queue:nil
                                  usingBlock:^(NSNotification *notification) {
                                    [weakSelf _modeHasChangedToPositionUpdate:(([NSApp currentEvent].modifierFlags &
                                                                                NSEventModifierFlagOption) != 0)];
                                  }];
    }
  } else {
    if (_observer) {
      [center removeObserver:_observer];
      _observer = nil;
      [self _modeHasChangedToPositionUpdate:NO];
    }
  }
}

#pragma mark - Misc

- (void)_enumerateGrid:(void (^)(DECircleView *circle, NSUInteger i, BOOL *stop))block
{
  if (block) {
    BOOL stop = NO;
    for (int i = 0; i < anchorPointCount; i++) {
      DECircleView *circleView = _circleViews[i];
      block(circleView, i, &stop);
      if (stop) {
        break;
      }
    }
  }
}

@end
