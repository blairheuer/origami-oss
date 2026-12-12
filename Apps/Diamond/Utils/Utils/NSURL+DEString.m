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

#import "NSURL+DEString.h"

NS_ASSUME_NONNULL_BEGIN

static NSCharacterSet *DEURLValidCharacterSet(void)
{
  static NSCharacterSet *validCharacterSet;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    validCharacterSet =
      [NSCharacterSet characterSetWithCharactersInString:
                        @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~:/?#[]@!$&'()*+,;=%"];
  });
  return validCharacterSet;
}

static NSCharacterSet *DEURLInvalidCharacterSet(void)
{
  static NSCharacterSet *invalidCharacterSet;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    invalidCharacterSet = DEURLValidCharacterSet().invertedSet;
  });
  return invalidCharacterSet;
}

static BOOL DEIsHexDigit(unichar character)
{
  return (character >= '0' && character <= '9') || (character >= 'a' && character <= 'f') ||
    (character >= 'A' && character <= 'F');
}

static BOOL DEHasOnlyValidPercentEscapes(NSString *string)
{
  NSUInteger const length = string.length;
  for (NSUInteger index = 0; index < length; index++) {
    if ([string characterAtIndex:index] != '%') {
      continue;
    }
    if (index + 2 >= length || !DEIsHexDigit([string characterAtIndex:index + 1]) ||
        !DEIsHexDigit([string characterAtIndex:index + 2])) {
      return NO;
    }
  }
  return YES;
}

NSURL *_Nullable DEURLFromStringRejectingInvalidCharacters(NSString *_Nullable string)
{
  if (!string || [string rangeOfCharacterFromSet:DEURLInvalidCharacterSet()].location != NSNotFound ||
      !DEHasOnlyValidPercentEscapes(string)) {
    return nil;
  }
  return [NSURL URLWithString:string];
}

NSURL *_Nullable DEURLFromStringEncodingInvalidCharacters(NSString *_Nullable string)
{
  NSString *const encodedString = [string stringByAddingPercentEncodingWithAllowedCharacters:DEURLValidCharacterSet()];
  if (!encodedString || !DEHasOnlyValidPercentEscapes(encodedString)) {
    return nil;
  }
  return [NSURL URLWithString:encodedString];
}

NS_ASSUME_NONNULL_END
