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

#import <Foundation/Foundation.h>

@interface NSString (DAdditions)

@property (atomic, readonly, copy) NSString *stringBySanitizingFileName;

// Returns a formatted string in either Bytes, Kylobytes or Megabytes from the provided amount of bytes.
// This method rounds the value to display no more than 2 decimal places.
+ (instancetype)stringFromBytes:(const unsigned long long)bytes;

// Returns a layer name friendly version of a string where, for multiline text, only the first line
// of the string is returned. Spaces and tabs are also removed from the beginnign and the end.
- (instancetype)trimmedFirstLine;

/// Checks if the string has a value and is not just whitespaces.
/// For example the string " " would return NO
- (BOOL)hasContentOtherThanWhitespaces;

/**
 Prefixes string padLength times in front of our self. E.g. if we are "hello" and we call this
 with [self padLeft:10 withString:@"."] we'd end up with ..........hello
 @param padLength The number of times string will be prefixed before appending our current string
 @param padString The string to pad left with
 @return A new string that is prefixed by padString padLength number of times
 */
- (instancetype)stringByPaddingLeft:(NSUInteger)padLength withString:(NSString *)padString;

@end
