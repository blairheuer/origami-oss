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

#import "DEDebugConsoleOutputController.h"

#import "NSColor+DebugConsole.h"

static NSString *const kCommandPromptCursor = @"-> ";

@implementation DDebugConsoleOutputController {
  __weak NSTextView *_textView;
  NSMutableAttributedString *_mutableString;
  NSParagraphStyle *_paragraphStyle;
  NSUInteger _indent;
}

- (instancetype)initWithOutputTextView:(NSTextView *)textView
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _textView = textView;
  _mutableString = [NSMutableAttributedString new];
  _paragraphStyle = textView.defaultParagraphStyle ?: [NSParagraphStyle new];
  _indent = 0;

  return self;
}

#pragma mark - DDebugConsoleOutput

- (void)clearScreen
{
  _mutableString = [NSMutableAttributedString new];
  [self _output:@"" color:[NSColor whiteColor] newLine:NO];
}

- (void)setFont:(NSFont *)font
{
  const NSRange totalRange = NSMakeRange(0, _mutableString.length);
  auto __weak weakSelf = self;
  [_mutableString
    enumerateAttributesInRange:totalRange
                       options:0
                    usingBlock:^(NSDictionary<NSAttributedStringKey, id> *attrs, NSRange range, BOOL *stop) {
                      if (const auto strongSelf = weakSelf) {
                        [strongSelf->_mutableString addAttribute:NSFontAttributeName value:font range:range];
                      }
                    }];
}

- (void)setParagraphStyle:(NSParagraphStyle *)style
{
  // Because we set the mutable string directly it isn't enough to have a default paragraph style, we
  // must also set it explicitly in the mutable string. For that reason we keep a copy of it too
  _textView.defaultParagraphStyle = style;
  _paragraphStyle = [style copy];
}

- (NSParagraphStyle *)paragraphStyle
{
  return _paragraphStyle;
}

- (void)_output:(NSString *)string color:(NSColor *)color newLine:(BOOL)newLine
{
  if (newLine) {
    string = [string stringByAppendingString:@"\n"];
    if (_indent > 0) {
      // Add two spaces for each indent.
      string = [[@"" stringByPaddingToLength:(_indent * 2) withString:@" "
                             startingAtIndex:0] stringByAppendingString:string];
    }
  }
  const auto &attributes = @{
    NSForegroundColorAttributeName : color,
    NSFontAttributeName : _textView.font,
    NSParagraphStyleAttributeName : _paragraphStyle
  };
  NSAttributedString *newString = [[NSAttributedString alloc] initWithString:string attributes:attributes];
  [_mutableString appendAttributedString:newString];

  [_textView.textStorage setAttributedString:_mutableString];

  // Scroll to bottom
  [_textView scrollRangeToVisible:NSMakeRange(_mutableString.length, 0)];
}

- (void)write:(NSString *)string
{
  [self _output:string color:NSColor.debugTextColor newLine:NO];
}

- (void)write:(NSString *)string withColor:(NSColor *)color
{
  [self _output:string color:color newLine:NO];
}

- (void)writeLine:(NSString *)string
{
  [self _output:string color:NSColor.debugTextColor newLine:YES];
}

- (void)writeLine:(NSString *)string withColor:(NSColor *)color
{
  [self _output:string color:color newLine:YES];
}

- (void)writeNewLine
{
  [self _output:@"" color:NSColor.debugTextColor newLine:YES];
}

- (void)writeWarning:(NSString *)format, ...
{
  va_list args;
  va_start(args, format);
  NSString *string = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  [self _output:string color:NSColor.warningTextColor newLine:YES];
}

- (void)writeError:(NSString *)format, ...
{
  va_list args;
  va_start(args, format);
  NSString *string = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  [self _output:string color:NSColor.errorTextColor newLine:YES];
}

- (void)writeInfoSameLine:(NSString *)format, ...
{
  va_list args;
  va_start(args, format);
  NSString *string = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  [self _output:string color:NSColor.infoTextColor newLine:NO];
}

- (void)writeInfo:(NSString *)format, ...
{
  va_list args;
  va_start(args, format);
  NSString *string = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  [self _output:string color:NSColor.infoTextColor newLine:YES];
}

- (void)writeSuccess:(NSString *)format, ... NS_FORMAT_FUNCTION(1, 2)
{
  va_list args;
  va_start(args, format);
  NSString *string = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  [self _output:string color:NSColor.successTextColor newLine:YES];
}

- (void)writeCommand:(NSString *)format, ...
{
  va_list args;
  va_start(args, format);
  NSString *string = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  [self _output:string color:NSColor.commandTextColor newLine:YES];
}

- (void)readyForInput
{
  [_textView.window makeFirstResponder:_textView];
  [self writeNewLine];
  [self write:kCommandPromptCursor withColor:NSColor.textColor];
  [_textView moveToEndOfLine:nil];
}

- (nullable NSString *)currentInputBuffer
{
  NSArray<NSString *> *const lines =
    [_textView.textStorage.string componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
  NSString *lastLine = lines.lastObject;
  if (lastLine.length == 0) {
    return nil;
  }
  if ([lastLine hasPrefix:kCommandPromptCursor]) {
    return [lastLine substringFromIndex:kCommandPromptCursor.length];
  }
  return nil;
}

- (void)resetIndent
{
  _indent = 0;
}

- (void)increaseIndent
{
  _indent++;
}

- (void)decreaseIndent
{
  _indent--;
}

@end
