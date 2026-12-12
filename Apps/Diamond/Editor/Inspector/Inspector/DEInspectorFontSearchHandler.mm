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

#import "DEInspectorFontSearchHandler.h"

#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSString+DSearch.h>

@implementation DEInspectorFontSearchHandler

- (NSArray<NSMenuItem *> *)filterItems:(NSArray<NSMenuItem *> *)items withSearch:(NSString *)search
{
  __block NSArray<NSMenuItem *> *otherFonts = nil;
  return [[items filter:^BOOL(NSMenuItem *obj) {
    NSString *const title = obj.title;
    if ([title isEqualToString:@"Other"]) {
      otherFonts = [obj.submenu.itemArray map:^id _Nullable(NSMenuItem *_Nonnull subObj) {
        if ([subObj.title matchesSearchTerm:search]) {
          // Submenu item, make sure to copy
          return [subObj copy];
        }
        return nil;
      }];
      // Don't include "Other" itself
      return NO;
    }
    return [title matchesSearchTerm:search];
  }] arrayByAddingObjectsFromArray:otherFonts];
}

@end
