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

#import "DYFormTextView.h"

#import <algorithm>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>
#import <diamond/utils/math.h>

static const CGFloat kDETextViewPaddingX = 6.f;
static const CGFloat kDETextViewPaddingY = 2.f;

@interface DYFormTextView () <NSTextViewDelegate>
@end

@implementation DYFormTextView {
  CGVector _textViewPadding;
  NSString *_placeholderText;
  void (^_onDidEndEditingHandler)(NSString *);
  void (^_onTextDidChangeHandler)(NSString *);
}

- (instancetype)initWithText:(nullable NSString *)text
                 placeholder:(nullable NSString *)placeholder
             onTextDidChange:(nullable void (^)(NSString *))onTextDidChangeHandler
             onDidEndEditing:(nullable void (^)(NSString *))onDidEndEditingHandler
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _textViewPadding = CGVectorMake(kDETextViewPaddingX, kDETextViewPaddingY);
  self.richText = NO;
  self.textContainer.lineFragmentPadding = 0.f;
  self.textContainerInset = CGSizeMake(_textViewPadding.dx, _textViewPadding.dy * 2);
  self.textContainer.lineBreakMode = NSLineBreakByWordWrapping;
  self.wantsLayer = YES;
  self.layer.cornerRadius = 4.;
  self.layer.borderColor = [[NSColor clearColor] CGColor];
  self.layer.borderWidth = 1.;
  self.backgroundColor = [NSColor deFormViewBackground];
  self.focusRingType = NSFocusRingTypeDefault;
  self.string = text ?: @"";
  _placeholderText = placeholder;
  _onTextDidChangeHandler = [onTextDidChangeHandler copy];
  _onDidEndEditingHandler = [onDidEndEditingHandler copy];
  self.delegate = self;

  return self;
}

- (void)setTextViewPadding:(CGVector)padding
{
  _textViewPadding = padding;
  self.textContainerInset = CGSizeMake(_textViewPadding.dx, _textViewPadding.dy * 2);
}

- (void)setString:(NSString *)string
{
  [super setString:string];
  [super didChangeText];
}

- (void)didChangeText
{
  [super didChangeText];
}

- (NSDictionary<NSAttributedStringKey, id> *)_placeholderAttributes
{
  return @{NSFontAttributeName : self.font, NSForegroundColorAttributeName : [NSColor placeholderTextColor]};
}

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  if (self.string.length == 0) {
    CGRect frame = self.bounds;
    frame.origin.x = _textViewPadding.dx;
    frame.origin.y = _textViewPadding.dy;
    [_placeholderText drawInRect:frame withAttributes:[self _placeholderAttributes]];
  }
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:4 yRadius:4] fill];
}

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

#pragma mark - NSControlTextEditingDelegate / NSTextViewDelegate

- (void)textDidChange:(NSNotification *)notification
{
  DESafeCallBlock(_onTextDidChangeHandler, self.string);
}

- (void)textDidEndEditing:(NSNotification *)notification
{
  DESafeCallBlock(_onDidEndEditingHandler, self.string);
}

- (NSMenu *)textView:(NSTextView *)view menu:(NSMenu *)menu forEvent:(NSEvent *)event atIndex:(NSUInteger)charIndex
{
  return [_formTextViewDelegate formTextView:self menu:menu forEvent:event atIndex:charIndex];
}

- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertTab:)) {
    return [_formTextViewDelegate formTextViewPerformActionForTab:self];
  }
  if (commandSelector == @selector(insertBacktab:)) {
    return [_formTextViewDelegate formTextViewPerformActionForBackTab:self];
  }

  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return {
    .width = availableSize.width,
    .height = [super autoSize:availableSize].height,
  };
}

@end
