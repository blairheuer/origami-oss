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

#import "DEJavascriptExpressionEditorView.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/jscore/math_expression_parser.h>

@interface DEJavascriptExpressionEditorView () <NSTextViewDelegate>

@end

@implementation DEJavascriptExpressionEditorView {
  NSTextView *_textView;
  NSTextView *_placeholderText;
  NSScrollView *_textScrollView;
  NSString *_expression;
  NSString *_code;
  BOOL _edited;
}

NS_INLINE NSString *placeholderString()
{
  return NSLocalizedString(@"ex. a + b", @"Placeholder for the JS expression editor");
}

NS_INLINE CGSize containerPadding()
{
  return CGSizeMake(8, 8);
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _placeholderText = [[NSTextView alloc] initWithFrame:NSZeroRect];
  _placeholderText.textContainerInset = containerPadding();
  _placeholderText.textContainer.lineFragmentPadding = 0;
  _placeholderText.textContainer.maximumNumberOfLines = 1;
  _placeholderText.richText = NO;
  _placeholderText.editable = NO;
  _placeholderText.selectable = NO;
  _placeholderText.textStorage.attributedString =
    [[NSAttributedString alloc] initWithString:placeholderString()
                                    attributes:@{
                                      NSFontAttributeName : [NSFont systemFontOfSize:12],
                                      NSForegroundColorAttributeName : [NSColor grayColor]
                                    }];
  _textView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self addSubview:_placeholderText];

  _textScrollView = [[NSScrollView alloc] initWithFrame:NSZeroRect];
  _textScrollView.backgroundColor = [NSColor clearColor];
  _textScrollView.drawsBackground = NO;
  [self addSubview:_textScrollView];
  _textView = [[NSTextView alloc] initWithFrame:NSZeroRect];
  _textView.textContainerInset = containerPadding();
  _textView.textContainer.lineFragmentPadding = 0;
  _textView.textContainer.maximumNumberOfLines = 0;
  _textView.richText = NO;
  _textView.delegate = self;
  _textView.backgroundColor = [NSColor clearColor];
  _textView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _textScrollView.documentView = _textView;

  return self;
}

- (void)layout
{
  [super layout];
  _textScrollView.frame = self.bounds;
  _placeholderText.frame = self.bounds;
}

- (void)setExpression:(NSString *)expression
{
  _expression = expression;
  _placeholderText.hidden = expression.length > 0;
  _textView.textStorage.attributedString = [[NSAttributedString alloc]
    initWithString:expression
        attributes:@{NSFontAttributeName : [NSFont systemFontOfSize:[NSFont systemFontSize]]}];
}

static NSString *parseMathExpression(NSString *expression)
{
  diamond::js::MathExpressionParser parser(diamond::fromNSString(expression));
  if (parser.isValid()) {
    return diamond::toNSString(parser.script());
  }

  return @"";
}

- (BOOL)textView:(NSTextView *)textView
  shouldChangeTextInRange:(NSRange)affectedCharRange
        replacementString:(NSString *)replacementString
{
  replacementString = [[replacementString componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]
    componentsJoinedByString:@""];
  NSMutableAttributedString *newString = [textView.attributedString mutableCopy];
  [newString replaceCharactersInRange:affectedCharRange withString:replacementString];
  [newString removeAttribute:NSBackgroundColorAttributeName range:NSMakeRange(0, newString.length)];
  [newString removeAttribute:NSForegroundColorAttributeName range:NSMakeRange(0, newString.length)];
  textView.textStorage.attributedString = newString;
  textView.selectedRange = NSMakeRange(affectedCharRange.location + replacementString.length, 0);
  _edited = YES;
  NSString *result = parseMathExpression(newString.string);
  _code = result;
  _expression = (result == nil) ? nil : newString.string;
  _placeholderText.hidden = newString.length > 0;
  return NO;
}

- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(nonnull SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:)) {
    if (!_edited || [_code dataUsingEncoding:NSASCIIStringEncoding]) {
      if ([self.delegate respondsToSelector:@selector(endEditingJavascriptExpression:withResult:)]) {
        [self.delegate endEditingJavascriptExpression:_expression withResult:_code];
      }
    } else {
      NSMutableAttributedString *string = [_textView.attributedString mutableCopy];
      [string addAttribute:NSBackgroundColorAttributeName value:NSColor.redColor range:NSMakeRange(0, string.length)];
      [string addAttribute:NSForegroundColorAttributeName value:NSColor.whiteColor range:NSMakeRange(0, string.length)];
      _textView.textStorage.attributedString = string;
    }
    return YES;
  } else if (commandSelector == @selector(cancelOperation:)) {
    if ([self.delegate respondsToSelector:@selector(endEditingJavascriptExpression:withResult:)]) {
      [self.delegate endEditingJavascriptExpression:_expression withResult:nil];
    }
    return YES;
  }
  return NO;
}

@end
