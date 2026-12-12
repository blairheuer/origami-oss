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

#import "DEInspectorSectionView.h"

#import <Common/DPlatformDefines.h>
#import <Inspector/DEInspectorRowStackView.h>
#import <Inspector/DEInspectorSectionTitleView.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>

@implementation DEInspectorSectionView {
  DEInspectorSectionTitleView *_titleView;
}

- (instancetype)init
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _hasHeader = YES;
  _contentInsets = {4, 10, 13, 12};

  _titleView = [[DEInspectorSectionTitleView alloc] initWithFrame:CGRectZero];
  [_titleView addArrowTarget:self
                      action:@selector(_onArrowEvent:)
            forControlEvents:(DEControlEventMouseUpInside | DEControlEventKeyDown)];
  _stackView = [DEInspectorRowStackView new];
  [self addSubview:_titleView];
  [self addSubview:_stackView];
  return self;
}

#pragma mark - Properties

- (void)setExpanded:(BOOL)expanded
{
  DSetterReturnIfSameValue(_titleView.expanded, expanded);
  _titleView.expanded = expanded;
  [self setNeedsLayout:YES];
}

- (BOOL)expanded
{
  return _titleView.expanded;
}

- (void)setContentInsets:(NSEdgeInsets)contentInsets
{
  if (NSEdgeInsetsEqual(_contentInsets, contentInsets)) {
    return;
  }
  _contentInsets = contentInsets;
  [self setNeedsLayout:YES];
}

- (void)setTitle:(NSString *)title
{
  DSetterReturnIfEqualObjects(_titleView.title, title);
  _titleView.title = title;
  [self setNeedsLayout:YES];
}

- (NSString *)title
{
  return _titleView.title;
}

- (void)setHasHeader:(BOOL)hasHeader
{
  DSetterReturnIfSameValue(_hasHeader, hasHeader);
  _hasHeader = hasHeader;
  [self setNeedsLayout:YES];
}

#pragma mark - Actions

- (void)_onArrowEvent:(id)sender
{
  [_delegate onArrowClickInSection:self];
}

#pragma mark - Layout & Display

static const CGFloat titleHeight = 26;

- (CGSize)sizeThatFits:(CGSize)size
{
  return {
    .width = 0,
    .height = (_hasHeader ? titleHeight : 0) +
      (self.expanded ? ([_stackView sizeThatFits:CGSizeZero].height + _contentInsets.top + _contentInsets.bottom) : 0)};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;

  if (!_hasHeader) {
    [_titleView removeFromSuperview];
  } else if (!_titleView.superview) {
    [self addSubview:_titleView];
  }
  if (_hasHeader) {
    CGRect titleFrame = bounds;
    titleFrame.size.height = titleHeight;
    _titleView.frame = titleFrame;
  }

  const BOOL expanded = self.expanded;
  _stackView.hidden = !expanded;
  if (expanded) {
    CGRect stackFrame = bounds;
    if (_hasHeader) {
      stackFrame.origin.y = CGRectGetMaxY(_titleView.frame);
    }
    stackFrame.size.height = CGRectGetMaxY(bounds) - stackFrame.origin.y;
    _stackView.frame = DEEdgeInsetsInsetRect(stackFrame, _contentInsets);
  }
}

#pragma mark - Misc

- (void)addRow:(NSView<DEInspectorRow> *)row
{
  [_stackView addRow:row];
  [self setNeedsLayout:YES];
}

- (void)setRows:(NSArray<NSView<DEInspectorRow> *> *)rows
{
  [_stackView setRows:rows];
  [self setNeedsLayout:YES];
}

@end
