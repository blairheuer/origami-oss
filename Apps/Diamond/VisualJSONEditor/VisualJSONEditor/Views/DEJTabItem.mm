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

#import "DEJTabItem.h"

static const CGFloat kDEJTabItemIconSize = 16.0;
static const CGFloat kDEJTabItemTintBarHeight = 2.0;

@implementation DEJTabItem {
  NSImageView *_iconView;
  NSView *_tintedBar;
  NSView *_contentView;

  NSClickGestureRecognizer *_clickRecognizer;
  __weak id _target;
  SEL _action;
}

- (instancetype)initWithSystemSymbolName:(NSString *)systemSymbolName
                accessibilityDescription:(NSString *)accessibilityDescription
                                 content:(NSView *)content
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _contentView = content;
  _selected = NO;
  _tintColor = [NSColor controlAccentColor];
  self.toolTip = accessibilityDescription;

  // Create SF Symbol image
  NSImage *symbolImage = [NSImage imageWithSystemSymbolName:systemSymbolName
                                   accessibilityDescription:accessibilityDescription];

  // Icon view
  _iconView = [[NSImageView alloc] initWithFrame:NSZeroRect];
  _iconView.image = symbolImage;
  _iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
  [_iconView setContentTintColor:[NSColor secondaryLabelColor]];
  [self addSubview:_iconView];

  // Tinted bottom bar
  _tintedBar = [[NSView alloc] initWithFrame:NSZeroRect];
  _tintedBar.wantsLayer = YES;
  _tintedBar.layer.backgroundColor = [NSColor clearColor].CGColor;
  [self addSubview:_tintedBar];

  // Click gesture
  _clickRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_handleClick:)];
  _clickRecognizer.delaysPrimaryMouseButtonEvents = NO;
  [self addGestureRecognizer:_clickRecognizer];

  return self;
}

- (void)dealloc
{
  [self removeGestureRecognizer:_clickRecognizer];
}

- (void)layout
{
  [super layout];

  CGFloat width = NSWidth(self.bounds);
  CGFloat height = NSHeight(self.bounds);

  // Tinted bar at the bottom
  _tintedBar.frame = NSMakeRect(0, 0, width, kDEJTabItemTintBarHeight);

  // Center icon vertically above tinted bar
  CGFloat availableHeight = height - kDEJTabItemTintBarHeight;
  CGFloat iconY = kDEJTabItemTintBarHeight + (availableHeight - kDEJTabItemIconSize) / 2.0;
  CGFloat iconX = (width - kDEJTabItemIconSize) / 2.0;
  _iconView.frame = NSMakeRect(iconX, iconY, kDEJTabItemIconSize, kDEJTabItemIconSize);
}

#pragma mark - Actions

- (void)setTarget:(nullable id)target action:(nullable SEL)action
{
  _target = target;
  _action = action;
}

- (void)_handleClick:(NSClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized && _action && _target) {
    [NSApp sendAction:_action to:_target from:self];
  }
}

#pragma mark - Properties

- (void)setSelected:(BOOL)selected
{
  if (_selected == selected) {
    return;
  }
  _selected = selected;
  [self _updateAppearance];
}

- (void)setTintColor:(nullable NSColor *)tintColor
{
  if ([_tintColor isEqual:tintColor]) {
    return;
  }
  _tintColor = [tintColor copy];
  [self _updateAppearance];
}

- (void)_updateAppearance
{
  NSColor *color = _selected ? (_tintColor ?: [NSColor controlAccentColor]) : [NSColor secondaryLabelColor];

  [_iconView setContentTintColor:color];
  _tintedBar.layer.backgroundColor =
    _selected ? (_tintColor ?: [NSColor controlAccentColor]).CGColor : [NSColor clearColor].CGColor;

  [self setNeedsDisplay:YES];
}

@end
