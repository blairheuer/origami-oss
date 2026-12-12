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

#import "DEInspectorArrowView.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>

@implementation DEInspectorArrowView {
  CAShapeLayer *_shapeLayer;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  super.selected = YES;
  _shapeLayer = [CAShapeLayer new];

  NSImage *nsImage = [NSImage imageWithSystemSymbolName:@"chevron.down" accessibilityDescription:@"Disclosure button"];
  NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:9
                                                                                       weight:NSFontWeightBold
                                                                                        scale:NSImageSymbolScaleSmall];
  NSImage *nsImageWithConfig = [nsImage imageWithSymbolConfiguration:config];
  _shapeLayer.contents = nsImageWithConfig;

  [_shapeLayer de_disableActions];
  [self.layer addSublayer:_shapeLayer];
  self.alphaValue = 0.6;

  return self;
}

#pragma mark - Properties

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(self.selected, selected);
  super.selected = selected;
  [self noteFocusRingMaskChanged];
}

- (BOOL)acceptsFirstResponder
{
  return NO;
}

#pragma mark - Layout & Display

- (CGSize)sizeThatFits:(CGSize)size
{
  return {.width = 14, .height = 14};
}

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;

  _shapeLayer.bounds = CGRectMake(0, 0, 12, 7);
  _shapeLayer.position = {bounds.size.width / 2, bounds.size.height / 2};
}

static CGFloat rotation = M_PI / 2;

- (void)updateLayer
{
  [super updateLayer];

  _shapeLayer.affineTransform = self.selected ? CGAffineTransformIdentity : CGAffineTransformMakeRotation(rotation * 3);
  [_shapeLayer.contents lockFocus];
  [[NSColor deChevronHighlighted] set];
  NSRect imageRect = {NSZeroPoint, [_shapeLayer.contents size]};
  NSRectFillUsingOperation(imageRect, NSCompositingOperationSourceIn);
  [_shapeLayer.contents unlockFocus];
}

@end
