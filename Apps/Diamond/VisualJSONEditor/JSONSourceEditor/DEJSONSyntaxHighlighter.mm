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

#import "DEJSONSyntaxHighlighter.h"

#import <cctype>
#import <stack>

typedef NS_ENUM(NSInteger, DEJSONParserToken) {
  kDEJSONParserTokenStart,
  kDEJSONParserTokenBrace,
  kDEJSONParserTokenBracket,
  kDEJSONParserTokenQuotationMark,
  kDEJSONParserTokenKeyword,
  kDEJSONParserTokenColon,
  kDEJSONParserTokenComma,
};

typedef NS_ENUM(NSInteger, DEJSONParserElement) {
  kDEJSONParserElementStart,
  kDEJSONParserElementValue,
  kDEJSONParserElementKey,
  kDEJSONParserElementNumber,
  kDEJSONParserElementString,
  kDEJSONParserElementArray,
  kDEJSONParserElementObject,
  kDEJSONParserElementCommaNeeded,
};

static BOOL isNumericStart(unichar c)
{
  return (std::isdigit(c) || '-' == c);
}

static BOOL isNumericContinuation(unichar c)
{
  return (std::isdigit(c) || '-' == c || '+' == c || 'E' == c || 'e' == c || '.' == c);
}

static NSUInteger skipWhiteSpaces(unichar *buffer, NSUInteger location, NSUInteger length)
{
  NSUInteger delta = location;
  while (delta < length && std::isspace(buffer[delta])) {
    delta++;
  }
  return delta;
}

static NSUInteger completeAWord(unichar *buffer, NSUInteger location, NSUInteger length, NSUInteger &newLength)
{
  while (location < length &&
         (!(std::isspace(buffer[location]) || buffer[location] == '}' || buffer[location] == ',' ||
            buffer[location] == ']' || buffer[location] == '\"'))) {
    location++;
    newLength++;
  }
  return location;
}

static NSUInteger getNumberContinuationLength(
  unichar *buffer, NSUInteger location, NSUInteger length, NSUInteger &numberLength, BOOL &error)
{
  // Validates the number is in the proper format accepted by JSON
  BOOL decimal = NO;
  BOOL exp = NO;
  unichar prev = 0;
  while (isNumericContinuation(buffer[location]) && location < length) {
    if ('.' == buffer[location] && !decimal && prev != 'e' && prev != 'E') {
      decimal = YES;
    } else if ('.' == buffer[location]) {
      error = YES;
    }

    if (('e' == buffer[location] || 'E' == buffer[location]) && !exp) {
      exp = YES;
    } else if (('e' == buffer[location] || 'E' == buffer[location])) {
      error = YES;
    }

    if (('-' == buffer[location] || '+' == buffer[location]) && !exp) {
      error = YES;
    }
    location++;
    numberLength++;
    if (location < length) {
      prev = buffer[location];
    }
  }
  return location;
}

static BOOL shouldCursorBeRestored(std::stack<DEJSONParserElement> elementStack, unichar c)
{
  return !(']' == c && elementStack.top() == kDEJSONParserElementArray);
}

static std::stack<DEJSONParserElement> restoreValueStack(
  std::stack<DEJSONParserElement> elementStack, unichar c, NSUInteger location, NSUInteger length, BOOL &error)
{
  // When we find a value we need to restore the stack from the corresponding Key element in case it corresponds.
  // That's why If that is the case we need to do a double pop
  switch (c) {
    case ',':
      if (elementStack.top() == kDEJSONParserElementKey) { // If we come from a key, this value should pop it
        elementStack.pop();
      } else if (elementStack.top() != kDEJSONParserElementArray) {
        error = YES;
      }
      break;
    case '}':
      if (elementStack.top() == kDEJSONParserElementKey) {
        elementStack.pop();
        if (elementStack.top() == kDEJSONParserElementKey) {
          elementStack.pop();
        }
      } else {
        error = YES;
      }
      break;
    case ']':
      if (elementStack.top() == kDEJSONParserElementArray) {
        elementStack.pop();
        // If we're completing a value from a previous key, we should pop that too
        if (elementStack.top() == kDEJSONParserElementKey) {
          elementStack.pop();
        }
      }
      break;
    default:
      break;
  }

  if (!(',' == c || ']' == c || '}' == c || location == length)) {
    error = YES;
  }
  return elementStack;
}

