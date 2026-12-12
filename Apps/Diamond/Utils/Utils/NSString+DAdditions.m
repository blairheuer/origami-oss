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

#import "NSString+DAdditions.h"

@implementation NSString (DAdditions)

- (NSString *)stringBySanitizingFileName
{
  // Replace any illegal filename characters with dashes.
  static NSCharacterSet *illegalFileNameCharacters = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    illegalFileNameCharacters = [NSCharacterSet characterSetWithCharactersInString:@"/\\?%*|\"<>"];
  });

  return [[self componentsSeparatedByCharactersInSet:illegalFileNameCharacters] componentsJoinedByString:@"-"];
}

+ (instancetype)stringFromBytes:(const unsigned long long)bytes
{
  const unsigned long long decimalFactor = 1000; // Could be 1024 if using binary magnitudes.
  if (bytes < decimalFactor) {
    // Trivial case, no conversion needed.
    if (bytes == 0) {
      return [NSString stringWithFormat:@"%@", NSLocalizedString(@"0 MB", @"Zero bytes display")];
    }
    return [NSString stringWithFormat:@"%llu %@", bytes, NSLocalizedString(@"Bytes", @"Bytes unit")];
  }

  NSString *unit = nil;
  float unitMultiplier = 1;
  if (bytes < (decimalFactor * decimalFactor)) {
    unit = NSLocalizedString(@"KB", @"Kilobytes unit abbreviation");
    unitMultiplier = 1;
  } else {
    unit = NSLocalizedString(@"MB", @"Megabytes unit abbreviation");
    unitMultiplier = 2;
  }

  double roundedDouble = (double)roundl((100.0 * (long double)bytes / pow(decimalFactor, unitMultiplier))) / 100.0;
  return [NSString stringWithFormat:@"%g %@", roundedDouble, unit];
}

- (instancetype)trimmedFirstLine
{
  NSString *ret = [self stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSArray *components = [ret componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
  if (components.count == 0) {
    return @"";
  }

  return
    [[components objectAtIndex:0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (BOOL)hasContentOtherThanWhitespaces
{
  NSString *test = [self stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  return (test.length > 0);
}

- (instancetype)stringByPaddingLeft:(NSUInteger)padLength withString:(NSString *)padString
{
  NSString *const indent = [@"" stringByPaddingToLength:padLength * padString.length
                                             withString:padString
                                        startingAtIndex:0];
  return [indent stringByAppendingString:self];
}

@end
