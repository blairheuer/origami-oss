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

#import "DEInspectorPublishPortButton.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEControlStateUtils.h>
#import <ViewUtils/DEGraphicsUtils.h>

#import "DEInspectorColorPalette.h"

static CGPathRef _createPlusPathInRect(const CGRect &rect) CF_RETURNS_RETAINED
{
  const CGPoint vertical[] = {
    {CGRectGetMidX(rect), CGRectGetMinY(rect)},
    {CGRectGetMidX(rect), CGRectGetMaxY(rect)},
  };
  const CGPoint horizontal[] = {
    {CGRectGetMinX(rect), CGRectGetMidY(rect)},
    {CGRectGetMaxX(rect), CGRectGetMidY(rect)},
  };
  CGMutablePathRef path = CGPathCreateMutable();
  CGPathAddLines(path, NULL, vertical, ARRAY_COUNT(vertical));
  CGPathAddLines(path, NULL, horizontal, ARRAY_COUNT(horizontal));
  return path;
}

using namespace diamond;
using namespace diamond::inspector;

@interface DEInspectorPublishPortButton () <CALayerDelegate>
@end

@implementation DEInspectorPublishPortButton {
  CAShapeLayer *_circleLayer;
  CAShapeLayer *_plusLayer;
  NSImageView *_targetView;

  state_color_map _unpublishedBackgroundColors;
  state_color_map _publishedLightModeBackgroundColors;
  state_color_map _publishedDarkModeBackgroundColors;
}

- (instancetype)initWithFrame:(CGRect)rect
{
  self = [super initWithFrame:rect];
  if (!self) {
    return nil;
  }

  CALayer *layer = self.layer;

  _circleLayer = [CAShapeLayer new];
  _circleLayer.delegate = self;
  [layer addSublayer:_circleLayer];

  _plusLayer = [CAShapeLayer new];
  _plusLayer.delegate = self;
  _plusLayer.lineCap = kCALineCapRound;
  _plusLayer.lineWidth = 1;
  _plusLayer.strokeColor = [NSColor whiteColor].CGColor;
  [layer addSublayer:_plusLayer];

  _targetView = [NSImageView new];
  NSImage *const image = [NSImage imageWithSystemSymbolName:@"scope" accessibilityDescription:@"scope"];
  NSImageSymbolConfiguration *const config = [NSImageSymbolConfiguration configurationWithPointSize:12
                                                                                             weight:NSFontWeightBold];
  _targetView.image = [image imageWithSymbolConfiguration:config];
  _targetView.contentTintColor = palette::fill(YES);
  _targetView.toolTip = NSLocalizedString(@"Go to patch", nil);
  [self addSubview:_targetView];

  [self setBackgroundColor:palette::lightText() forState:DEControlStateNormal published:NO];
  [self setBackgroundColor:palette::fill(YES) forState:DEControlStateHighlighted published:NO];
  [self _setPublishedBackgroundColor:palette::fill(NO) darkMode:palette::lightText() forState:DEControlStateNormal];
  [self _setPublishedBackgroundColor:palette::fill(NO)
                            darkMode:palette::lightText()
                            forState:DEControlStateHighlighted];

  return self;
}

#pragma mark - Properties

- (NSColor *)backgroundColorForState:(DEControlState)state
{
  if (_published) {
    if ([NSColor deIsDarkMode]) {
      return colorForState(_publishedDarkModeBackgroundColors, state);
    } else {
      return colorForState(_publishedLightModeBackgroundColors, state);
    }
  } else {
    return colorForState(_unpublishedBackgroundColors, state);
  }
}

- (void)_setPublishedBackgroundColor:(NSColor *)lightModeColor
                            darkMode:(NSColor *)darkModeColor
                            forState:(DEControlState)state
{
  if (setColorForState(_publishedLightModeBackgroundColors, lightModeColor, state)) {
    [self setNeedsDisplay:YES];
  }
  if (setColorForState(_publishedDarkModeBackgroundColors, darkModeColor, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state published:(BOOL)published
{
  if (published) {
    if (setColorForState(_publishedDarkModeBackgroundColors, color, state)) {
      [self setNeedsDisplay:YES];
    }
    if (setColorForState(_publishedLightModeBackgroundColors, color, state)) {
      [self setNeedsDisplay:YES];
    }
  } else {
    if (setColorForState(_unpublishedBackgroundColors, color, state)) {
      [self setNeedsDisplay:YES];
    }
  }
}

- (void)setPublished:(BOOL)published
{
  _published = published;
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

const CGSize kPublishButtonSize = {14, 14};

- (NSSize)sizeThatFits:(NSSize)size
{
  return kPublishButtonSize;
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;

  const CGSize circleSize = {9, 9};
  const CGRect circleBounds = {.origin = CGPointZero, .size = circleSize};
  _circleLayer.bounds = circleBounds;
  _circleLayer.position = DERectGetMid(bounds);
  CGPathRef circlePath = CGPathCreateWithEllipseInRect(circleBounds, NULL);
  _circleLayer.path = circlePath;
  CGPathRelease(circlePath);

  const CGSize plusSize = CGRectInset(circleBounds, 2, 2).size;
  const CGRect plusBounds = {.origin = CGPointZero, .size = plusSize};
  _plusLayer.bounds = plusBounds;
  _plusLayer.position = DERectGetMid(bounds);
  CGPathRef plusPath = _createPlusPathInRect(plusBounds);
  _plusLayer.path = plusPath;
  CGPathRelease(plusPath);

  _targetView.frame = {.origin = CGPointZero, .size = kPublishButtonSize};
}

- (void)updateLayer
{
  [super updateLayer];
  const CATransform3D shrink = CATransform3DMakeScale(0.6, 0.6, 1);
  if (_published) {
    self.toolTip = nil;
    _targetView.hidden = NO;
    _circleLayer.transform = shrink;
    _circleLayer.hidden = YES;
    _plusLayer.transform = shrink;
    _plusLayer.hidden = YES;
  } else {
    self.toolTip = NSLocalizedString(@"Add patch", nil);
    _targetView.hidden = YES;
    if (self.mouseHover || self.selected) {
      _circleLayer.transform = CATransform3DIdentity;
      _circleLayer.fillColor = palette::fill(YES).CGColor;
      _circleLayer.hidden = NO;
      _plusLayer.transform = CATransform3DIdentity;
      _plusLayer.hidden = NO;
    } else {
      _circleLayer.transform = shrink;
      _circleLayer.fillColor = [self backgroundColorForState:self.state].CGColor;
      _circleLayer.hidden = NO;
      _plusLayer.transform = shrink;
      _plusLayer.hidden = YES;
    }
  }
}

#pragma mark - Event Handling

- (BOOL)acceptsFirstResponder
{
  return NO;
}

#pragma mark - Implicit Animations

- (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)key
{
  if (layer == _circleLayer) {
    NSSet *allowlist = [NSSet setWithArray:@[ @"transform", @"fillColor" ]];
    if ([allowlist containsObject:key]) {
      return nil; // animations enabled
    }
    return (id)[NSNull null]; // animations disabled
  } else if (layer == _plusLayer) {
    NSSet *allowlist = [NSSet setWithArray:@[ @"transform", @"hidden" ]];
    if ([allowlist containsObject:key]) {
      return nil; // animations enabled
    }
    return (id)[NSNull null]; // animations disabled
  }
  return nil;
}

@end