@implementation DEJSONHighlightComponent

- (instancetype)initWithAttribute:(NSDictionary *)attribute andRange:(NSRange)range
{
  if (self = [super init]) {
    _attribute = [attribute copy];
    _range = range;
  }
  return self;
}

+ (DEJSONHighlightComponent *)componentWithAttribute:(NSDictionary *)attribute andRange:(NSRange)range
{
  return [[DEJSONHighlightComponent alloc] initWithAttribute:attribute andRange:range];
}

- (void)desaturate
{
  NSMutableDictionary *mutAttribute = [_attribute mutableCopy];
  NSColor *foregroundColor = [mutAttribute objectForKey:NSForegroundColorAttributeName];
  if (foregroundColor) {
    [mutAttribute setObject:[self _desaturateColor:foregroundColor maintainBrightness:NO]
                     forKey:NSForegroundColorAttributeName];
  }
  NSColor *backgroundColor = [mutAttribute objectForKey:NSBackgroundColorAttributeName];
  if (backgroundColor) {
    [mutAttribute setObject:[self _desaturateColor:backgroundColor maintainBrightness:YES]
                     forKey:NSBackgroundColorAttributeName];
  }
  _attribute = [mutAttribute copy];
}

- (NSColor *)_desaturateColor:(NSColor *)color maintainBrightness:(BOOL)maintainBrightness
{
  color = [color colorUsingColorSpace:[NSColorSpace deviceRGBColorSpace]];
  CGFloat brightness = color.brightnessComponent;
  if (!maintainBrightness) {
    brightness += (1. - brightness) / 2.;
  }
  color = [NSColor colorWithHue:color.hueComponent saturation:0. brightness:brightness alpha:color.alphaComponent];
  return color;
}

@end

@implementation DEJSONSyntaxHighlighter

- (instancetype)init
{
  if (self = [super init]) {
    _keyAttributes =
      @{NSForegroundColorAttributeName : [NSColor grayColor], NSFontAttributeName : [NSFont systemFontOfSize:12]};

    _valueAttributes =
      @{NSForegroundColorAttributeName : [NSColor blueColor], NSFontAttributeName : [NSFont systemFontOfSize:12]};

    _numberAttributes =
      @{NSForegroundColorAttributeName : [NSColor greenColor], NSFontAttributeName : [NSFont systemFontOfSize:12]};

    _errorAttributes = @{
      NSForegroundColorAttributeName : [NSColor whiteColor],
      NSBackgroundColorAttributeName : [NSColor redColor],
      NSFontAttributeName : [NSFont systemFontOfSize:12]
    };

    _regularAttributes = @{
      NSForegroundColorAttributeName : [NSColor textColor],
      NSBackgroundColorAttributeName : [NSColor clearColor],
      NSFontAttributeName : [NSFont systemFontOfSize:12]
    };
  }
  return self;
}

+ (DEJSONSyntaxHighlighter *)syntaxHighlighter
{
  return [DEJSONSyntaxHighlighter new];
}

