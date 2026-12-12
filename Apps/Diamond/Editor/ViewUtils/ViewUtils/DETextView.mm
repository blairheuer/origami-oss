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

#import "DETextView.h"

#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

@interface DETextView ()
@end

@implementation DETextView

- (void)setDe_placeholderString:(NSAttributedString *)de_placeholderString
{
  DSetterReturnIfEqualObjects(_de_placeholderString, de_placeholderString);
  _de_placeholderString = de_placeholderString;
  [self setNeedsDisplay:YES];
}

- (BOOL)becomeFirstResponder
{
  BOOL ok = [super becomeFirstResponder];
  if (!ok) {
    return NO;
  }
  DESafeCallBlock(_onEditingChanged, self, YES);
  [self setNeedsDisplay:YES];
  return YES;
}

- (BOOL)resignFirstResponder
{
  BOOL ok = [super resignFirstResponder];
  if (!ok) {
    return NO;
  }
  DESafeCallBlock(_onEditingChanged, self, NO);
  return YES;
}

- (NSRect)cursorRectRange
{
  NSTextContainer *const textContainer = self.textContainer;
  if (!textContainer) {
    return CGRectZero;
  }
  NSLayoutManager *l = self.layoutManager;
  NSRange range = [l glyphRangeForCharacterRange:self.selectedRange actualCharacterRange:nil];
  NSRect rect = [l boundingRectForGlyphRange:range inTextContainer:textContainer];
  rect = NSOffsetRect(rect, self.textContainerOrigin.x, self.textContainerOrigin.y);
  return rect;
}

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];
  if (self.string.length > 0) {
    return;
  }
  CGRect bounds = [self cursorRectRange];
  bounds.size.width = self.bounds.size.width - (bounds.origin.x * 2);
  // It's ok if our placeholder renders lines outside and we'd rather it didn't clip
  // so we give this the full height
  bounds.size.height = self.bounds.size.height;
  [_de_placeholderString drawInRect:bounds];
}

- (NSPoint)textContainerOrigin
{
  CGPoint origin = [super textContainerOrigin];
  return {origin.x + _originOffset.x, origin.y + _originOffset.y};
}

@end
