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

#import "NSString+DSearch.h"

#import <DEReportObjC/DEReportObjC.h>

#import "NSArray+DAdditions.h"

@implementation NSString (DSearch)

- (BOOL)matchesSearchTerm:(NSString *)searchTerm
{
  return [self.class components:@[ self ] matchSearchTerm:searchTerm];
}

+ (BOOL)components:(NSArray<NSString *> *)components matchSearchTerm:(NSString *)searchTerm
{
  NSString *sanitizedSearch = [self _sanitizeSearchTerm:searchTerm];
  if (!sanitizedSearch || sanitizedSearch.length == 0) {
    return NO;
  }
  NSArray<NSString *> *searchFilterWords = [sanitizedSearch componentsSeparatedByString:@" "];
  const BOOL multiWordSearch = searchFilterWords.count > 1;
  if (multiWordSearch) {
    // Return YES if any of the components matches each search term word
    BOOL matchesAllSearchFilterTerms = YES;
    for (NSString *word in searchFilterWords) {
      BOOL matchesWord = NO;
      for (NSString *component in components) {
        if ([component localizedCaseInsensitiveContainsString:word]) {
          matchesWord = YES;
          break;
        }
      }
      if (!matchesWord) {
        matchesAllSearchFilterTerms = NO;
      }
    }
    return matchesAllSearchFilterTerms;
  } else {
    // Return YES if any of the components matches the search
    for (NSString *component in components) {
      if ([component localizedCaseInsensitiveContainsString:sanitizedSearch]) {
        return YES;
      }
    }
  }
  // No match
  return NO;
}

#pragma mark - Helpers

+ (NSString *)_sanitizeSearchTerm:(NSString *)searchTerm
{
  // Replace multiple unwanted spaces with a single space
  NSError *regexError = nil;
  NSString *unwantedSpacesPattern = @"\\s+";
  NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:unwantedSpacesPattern
                                                                         options:NSRegularExpressionCaseInsensitive
                                                                           error:&regexError];
  if (regexError) {
    DEReportMustFix(@"Error sanitizing search term input: %@. Error: %@", searchTerm, regexError);
    return nil;
  }
  NSString *singleSpaceTemplate = @" ";
  NSString *trimmedString = [regex stringByReplacingMatchesInString:searchTerm
                                                            options:0
                                                              range:NSMakeRange(0, searchTerm.length)
                                                       withTemplate:singleSpaceTemplate];
  // Remove leading/trailing white spaces
  return [trimmedString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

@end