- (NSArray<DEJSONHighlightComponent *> *)highlightComponentsFromString:(NSString *)text
{
  NSRange range = NSMakeRange(0, [text length]);
  NSUInteger savedLocation = 0;
  NSUInteger savedLength = 0;
  NSMutableArray *highlights = [NSMutableArray new];

  std::stack<DEJSONParserToken> tokenStack;
  std::stack<DEJSONParserElement> elementStack;

  tokenStack.push(kDEJSONParserTokenStart);
  elementStack.push(kDEJSONParserElementStart);

  unichar *buffer = (unichar *)malloc(text.length * sizeof(unichar));
  if (buffer == NULL) {
    return nil;
  }
  [text getCharacters:buffer range:range];

  unichar prev = 0;
  NSUInteger cursor = 0;
  while (cursor < range.length) {
    if ('{' == buffer[cursor]) {
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        tokenStack.push(kDEJSONParserTokenBrace);
        elementStack.push(kDEJSONParserElementObject);
      }
    } else if ('[' == buffer[cursor]) {
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        if (elementStack.top() != kDEJSONParserElementObject) {
          elementStack.push(kDEJSONParserElementArray);
          tokenStack.push(kDEJSONParserTokenBracket);
        } else {
          // An array cannot be a key for an object
          [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                        andRange:NSMakeRange(cursor, 1)]];
        }
      }
    } else if ('\"' == buffer[cursor]) { // This could be a push or pop
      if ('\\' != prev) {
        if (tokenStack.top() == kDEJSONParserTokenQuotationMark) {
          // This is a pop
          cursor++;
          cursor = skipWhiteSpaces(buffer, cursor, range.length);
          if (cursor >= range.length) {
            [highlights
              addObject:[DEJSONHighlightComponent componentWithAttribute:_valueAttributes
                                                                andRange:NSMakeRange(savedLocation, savedLength)]];
          } else if (':' == buffer[cursor]) {
            // If the current cursor is a colon, we have a Key element
            if (elementStack.top() == kDEJSONParserElementObject) {
              elementStack.push(kDEJSONParserElementKey);
              [highlights
                addObject:[DEJSONHighlightComponent componentWithAttribute:_keyAttributes
                                                                  andRange:NSMakeRange(savedLocation, savedLength)]];
            } else {
              // Otherwise it's an error a key should be inside an object, and the error is the :
              [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                            andRange:NSMakeRange(cursor, 1)]];
            }
          } else {
            [highlights
              addObject:[DEJSONHighlightComponent componentWithAttribute:_valueAttributes
                                                                andRange:NSMakeRange(savedLocation, savedLength)]];
            BOOL error = NO;
            BOOL shouldRestoreCursor = shouldCursorBeRestored(elementStack, buffer[cursor]);
            elementStack = restoreValueStack(elementStack, buffer[cursor], cursor, range.length, error);
            if (error) {
              [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                            andRange:NSMakeRange(cursor, 1)]];
            }
            // Restoring the cursor
            if (shouldRestoreCursor) {
              cursor--;
            }
          }
          tokenStack.pop();
        } else {
          tokenStack.push(kDEJSONParserTokenQuotationMark);
          savedLocation = cursor;
          savedLength = 1;
        }
      }
    } else if (':' == buffer[cursor]) {
      // All valid colons should have been taken care with Key Element
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                      andRange:NSMakeRange(cursor, 1)]];
      }
    } else if (',' == buffer[cursor]) {
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        if (elementStack.top() != kDEJSONParserElementArray && elementStack.top() != kDEJSONParserElementObject) {
          // If you have a comma and is not within an array or Object
          [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                        andRange:NSMakeRange(cursor, 1)]];
        } else {
          // The Case of double commas
          cursor = skipWhiteSpaces(buffer, ++cursor, range.length);
          if (buffer[cursor] == ',') {
            [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                          andRange:NSMakeRange(cursor, 1)]];
          }
          // Restoring the cursor
          cursor--;
        }
      }
    } else if (']' == buffer[cursor]) {
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        // This means we are not inside a "" so it's valid
        if (tokenStack.top() == kDEJSONParserTokenBracket) {
          tokenStack.pop();
        }
        if (elementStack.top() == kDEJSONParserElementArray) {
          elementStack.pop();
          // If we're completing a value from a previous key, we should pop that too
          if (elementStack.top() == kDEJSONParserElementKey) {
            elementStack.pop();
          }
        } else {
          [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                        andRange:NSMakeRange(cursor, 1)]];
        }
      }
    } else if ('}' == buffer[cursor]) {
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        // This means we are not inside a "" so it's valid
        if (tokenStack.top() == kDEJSONParserTokenBrace) {
          tokenStack.pop();
        }
        if (elementStack.top() == kDEJSONParserElementObject) {
          elementStack.pop();
          // If we're completing a value from a previous key, we should pop that too
          if (elementStack.top() == kDEJSONParserElementKey) {
            elementStack.pop();
          }
        } else {
          [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                        andRange:NSMakeRange(cursor, 1)]];
        }
      }
    } else if (isNumericStart(buffer[cursor])) {
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        savedLocation = cursor;
        savedLength = 1;
        // Moving the Cursor to the next char
        cursor++;
        BOOL error = NO;
        cursor = getNumberContinuationLength(buffer, cursor, range.length, savedLength, error);
        [highlights
          addObject:[DEJSONHighlightComponent componentWithAttribute:error ? _errorAttributes : _numberAttributes
                                                            andRange:NSMakeRange(savedLocation, savedLength)]];
        cursor = skipWhiteSpaces(buffer, cursor, range.length);
        error = NO;
        BOOL shouldRestoreCursor = shouldCursorBeRestored(elementStack, buffer[cursor]);
        elementStack = restoreValueStack(elementStack, buffer[cursor], cursor, range.length, error);
        if (error) {
          [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                        andRange:NSMakeRange(cursor, 1)]];
        }
        // Restoring the Cursor
        if (shouldRestoreCursor) {
          cursor--;
        }
      }
    } else if (!std::isspace(buffer[cursor])) {
      // All the remaining chars that are not whitespaces
      if (tokenStack.top() != kDEJSONParserTokenQuotationMark) {
        savedLocation = cursor;
        savedLength = 1;
        // Moving the Cursor to the next char
        cursor++;
        cursor = completeAWord(buffer, cursor, range.length, savedLength);
        NSString *keyword = [text substringWithRange:NSMakeRange(savedLocation, savedLength)];
        // Search for keywords 'null', 'false'or 'true'
        if ([keyword isEqualToString:@"null"] || [keyword isEqualToString:@"true"] ||
            [keyword isEqualToString:@"false"]) {
          [highlights
            addObject:[DEJSONHighlightComponent componentWithAttribute:_numberAttributes
                                                              andRange:NSMakeRange(savedLocation, savedLength)]];
          cursor = skipWhiteSpaces(buffer, cursor, range.length);
          if (cursor < range.length) {
            BOOL error = NO;
            BOOL shouldRestoreCursor = shouldCursorBeRestored(elementStack, buffer[cursor]);
            elementStack = restoreValueStack(elementStack, buffer[cursor], cursor, range.length, error);
            if (error) {
              [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                            andRange:NSMakeRange(cursor, 1)]];
            }
            // Restoring the cursor
            if (shouldRestoreCursor) {
              cursor--;
            }
          }
        } else {
          [highlights
            addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                              andRange:NSMakeRange(savedLocation, savedLength)]];
        }
      }
    }
    savedLength++;
    // Saving the Previous char, this is helpful for escape chars
    if (cursor < range.length) {
      prev = buffer[cursor];
    }
    ++cursor;
  }
  free(buffer);

  // The Element stack should have only the start element at the end, if not, the stack is unbalanced
  // therefore we have an error.
  if (elementStack.top() != kDEJSONParserElementStart) {
    [highlights addObject:[DEJSONHighlightComponent componentWithAttribute:_errorAttributes
                                                                  andRange:NSMakeRange(range.length - 1, 1)]];
  }

  return highlights;
}

#pragma mark - Helpers

+ (NSRange)visibleCharacterRangeForTextView:(NSTextView *)textView
{
  NSRange glyphRange, charRange;
  NSRect visibleRect = [textView visibleRect];
  NSLayoutManager *layoutManager = [textView layoutManager];
  NSTextContainer *textContainer = [textView textContainer];
  NSPoint containerOrigin = [textView textContainerOrigin];

  // Convert from view coordinates to container
  // coordinates
  visibleRect = NSOffsetRect(visibleRect, -containerOrigin.x, -containerOrigin.y);

  glyphRange = [layoutManager glyphRangeForBoundingRect:visibleRect inTextContainer:textContainer];
  charRange = [layoutManager characterRangeForGlyphRange:glyphRange actualGlyphRange:NULL];

  return charRange;
}

@end
