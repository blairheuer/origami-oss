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

#import "DETableStylePickerTitleSubtitleRowItem.h"

#import <QuartzCore/QuartzCore.h>

#import <DEView/DEView.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>

#import "DEInspectorColorPalette.h"
#import "DETableStylePickerController.h"

using namespace diamond::inspector;

@interface DETableStylePickerTitleSubtitleRowView : DEView

@property (nonatomic, copy) NSAttributedString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) BOOL activated;
@property (nonatomic, assign) BOOL hovered;
@property (nonatomic, assign) BOOL pressed;
@property (nonatomic, strong) NSImage *image;

@end

@implementation DETableStylePickerTitleSubtitleRowView {
  NSTextField *_titleField;
  NSTextField *_subtitleField;
  NSImageView *_imageView;
  CALayer *_highlightBackground;
}

#define SPACING 0.0

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _highlightBackground = [CALayer new];
  _highlightBackground.backgroundColor = palette::menuBackground(true).CGColor;
  _highlightBackground.cornerRadius = 3;
  _highlightBackground.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
  _highlightBackground.hidden = YES;
  [_highlightBackground de_disableActions];
  [self.layer addSublayer:_highlightBackground];

  _titleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _titleField.bezeled = NO;
  _titleField.bordered = NO;
  _titleField.editable = NO;
  _titleField.drawsBackground = NO;
  _titleField.font = [NSFont systemFontOfSize:16.0 weight:NSFontWeightMedium];
  [self addSubview:_titleField];
  _titleField.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;

  _subtitleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _subtitleField.bezeled = NO;
  _subtitleField.bordered = NO;
  _subtitleField.editable = NO;
  _subtitleField.drawsBackground = NO;
  _subtitleField.font = [NSFont systemFontOfSize:12.0 weight:NSFontWeightMedium];
  [self addSubview:_subtitleField];
  _subtitleField.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;

  _imageView = [NSImageView new];
  [self _updateImageViewTintColor];
  [self addSubview:_imageView];

  [self _updateTextColor];

  return self;
}

- (void)setTitle:(NSAttributedString *)title
{
  _title = [title copy];
  _titleField.attributedStringValue = title;
}

- (void)setSubtitle:(NSString *)subtitle
{
  _subtitle = [subtitle copy];
  _subtitleField.stringValue = subtitle;
}

- (void)setActivated:(BOOL)activated
{
  DSetterReturnIfSameValue(_activated, activated);
  _activated = activated;
  [self _updateTextColor];
  [self _updateHighlightBackground];
}

- (void)setImage:(NSImage *)image
{
  DSetterReturnIfEqualObjects(_imageView.image, image);
  _imageView.image = image;
  [self setNeedsLayout];
  [self _updateImageViewTintColor];
}

- (NSImage *)image
{
  return _imageView.image;
}

- (void)_updateTextColor
{
  if (_activated) {
    // Show white text on the blue background
    _titleField.textColor = [NSColor whiteColor];
    _subtitleField.textColor = [NSColor whiteColor];
  } else {
    _titleField.textColor = palette::text();
    _subtitleField.textColor = palette::lightText();
  }
}

- (void)setHovered:(BOOL)hovered
{
  DSetterReturnIfSameValue(_hovered, hovered);
  _hovered = hovered;
  [self _updateHighlightBackground];
}

- (void)setPressed:(BOOL)pressed
{
  DSetterReturnIfSameValue(_pressed, pressed);
  _pressed = pressed;
  [self _updateHighlightBackground];
}

- (void)_updateHighlightBackground
{
  if (_hovered || _pressed || _activated) {
    NSColor *backgroundColor = palette::tableStyleMenuBackground(_hovered, _pressed, _activated);
    _highlightBackground.backgroundColor = backgroundColor.CGColor;
    _highlightBackground.hidden = NO;
  } else {
    _highlightBackground.hidden = YES;
  }
  [self _updateImageViewTintColor];
}

- (void)_updateImageViewTintColor
{
  _imageView.contentTintColor = palette::tableStyleMenuTextForeground(_hovered, _pressed, _activated);
}

- (void)layout
{
  [super layout];
  [self layoutAndReturnPreferredHeightForWidth:self.bounds.size.width];
}

