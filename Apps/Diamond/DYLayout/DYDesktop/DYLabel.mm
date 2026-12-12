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

#import "DYLabel.h"

#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSURL+DEString.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DYLabel {
  NSTextField *_textField;
  NSAttributedString *_attributedString;
  BOOL _wantsUserInteractionEnabled;
  BOOL _hasLinkAttribute;

  NSTextStorage *_textStorage;
  NSTextContainer *_textContainer;
  NSLayoutManager *_layoutManager;
}

- (instancetype)initWithAttributedString:(NSAttributedString *)str
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  _attributedString = [str copy];
  _textField = [NSTextField labelWithAttributedString:str];

  // Default to not interactive.
  self.userInteractionEnabled = NO;

  // By default enable the ellipsis truncation at the end.
  _textField.cell.truncatesLastVisibleLine = YES;
  _enableTruncation = YES;

  [self addSubview:_textField];

  _textContainer = [NSTextContainer new];
  _layoutManager = [NSLayoutManager new];
  _textStorage = [NSTextStorage new];

  [_layoutManager addTextContainer:_textContainer];
  [_textStorage addLayoutManager:_layoutManager];

  // ::shrug:: seems like these values are just dark magic:
  // https://stackoverflow.com/questions/34647916/find-rect-position-of-words-in-nstextfield
  _textContainer.lineFragmentPadding = 2;
  _layoutManager.typesetterBehavior = NSTypesetterLatestBehavior;

  [self setAttributedString:str];

  return self;
}

- (void)setMaxNumberOfLines:(NSUInteger)maxNumberOfLines
{
  _textField.maximumNumberOfLines = maxNumberOfLines;
}

- (NSUInteger)maxNumberOfLines
{
  return _textField.maximumNumberOfLines;
}

- (void)setUserInteractionEnabled:(BOOL)userInteractionEnabled
{
  // Record specified user interaction enabled and update derived.
  _wantsUserInteractionEnabled = userInteractionEnabled;
  [self _updateUserInteractionEnabled];
}

- (void)_updateUserInteractionEnabled
{
  // Call on super with derived value for whether we want user interaction enabled.
  [super setUserInteractionEnabled:_wantsUserInteractionEnabled || _hasLinkAttribute];
}

- (void)setAttributedString:(NSAttributedString *)str
{
  _attributedString = [str copy];
  _textField.attributedStringValue = str;
  _textStorage.attributedString = str;

  _hasLinkAttribute = hasLinkAttribute(str);

  self.wantsMouseMovedEvents = _hasLinkAttribute;
  // Whether we have a link attribute can affect whether we want user interaction, so update.
  [self _updateUserInteractionEnabled];
}

- (void)resetCursorRects
{
  [super resetCursorRects];
  [self _computeCursorRects];
}

- (void)setEnableSelection:(BOOL)enableSelection
{
  DSetterReturnIfSameValue(_enableSelection, enableSelection);
  _enableSelection = enableSelection;
  if (_enableSelection) {
    self.userInteractionEnabled = YES;
    _textField.selectable = YES;
    _textField.editable = NO;
    _textField.allowsEditingTextAttributes = YES;
  } else {
    _textField.selectable = NO;
  }
}

static BOOL hasLinkAttribute(NSAttributedString *str)
{
  BOOL __block hasLinks = NO;
  [str enumerateAttribute:NSLinkAttributeName
                  inRange:NSMakeRange(0, str.length)
                  options:NSAttributedStringEnumerationOptions(0)
               usingBlock:^(id _Nullable value, NSRange range, BOOL *_Nonnull stop) {
                 if (value) {
                   hasLinks = YES;
                   *stop = YES;
                 }
               }];

  return hasLinks;
}

- (void)_computeCursorRects
{
  [_attributedString enumerateAttribute:NSLinkAttributeName
                                inRange:NSMakeRange(0, _attributedString.length)
                                options:NSAttributedStringEnumerationOptions(0)
                             usingBlock:^(id _Nullable value, NSRange range, BOOL *_Nonnull stop) {
                               if (value == nil) {
                                 return;
                               }

                               const auto rect = [_layoutManager boundingRectForGlyphRange:range
                                                                           inTextContainer:_textContainer];
                               [self addCursorRect:rect cursor:[NSCursor pointingHandCursor]];
                             }];
}

- (CGSize)sizeThatFits:(CGSize)size
{
  return [_textField sizeThatFits:size];
}

- (void)_updateSize:(const NSSize)size
{
  if (CGSizeEqualToSize(_textField.frame.size, size)) {
    return;
  }

  [_textField setFrameSize:size];

  // If we have links, then make sure the text storage size is in sync.
  if (_hasLinkAttribute) {
    const NSRect textBounds = [_textField.cell titleRectForBounds:_textField.bounds];
    _textContainer.containerSize = textBounds.size;
    [self _computeCursorRects];
  }
}

- (void)layout
{
  [self _updateSize:self.bounds.size];
  [super layout];
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  [self _updateSize:frame.size];
}

- (void)_openLink:(NSEvent *)event
{
  const CGPoint point = [self convertPoint:event.locationInWindow fromView:nil];

  CGFloat dist = 0;
  const NSUInteger charIndex = [_layoutManager characterIndexForPoint:point
                                                      inTextContainer:_textContainer
                             fractionOfDistanceBetweenInsertionPoints:&dist];

  if (charIndex >= _attributedString.length) {
    return;
  }

  auto attributes = [_attributedString attributesAtIndex:charIndex effectiveRange:nil];
  NSString *link = DESafeString(attributes[NSLinkAttributeName]);
  if (!link) {
    return;
  }

  NSURL *url = DEURLFromStringEncodingInvalidCharacters(link);
  if (!url) {
    return;
  }

  [[NSWorkspace sharedWorkspace] openURL:url];
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];
  if (_hasLinkAttribute) {
    [self _openLink:event];
  }
}

- (void)setEnableTruncation:(BOOL)enableTruncation
{
  _enableTruncation = enableTruncation;
  _textField.cell.truncatesLastVisibleLine = NO;
}

- (void)setUseSingleLineMode:(BOOL)useSingleLineMode
{
  _textField.cell.usesSingleLineMode = NO;
}

- (void)setLineBreakMode:(NSLineBreakMode)lineBreakMode
{
  _textField.cell.lineBreakMode = lineBreakMode;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  const CGSize result = [_textField sizeThatFits:availableSize];
  return CGSizeMake(ceil(result.width), ceil(result.height));
}

- (BOOL)hasFixedSize
{
  return NO;
}

+ (NSParagraphStyle *)centeredParagraph
{
  static NSParagraphStyle *centeredParagraph;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.alignment = NSTextAlignmentCenter;
    centeredParagraph = [paragraphStyle copy];
  });
  return centeredParagraph;
}

@end

NS_ASSUME_NONNULL_END
