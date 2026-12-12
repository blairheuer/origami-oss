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

#import "DECodeEditorLineNumberRuler.h"

#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DECodeEditorTheme.h>
#import <ViewUtils/DECodeEditorView.h>

static const CGFloat kDECodeEditorLineNumberGutterWidth = 50.f;
static const CGFloat kDECodeEditorLineNumberGutterRightMargin = 8.f;

// The ruler setup and the line-number drawing below are derived from
// NSTextView-LineNumberView (https://github.com/yichizhang/NSTextView-LineNumberView),
// which is distributed under the following license:
//
// Copyright (c) 2015 Yichi Zhang
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

@implementation DECodeEditorLineNumberRuler {
  id<DECodeEditorTheme> _theme;
  NSMutableSet<id<NSObject>> *_notificationObservers;
}

- (void)setVerticallyCenterLineNumbersByLineHeight:(BOOL)verticallyCenterLineNumbersByLineHeight
{
  DSetterReturnIfSameValue(_verticallyCenterLineNumbersByLineHeight, verticallyCenterLineNumbersByLineHeight);
  _verticallyCenterLineNumbersByLineHeight = verticallyCenterLineNumbersByLineHeight;
  [self setNeedsDisplay:YES];
}

- (instancetype)initWithCodeEditorView:(DECodeEditorView *)codeEditorView theme:(id<DECodeEditorTheme>)theme
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _theme = theme;
  self.clipsToBounds = YES;
  self.clientView = codeEditorView;
  self.ruleThickness = kDECodeEditorLineNumberGutterWidth;
  self.reservedThicknessForMarkers = 0;
  _notificationObservers = [NSMutableSet new];
  return self;
}

- (void)setupInScrollView:(NSScrollView *)scrollView
{
  // Ok, we need to know when we scroll and things like that to trigger a display
  // so set up some notifications here
  scrollView.verticalRulerView = self;
  scrollView.hasVerticalRuler = true;
  scrollView.rulersVisible = true;
  self.clientView.postsFrameChangedNotifications = YES;
  auto __weak weakSelf = self;
  [_notificationObservers
    addObject:[NSNotificationCenter.defaultCenter addObserverForName:NSViewFrameDidChangeNotification
                                                              object:self.clientView
                                                               queue:NSOperationQueue.mainQueue
                                                          usingBlock:^(NSNotification *_Nonnull notification) {
                                                            [weakSelf setNeedsDisplay:YES];
                                                          }]];
  [_notificationObservers
    addObject:[NSNotificationCenter.defaultCenter addObserverForName:NSTextDidChangeNotification
                                                              object:self.clientView
                                                               queue:NSOperationQueue.mainQueue
                                                          usingBlock:^(NSNotification *_Nonnull notification) {
                                                            [weakSelf setNeedsDisplay:YES];
                                                          }]];
}

- (void)dealloc
{
  for (id<NSObject> observerToken in _notificationObservers) {
    [NSNotificationCenter.defaultCenter removeObserver:observerToken];
  }
}

