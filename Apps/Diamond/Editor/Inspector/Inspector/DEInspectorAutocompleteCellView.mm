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

#import "DEInspectorAutocompleteCellView.h"

#import <DesktopUIUtils/NSImage+Color.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEInspectorColorPalette.h"

using namespace diamond::inspector;

@implementation DEInspectorAutocompleteCellView {
  NSImage *_icon;
  NSImage *_selectedIcon;
  NSImageView *_iconView;
  NSTextField *_titleField;
  NSTextField *_subtitleField;
}

- (instancetype)initWithFrame:(CGRect)frame
                        title:(NSString *)title
                     subtitle:(NSString *)subtitle
                     iconName:(NSString *)iconName
{
  NSParameterAssert(title);

  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _title = [title copy];
  _subtitle = [subtitle copy];
  _iconName = [iconName copy];

  // Load the icons and cache them so we can easily switch them based on our selection state
  _icon = [NSImage imageNamed:iconName];
  _selectedIcon = _selectedIcon = [_icon tintWithColor:palette::menuText(YES /* selected */)];
  [_icon setTemplate:YES];

  // Create the controls for this view
  _titleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _titleField.bordered = NO;
  _titleField.editable = NO;
  _titleField.selectable = NO;
  _titleField.maximumNumberOfLines = 1;
  _titleField.lineBreakMode = NSLineBreakByTruncatingTail;
  _titleField.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
  _titleField.textColor = palette::menuText();
  _titleField.stringValue = _title ?: @"";
  [self addSubview:_titleField];

  _subtitleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _subtitleField.bordered = NO;
  _subtitleField.editable = NO;
  _subtitleField.selectable = NO;
  _subtitleField.maximumNumberOfLines = 1;
  _subtitleField.lineBreakMode = NSLineBreakByTruncatingTail;
  _subtitleField.font = [NSFont systemFontOfSize:9 weight:NSFontWeightRegular];
  _subtitleField.textColor = palette::lightText();
  _subtitleField.stringValue = _subtitle ?: @"";
  [self addSubview:_subtitleField];

  _iconView = [[NSImageView alloc] initWithFrame:CGRectZero];
  _iconView.image = _icon;
  _iconView.imageScaling = NSImageScaleProportionallyDown;
  [self addSubview:_iconView];

  [self setFieldBackgroundColors:_selected];

  return self;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;

  [self setFieldBackgroundColors:selected];
}

- (void)setFieldBackgroundColors:(BOOL)selected
{
  // Update colors based on our selected state
  NSColor *textColor = palette::menuText(selected);
  NSColor *subtitleColor = palette::lightText();
  _titleField.textColor = textColor;
  _subtitleField.textColor = selected ? textColor : subtitleColor;
  _iconView.image = selected ? _selectedIcon : _icon;

  NSColor *color = palette::menuBackground(_selected);
  _titleField.backgroundColor = color;
  _subtitleField.backgroundColor = color;
  self.backgroundColor = color;

  [self setNeedsDisplay:YES];
}

- (void)layout
{
  [super layout];

  const CGSize boundsSize = self.bounds.size;
  const CGPoint midPoint = (CGPoint) {boundsSize.width / 2, boundsSize.height / 2};
  const CGFloat padding = 4.f;
  const CGFloat heightMinusPadding = boundsSize.height - (padding * 2);
  const CGFloat yOrigin = midPoint.y - (heightMinusPadding / 2);

  CGFloat remainingSpace = boundsSize.width - (padding * 2);
  CGFloat xOrigin = padding;

  // Layout the image
  _iconView.frame = CGRectMake(xOrigin, yOrigin, heightMinusPadding, heightMinusPadding);
  remainingSpace -= heightMinusPadding + padding;
  xOrigin = CGRectGetMaxX(_iconView.frame) + padding;

  const CGFloat screenScale = self.de_backingScaleFactor;

  BOOL hasSubtitle = _subtitle.length > 0;
  if (hasSubtitle) {
    // Layout both the text fields to be centered vertically
    CGSize titleSize = [_titleField sizeThatFits:{remainingSpace, boundsSize.height}];
    CGSize subtitleSize = [_subtitleField sizeThatFits:{remainingSpace, boundsSize.height}];
    CGFloat totalHeight = titleSize.height + subtitleSize.height;
    CGFloat titleOrigin = midPoint.y - (totalHeight / 2);
    _titleField.frame =
      roundRectToPixelGrid(CGRectMake(xOrigin, titleOrigin, remainingSpace, titleSize.height), screenScale);
    titleOrigin += titleSize.height;
    _subtitleField.frame =
      roundRectToPixelGrid(CGRectMake(xOrigin, titleOrigin, remainingSpace, subtitleSize.height), screenScale);
  } else {
    // Just layout the title to be centered vertically
    CGSize calculatedSize = [_titleField sizeThatFits:{remainingSpace, boundsSize.height}];
    _titleField.frame = roundRectToPixelGrid(
      CGRectMake(xOrigin, midPoint.y - (calculatedSize.height / 2), calculatedSize.width, calculatedSize.height),
      screenScale);
  }
}

+ (CGFloat)defaultCellHeight
{
  return 40;
}

- (CGSize)sizeThatFits:(CGSize)size
{
  CGFloat labelWidth = MAX([_titleField sizeThatFits:size].width, [_subtitleField sizeThatFits:size].width);
  const CGFloat padding = 4.f;
  const CGFloat heightMinusPadding = self.class.defaultCellHeight - (padding * 2);

  // Left padding, icon, padding before text, text, padding on right hand edge
  CGFloat widthWithLabelAndPadding = padding + heightMinusPadding + padding + labelWidth + padding;

  return (CGSize) {MIN(size.width, widthWithLabelAndPadding), MIN(self.class.defaultCellHeight, size.height)};
}

@end
