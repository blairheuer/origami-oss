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

#import "DEFontFaceDisplayName.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *_axisTagString(uint32_t identifier)
{
  const char chars[4] = {
    static_cast<char>((identifier >> 24) & 0xFF),
    static_cast<char>((identifier >> 16) & 0xFF),
    static_cast<char>((identifier >> 8) & 0xFF),
    static_cast<char>(identifier & 0xFF),
  };
  return [[NSString alloc] initWithBytes:chars length:4 encoding:NSASCIIStringEncoding] ?: @"";
}

NSString *
DEFontFaceDisplayName(NSString *familyName, CTFontSymbolicTraits symbolicTraits, NSSet<NSString *> *variationAxisTags)
{
  NSMutableArray<NSString *> *const suffixes = [NSMutableArray array];
  if ((symbolicTraits & kCTFontItalicTrait) != 0 && ![variationAxisTags containsObject:@"ital"] &&
      ![variationAxisTags containsObject:@"slnt"]) {
    [suffixes addObject:NSLocalizedString(@"Italic", @"Font face trait")];
  }
  if ((symbolicTraits & kCTFontBoldTrait) != 0 && ![variationAxisTags containsObject:@"wght"]) {
    [suffixes addObject:NSLocalizedString(@"Bold", @"Font face trait")];
  }
  if ((symbolicTraits & kCTFontCondensedTrait) != 0 && ![variationAxisTags containsObject:@"wdth"]) {
    [suffixes addObject:NSLocalizedString(@"Condensed", @"Font face trait")];
  }
  if ((symbolicTraits & kCTFontExpandedTrait) != 0 && ![variationAxisTags containsObject:@"wdth"]) {
    [suffixes addObject:NSLocalizedString(@"Expanded", @"Font face trait")];
  }
  if (suffixes.count == 0) {
    return familyName;
  }
  return [NSString stringWithFormat:@"%@ %@", familyName, [suffixes componentsJoinedByString:@" "]];
}

NSString *DEFontFaceDisplayNameForFont(CTFontRef font, NSString *fallbackFamilyName)
{
  NSString *const fontFamilyName = (__bridge_transfer NSString *)CTFontCopyFamilyName(font);
  NSString *const familyName = fontFamilyName.length > 0 ? fontFamilyName : fallbackFamilyName;
  NSMutableSet<NSString *> *const axisTags = [NSMutableSet set];
  NSArray *const axes = (__bridge_transfer NSArray *)CTFontCopyVariationAxes(font);
  for (NSDictionary *const axis in axes) {
    NSNumber *const identifier = axis[(__bridge NSString *)kCTFontVariationAxisIdentifierKey];
    if (identifier != nil) {
      [axisTags addObject:_axisTagString(identifier.unsignedIntValue)];
    }
  }
  return DEFontFaceDisplayName(familyName, CTFontGetSymbolicTraits(font), axisTags);
}

NSArray<NSString *> *DEDisambiguatedFontDisplayNames(NSArray<NSString *> *displayNames)
{
  NSCountedSet<NSString *> *const counts = [NSCountedSet setWithArray:displayNames];
  NSMutableDictionary<NSString *, NSNumber *> *const usedCounts = [NSMutableDictionary dictionary];
  NSMutableArray<NSString *> *const result = [NSMutableArray arrayWithCapacity:displayNames.count];
  for (NSString *const displayName in displayNames) {
    const NSUInteger usedCount = usedCounts[displayName].unsignedIntegerValue;
    if ([counts countForObject:displayName] > 1 && usedCount > 0) {
      [result addObject:[NSString stringWithFormat:@"%@ (%lu)", displayName, usedCount + 1]];
    } else {
      [result addObject:displayName];
    }
    usedCounts[displayName] = @(usedCount + 1);
  }
  return result;
}

NS_ASSUME_NONNULL_END