- (void)drawHashMarksAndLabelsInRect:(NSRect)rect
{
  // Prepare some information. Without this we should not proceed to drawing
  NSTextView *const textView = DESafeCastToClass(self.clientView, NSTextView);
  if (!textView) {
    return;
  }
  NSLayoutManager *const layoutManager = textView.layoutManager;
  if (!layoutManager) {
    return;
  }
  NSTextContainer *const textContainer = textView.textContainer;
  if (!textContainer) {
    return;
  }
  // First style the background from the theme
  CGContextRef context = NSGraphicsContext.currentContext.CGContext;
  CGContextSetFillColorWithColor(context, _theme.lineNumberBackgroundColor.CGColor);
  CGContextFillRect(context, rect);
  CGContextSetFillColorWithColor(context, NSColor.separatorColor.CGColor);
  CGContextFillRect(context, {{kDECodeEditorLineNumberGutterWidth - 1, 0}, {1, rect.size.height}});

  CGPoint relativePoint = [self convertPoint:NSZeroPoint fromView:textView];

  // Helper to apply attributes to the line number label
  const auto attributedNumber = [&self](NSString *number) -> NSAttributedString * {
    return [[NSAttributedString alloc] initWithString:number
                                           attributes:@{
                                             NSFontAttributeName : self->_theme.typingAttributes[NSFontAttributeName],
                                             NSForegroundColorAttributeName : self->_theme.lineNumberTextColor,
                                           }];
  };

  // Helper to draw line numbers
  const auto drawLineNumber = [&attributedNumber, &relativePoint](NSUInteger lineNumber, CGFloat yPosition) {
    NSAttributedString *const attributedLineNumber = attributedNumber(@(lineNumber).stringValue);
    const CGFloat xPosition =
      (kDECodeEditorLineNumberGutterWidth - kDECodeEditorLineNumberGutterRightMargin) - attributedLineNumber.size.width;
    [attributedLineNumber drawAtPoint:{xPosition, relativePoint.y + yPosition}];
  };

  // Keep track of the line height, we can use this to center line numbers on lines with larger heights
  const CGFloat fontHeightForNumbers = attributedNumber(@"123456789").size.height;

  // Helper to calculate the Y position of each line number
  const auto yPositionForLineRect = [&self, &fontHeightForNumbers](CGRect lineRect) -> CGFloat {
    if (self->_verticallyCenterLineNumbersByLineHeight) {
      return CGRectGetMidY(lineRect) - (fontHeightForNumbers / 2);
    }
    return CGRectGetMinY(lineRect);
  };

  // Basic algorithm is:
  // - Enumerate all our glyphs in the visible range
  // - For a given glyph we will find the line range and glyph range for that line
  // - This tells us if this line is multiple wrapped lines (which means we need to leave space)
  // - After drawing the line number, we then increment our glyphIndex by the whole line, so we don't
  // need to re-check glyphs in that same line
  NSRange glyphRange = [layoutManager glyphRangeForBoundingRect:textView.visibleRect inTextContainer:textContainer];
  NSUInteger glyphIndex = glyphRange.location;
  // Work out the current visible line at the glyph range start
  // TODO(robwood): This is going to be slow for larger documents. Need to find a better way to get this
  NSRegularExpression *const expression = [[NSRegularExpression alloc] initWithPattern:@"\n" options:0 error:nil];
  NSUInteger lineNumber =
    [expression numberOfMatchesInString:textView.string
                                options:0
                                  range:{0, [layoutManager characterIndexForGlyphAtIndex:glyphRange.location]}] +
    1;
  // Enumerate glyphs and line ranges
  while (glyphIndex < NSMaxRange(glyphRange)) {
    // Get the line range, and then the glyph range for that line
    NSRange lineRange =
      [textView.string lineRangeForRange:{[layoutManager characterIndexForGlyphAtIndex:glyphIndex], 0}];
    NSRange glyphRangeForLine = [layoutManager glyphRangeForCharacterRange:lineRange actualCharacterRange:nil];
    // Start traversing from our current index
    NSUInteger lineGlyphIndex = glyphIndex;
    // Keep track of how many lines we end up processing for this range
    BOOL drawnLineNumber = NO;
    // Enumerate the glyphs in this line and draw a line number as needed
    while (lineGlyphIndex < NSMaxRange(glyphRangeForLine)) {
      NSRange effectiveRange = NSMakeRange(0, 0);
      // Find out if this crosses multiple lines
      NSRect lineRect = [layoutManager lineFragmentRectForGlyphAtIndex:lineGlyphIndex
                                                        effectiveRange:&effectiveRange
                                               withoutAdditionalLayout:YES];
      // Draw our line number
      if (!drawnLineNumber) {
        drawLineNumber(lineNumber, yPositionForLineRect(lineRect));
      }
      drawnLineNumber = YES;
      // Move our glyph index and process the next either line of this glyph range or the next line
      lineGlyphIndex = NSMaxRange(effectiveRange);
    }
    glyphIndex = NSMaxRange(glyphRangeForLine);
    lineNumber++;
  }
  // Draw a line number for an empty line at the end of the text container
  // Otherwise, the number only shows up *after* typing a character
  if (layoutManager.extraLineFragmentTextContainer) {
    drawLineNumber(lineNumber, yPositionForLineRect(layoutManager.extraLineFragmentRect));
  }
}

@end
