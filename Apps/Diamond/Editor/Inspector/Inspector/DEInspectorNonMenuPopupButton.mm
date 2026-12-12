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

#import "DEInspectorNonMenuPopupButton.h"

#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEControlStateUtils.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>

#import "DEHairlineBorderView.h"
#import "DEPopupArrowsView.h"

using namespace diamond;

@implementation DEInspectorNonMenuPopupButton {
  DEPopupArrowsView *_arrows;
  state_color_map _arrowColors;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _arrows = [[DEPopupArrowsView alloc] initWithFrame:CGRectZero];
  [self addSubview:_arrows];

  self.centerAlignTitle = NO;

  return self;
}

#pragma mark - Properties

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (NSColor *)arrowsColorForState:(DEControlState)state
{
  return colorForState(_arrowColors, state);
}

- (void)setArrowsColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_arrowColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (void)setEnabled:(BOOL)enabled
{
  super.enabled = enabled;
  _arrows.hidden = !enabled;
}

- (void)setDownArrowOnly:(BOOL)downArrowOnly
{
  _arrows.downArrowOnly = downArrowOnly;
}

- (BOOL)downArrowOnly
{
  return _arrows.downArrowOnly;
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];

  // Size and position our arrows
  const CGRect bounds = self.bounds;
  const CGSize arrowSize = [_arrows sizeThatFits:bounds.size];

  _arrows.frame = {.origin = CGPointMake(CGRectGetMaxX(bounds) - (arrowSize.width + 6), 0),
                   .size = CGSizeMake(arrowSize.width, bounds.size.height)};
}

- (void)updateLayer
{
  [super updateLayer];
  _arrows.strokeColor = [self arrowsColorForState:self.state];
}

@end
