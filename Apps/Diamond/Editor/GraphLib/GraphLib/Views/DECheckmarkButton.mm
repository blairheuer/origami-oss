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

#import "DECheckmarkButton.h"

#import <EditorLib/DEStyle.h>
#import <OrigamiStyles/DEColor.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DECheckmarkPath.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/NSView+LightweightMouseEntered.h>

static const CGFloat kCheckmarkSize = 10.0;

@implementation DECheckmarkButton {
  BOOL _checked;
  CALayer *_outline;
  CAShapeLayer *_checkmark;
}

@dynamic font;

+ (CGSize)defaultSize
{
  return (CGSize) {kCheckmarkSize, kCheckmarkSize};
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
  _outline.bounds = CGRectMake(0, 0, kCheckmarkSize, kCheckmarkSize);
  [self.layer addSublayer:_outline];

  NSGestureRecognizer *sg = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_selectForToggle:)];
  [self addGestureRecognizer:sg];

  _checkmark = [CAShapeLayer new];
  [_checkmark de_disableActions];
  _checkmark.path = deCheckmarkPathSmall();
  [self.layer addSublayer:_checkmark];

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
  [self setNeedsLayout];
}

- (void)layout
{
  _outline.frame = self.bounds;
  _checkmark.frame = self.bounds;
  _checkmark.opacity = self.checked ? 1. : 0.;

  if (deColorEnabled()) {
    _checkmark.fillColor = [NSColor selectedMenuItemTextColor].CGColor;
    if (self.checked) {
      _outline.backgroundColor = _style.fieldBackgroundAccentColor.CGColor;
      _outline.borderColor = [NSColor separatorColor].CGColor;
    } else {
      _outline.backgroundColor = _style.parentBackground.CGColor;
      _outline.borderColor = _style.fieldStrokeColor.CGColor;
    }
    _outline.borderWidth = 0.5;
  } else {
    _checkmark.fillColor = _style.fieldColor.CGColor;
    _outline.backgroundColor = [NSColor colorWithWhite:1. alpha:(_hovered ? 0.5 : 0.3)].CGColor;
    _outline.borderWidth = 0;
  }
}

- (void)toggle
{
  self.checked = !self.checked;

  [self sendAction:self.action to:self.target];
}

- (void)setChecked:(BOOL)checked
{
  DSetterReturnIfSameValue(_checked, checked);

  _checked = checked;
  [self setNeedsLayout];
}

- (void)mouseEntered:(NSEvent *)theEvent
{
  self.hovered = YES;
  [self setNeedsLayout];
}

- (void)mouseExited:(NSEvent *)theEvent
{
  self.hovered = NO;
  [self setNeedsLayout];
}

- (void)_selectForToggle:(NSGestureRecognizer *)r
{
  if (r.state == NSGestureRecognizerStateRecognized) {
    [self toggle];
  }
}

- (void)setNeedsLayout
{
  [self setNeedsLayout:YES];
}

@end
