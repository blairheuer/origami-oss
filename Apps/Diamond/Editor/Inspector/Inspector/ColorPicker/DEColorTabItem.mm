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

#import "DEColorTabItem.h"

#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <Utils/DSetterDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kDEColorTabItemSpacing = 6.0;
static const CGFloat kDEColorTabItemIconSize = 14.0;
static const CGFloat kDEColorTabItemInnerViewHeight = 20.0;

@implementation DEColorTabItem {
  DYContainer *_root;
  DYView *_containerView;

  NSView *_mainView;

  DYImageView *_iconView;
  DYLabel *_titleField;
  DYView *_tintedBar;

  NSImage *_icon;
  NSImage *_selectedIcon;

  NSString *_title;

  NSClickGestureRecognizer *_clickRecognizer;
  id _target;
  SEL _action;
}

- (NSAttributedString *)_titleAttrString
{
  return [[NSAttributedString alloc]
    initWithString:_title
        attributes:@{
          NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightMedium],
          NSForegroundColorAttributeName : _selected && _tintColor ? _tintColor : [NSColor textColor],
          NSBackgroundColorAttributeName : [NSColor clearColor],
        }];
}

- (instancetype)initWithView:(NSView *)view title:(NSString *)title iconName:(nullable NSString *)iconName
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _selected = NO;
  _icon = iconName ? [NSImage imageNamed:iconName] : nil;
  _selectedIcon = _icon;
  _title = [title copy];
  _mainView = view;

  _containerView = [DYView new];
  _root = [DYContainer newWithView:_containerView];
  _root.direction = DYContainerDirectionVertical;
  _root.verticalSpacing = [DYSpacing Fixed:kDEColorTabItemSpacing];
  _root.alignment = DYAlignmentCenter;
  [self addSubview:_containerView];

  DYContainer *innerContainer = [DYContainer newWithView:[DYView new]];

  innerContainer.horizontalSpacing = [DYSpacing Fixed:kDEColorTabItemSpacing];
  innerContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEColorTabItemInnerViewHeight]];
  innerContainer.alignment = DYAlignmentCenter;
  innerContainer.direction = DYContainerDirectionHorizontal;

  [_root addChild:innerContainer];

  if (_icon) {
    _iconView = [DYImageView new];
    _iconView.image = _icon;
    [_iconView.image setTemplate:YES];
    DYNode *iconNode = [DYNode newWithView:_iconView];
    iconNode.size = [DYSize Same:[DYDimension Fixed:kDEColorTabItemIconSize]];

    [innerContainer addChild:iconNode];
  }

  _titleField = [[DYLabel alloc] initWithAttributedString:[self _titleAttrString]];

  DYNode *titleNode = [DYNode newWithView:_titleField];
  titleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [innerContainer addChild:titleNode];

  _tintedBar = [DYView new];
  _tintedBar.backgroundColor = [NSColor clearColor];
  DYNode *tintedBarNode = [DYNode newWithView:_tintedBar];
  tintedBarNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:2.]];
  [_root addChild:tintedBarNode];

  _clickRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_click:)];
  [self addGestureRecognizer:_clickRecognizer];

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

- (void)dealloc
{
  [self removeGestureRecognizer:_clickRecognizer];
}

#pragma mark - Actions

- (void)setTarget:(id)target action:(SEL)action
{
  _target = target;
  _action = action;
}

- (void)_click:(NSClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized && _action && _target) {
    [NSApp sendAction:_action to:_target from:self];
  }
}

#pragma mark - Getters & Setters

- (void)setTintColor:(nullable NSColor *)tintColor
{
  DSetterReturnIfEqualObjects(_tintColor, tintColor);
  _tintColor = tintColor;

  if (_icon) {
    if (tintColor == nil) {
      _selectedIcon = _icon;
    } else {
      _selectedIcon = [_icon tintWithColor:tintColor];
    }
  }

  [self setNeedsDisplay:YES];
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;

  if (_tintColor) {
    if (_iconView) {
      _iconView.image = selected ? _selectedIcon : _icon;
    }
    [_titleField setAttributedString:[self _titleAttrString]];
    _tintedBar.backgroundColor = selected ? _tintColor : [NSColor clearColor];
    [self setNeedsDisplay:YES];
  }
}

- (NSView *)mainView
{
  return _mainView;
}

@end

NS_ASSUME_NONNULL_END