/*
 Layout and sizing are just about the same math so here we take a shortcut and do both.
 */
- (CGFloat)layoutAndReturnPreferredHeightForWidth:(CGFloat)width
{
  NSRect bounds = self.bounds;
  if (bounds.size.width != width) {
    bounds.size.width = width;
    self.bounds = bounds;
  }

  [_titleField sizeToFit];
  [_subtitleField sizeToFit];

  const auto hasImage = (self.image != nil);

  CGRect titleFrame = _titleField.frame;
  CGRect subtitleFrame = _subtitleField.frame;
  CGRect imageFrame = hasImage ? _imageView.frame : CGRectZero;

  CGFloat contentWidth = self.bounds.size.width - SPACING * 2;
  CGFloat lablesOffsetX = DETableStylePickerStandardPadding;

  if (hasImage) {
    imageFrame.origin.x = DETableStylePickerStandardPadding;
    imageFrame.origin.y = DETableStylePickerStandardPadding / 2;
    imageFrame.size.width = imageFrame.size.height = CGRectGetHeight(bounds) - DETableStylePickerStandardPadding;
    _imageView.frame = imageFrame;

    contentWidth -= CGRectGetWidth(imageFrame) - DETableStylePickerStandardPadding;
    lablesOffsetX += CGRectGetWidth(imageFrame) + DETableStylePickerStandardPadding / 2;
    _imageView.hidden = NO;
  } else {
    _imageView.hidden = YES;
  }

  titleFrame.origin.x = lablesOffsetX;
  titleFrame.origin.y = DETableStylePickerStandardPadding / 2;
  titleFrame.size.width = contentWidth;

  subtitleFrame.origin.x = lablesOffsetX;
  subtitleFrame.origin.y = CGRectGetMaxY(titleFrame) + SPACING;
  subtitleFrame.size.width = contentWidth;

  // Note that these views will resize with their autoresizingMask to keep
  // the same margins when the cell is resized to be full-width later
  _titleField.frame = titleFrame;
  _subtitleField.frame = subtitleFrame;
  _highlightBackground.frame =
    CGRectInset(self.bounds, DETableStylePickerStandardPadding / 2, DETableStylePickerStandardPadding / 4);

  return CGRectGetMaxY(subtitleFrame) + DETableStylePickerStandardPadding / 2;
}

@end

@implementation DETableStylePickerTitleSubtitleRowItem {
  DETableStylePickerTitleSubtitleRowView *_view;
}

- (instancetype)init
{
  return [super initWithNibName:nil bundle:nil];
}

- (void)loadView
{
  _view = [[DETableStylePickerTitleSubtitleRowView alloc] initWithFrame:CGRectZero];
  self.view = _view;
  self.view.wantsLayer = YES;
}

- (void)setAttributedTitle:(NSAttributedString *)attributedTitle
{
  [(DETableStylePickerTitleSubtitleRowView *)self.view setTitle:attributedTitle];
}

- (NSAttributedString *)attributedTitle
{
  return _view.title;
}

- (void)setSubtitle:(NSString *)subtitle
{
  [(DETableStylePickerTitleSubtitleRowView *)self.view setSubtitle:subtitle];
}

- (NSString *)subtitle
{
  return _view.subtitle;
}

- (void)setImage:(NSImage *)image
{
  [image setTemplate:YES];
  _view.image = image;
}

- (NSImage *)image
{
  return _view.image;
}

- (void)prepareForReuse
{
  [super prepareForReuse];
  _view.hovered = NO;
  _view.activated = NO;
  _view.pressed = NO;
}

- (CGFloat)layoutAndReturnPreferredHeightForWidth:(CGFloat)width
{
  return [(DETableStylePickerTitleSubtitleRowView *)self.view layoutAndReturnPreferredHeightForWidth:width];
}

#pragma mark - Selection

- (void)setSelected:(BOOL)selected
{
  [super setSelected:selected];
  _view.activated = selected;
}

- (void)setHovered:(BOOL)hovered
{
  _view.hovered = hovered;
}

- (BOOL)hovered
{
  return _view.hovered;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  _view.pressed = YES;
}

- (void)mouseUp:(NSEvent *)event
{
  [super mouseUp:event];
  _view.pressed = NO;
}

@end
