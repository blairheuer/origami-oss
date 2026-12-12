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

#import "DEInspectorSectionTitleView.h"

#import <Inspector/DEInspectorColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELineView.h>
#import <ViewUtils/NSTextField+DEAdditions.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEInspectorArrowView.h"

@implementation DEInspectorSectionTitleView {
  DEInspectorArrowView *_arrowView;
  NSTextField *_titleField;
  DELineView *_borderMinY;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _arrowView = [[DEInspectorArrowView alloc] initWithFrame:CGRectZero];
  _arrowView.selected = YES;
  [self addSubview:_arrowView];

  _titleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _titleField.stringValue = @"";
  _titleField.editable = NO;
  _titleField.selectable = NO;
  _titleField.bordered = NO;
  _titleField.drawsBackground = NO;
  _titleField.allowsExpansionToolTips = YES;
  _titleField.lineBreakMode = NSLineBreakByTruncatingTail;
  _titleField.font = [NSFont systemFontOfSize:11 weight:NSFontWeightBold];
  _titleField.textColor = [NSColor deSidebarCategory];
  [self addSubview:_titleField];

  [self addTarget:self action:@selector(_onMouseUpInside:) forControlEvents:DEControlEventMouseUpInside];

  return self;
}

#pragma mark - Properties

- (void)setExpanded:(BOOL)expanded
{
  _arrowView.selected = expanded;
}

- (BOOL)expanded
{
  return _arrowView.selected;
}

- (void)setTitle:(NSString *)title
{
  _titleField.stringValue = title ?: @"";
}

- (NSString *)title
{
  return _titleField.stringValue;
}

- (void)setHighlighted:(BOOL)highlighted
{
  super.highlighted = highlighted;
  _arrowView.highlighted = highlighted;
}

#pragma mark - Actions

- (void)addArrowTarget:(id)target action:(SEL)action forControlEvents:(DEControlEvents)controlEvents
{
  [_arrowView addTarget:target action:action forControlEvents:controlEvents];
}

- (void)_onMouseUpInside:(id)sender
{
  [_arrowView sendActionsForControlEvent:DEControlEventMouseUpInside];
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;

  // If the title view is not used, then do not try to layout its children. Otherwise, we
  // end up crashing due to insets on empty rectangles having infinite positions on 10.11.
  if (CGRectEqualToRect(bounds, CGRectZero)) {
    return;
  }

  const CGRect contentBounds = CGRectInset(bounds, 6, 0);
  const CGFloat scale = self.de_backingScaleFactor;

  CGRect arrowFrame = CGRectMake(CGRectGetMinX(contentBounds), 0, 0, 0);
  const CGSize arrowSize = [_arrowView sizeThatFits:CGSizeZero];
  arrowFrame.origin.y = roundToPixelGrid(CGRectGetMidY(contentBounds) - (arrowSize.height / 2), scale);
  arrowFrame.size = arrowSize;
  _arrowView.frame = arrowFrame;

  const CGSize textSize = [_titleField de_sizeThatFits:contentBounds.size];
  const CGFloat padding = 2;
  _titleField.frame = {.origin =
                         {
                           .x = CGRectGetMaxX(arrowFrame) + padding,
                           .y = roundToPixelGrid(CGRectGetMidY(contentBounds) - (textSize.height / 2), scale),
                         },
                       .size = {
                         .width = contentBounds.size.width - padding - arrowFrame.size.width,
                         .height = textSize.height,
                       }};

  const CGFloat hairlineHeight = 1;
  _borderMinY.frame = {.origin = {.x = bounds.origin.x, .y = CGRectGetMinY(bounds)},
                       .size = {
                         .width = bounds.size.width,
                         .height = hairlineHeight,
                       }};
}

@end
