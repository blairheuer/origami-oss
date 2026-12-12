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

#import "NSString+DUniqueString.h"

#import <Utils/DPair.h>

@implementation NSString (DUniqueString)

struct _NameComponents {
  NSString *penultimateWord, *lastWord;
  NSUInteger statusCount, numberOfWords;
};

+ (instancetype)uniqueNameForPrefix:(NSString *)prefix currentNames:(NSArray<NSString *> *)nameList
{
  return [self uniqueNameForPrefix:prefix currentNames:nameList allowCopies:NO];
}

+ (instancetype)uniqueNameForPrefix:(NSString *)prefix
                       currentNames:(NSArray<NSString *> *)nameList
                        allowCopies:(BOOL)allowCopies
{
  if (!allowCopies) {
    if (prefix.length == 0) {
      return prefix;
    }
    if ([nameList containsObject:prefix]) {
      return _currentStatusName(prefix, nameList);
    }
    return prefix;
  }
  NSString *newName = [NSString uniqueNameForPrefix:prefix appendingSuffix:@"Copy"];
  while ([nameList containsObject:newName]) {
    NSUInteger statusCount = _splitNameForDuplication(prefix).statusCount;
    if (statusCount < 1) {
      statusCount = 1;
    }
    newName = _duplicatedStringForPrefix(newName, @"Copy", statusCount + 1);
  }
  return newName;
}

+ (instancetype)uniqueNameForPrefix:(NSString *)prefix appendingSuffix:(NSString *)suffix
{
  return _duplicatedStringForPrefix(prefix, suffix, 2);
}

#pragma mark - Helpers

static BOOL _isPositiveInteger(NSString *string)
{
  if (string.length <= 0 ||
      [string rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location != NSNotFound) {
    return NO;
  }
  return YES;
}

static DPair *_nameWithoutSuffixAndCurrentCollision(NSString *name)
{
  NSArray *components = [name componentsSeparatedByString:@" "];
  if (components.count >= 2) {
    if (!_isPositiveInteger(components.lastObject)) {
      return [DPair newWithFirst:name second:@0];
    } else {
      // Merge all previous components
      NSArray *componentsWithoutCollision = [components subarrayWithRange:NSMakeRange(0, components.count - 1)];
      NSString *nameWithoutCollision = [componentsWithoutCollision componentsJoinedByString:@" "];
      if (nameWithoutCollision.length > 0) {
        // If the previous part is empty, then we don't have a collision of anything
        return [DPair newWithFirst:nameWithoutCollision second:@([components.lastObject integerValue])];
      }
    }
  }
  return [DPair newWithFirst:name second:@0];
}

static NSString *_currentStatusName(NSString *name, NSArray<NSString *> *nameList)
{
  NSUInteger statusCount = 1;
  for (NSString *tmpName in nameList) {
    DPair *stripped = _nameWithoutSuffixAndCurrentCollision(tmpName);
    NSString *strippedName = stripped.first;
    NSInteger strippedCount = [stripped.second integerValue];

    if ([name isEqualToString:strippedName] && strippedCount >= statusCount) {
      statusCount = strippedCount + 1;
    }
  }
  return [NSString stringWithFormat:@"%@ %lu", name, (unsigned long)statusCount];
}

static _NameComponents _splitNameForDuplication(NSString *prefix)
{
  NSMutableCharacterSet *separatorSet = [NSMutableCharacterSet whitespaceAndNewlineCharacterSet];
  NSArray *wordsInName = [prefix componentsSeparatedByCharactersInSet:separatorSet];
  _NameComponents ret;
  ret.numberOfWords = wordsInName.count;
  ret.lastWord = @"";
  ret.penultimateWord = @"";
  if (ret.numberOfWords > 0) {
    ret.lastWord = wordsInName.lastObject;
  }
  if (ret.numberOfWords > 1) {
    ret.penultimateWord = [wordsInName objectAtIndex:ret.numberOfWords - 2];
  }
  ret.statusCount = (NSUInteger)[ret.lastWord integerValue]; // integerValue returns 0 if not a number
  return ret;
}

static NSString *_duplicatedStringForPrefix(NSString *prefix, NSString *suffix, NSUInteger firstNumber)
{
  _NameComponents nameComponents = _splitNameForDuplication(prefix);
  NSUInteger statusCount = nameComponents.statusCount;

  // less than two words
  if (nameComponents.numberOfWords <= 1) {
    return [NSString stringWithFormat:@"%@ %@", prefix, suffix];
  }

  // from now on, we will assume is a copy (unless intentionally added the suffix to the name)
  if (nameComponents.statusCount < firstNumber - 1) { // we want to start on firstNumber
    statusCount = firstNumber - 1;
  }
  statusCount++;

  // it is the first copy, add the index
  if ([nameComponents.lastWord isEqualToString:suffix]) {
    return [NSString stringWithFormat:@"%@ %lu", prefix, (unsigned long)statusCount];
  }

  // it is going to be the second+ copy, replace the index
  if ([nameComponents.penultimateWord isEqualToString:suffix] && statusCount > 2) {
    return [NSString stringWithFormat:@"%@%lu",
                                      [prefix substringToIndex:(prefix.length - nameComponents.lastWord.length)],
                                      (unsigned long)statusCount];
  }

  // many words but not a copy
  return [NSString stringWithFormat:@"%@ %@", prefix, suffix];
}

@end
