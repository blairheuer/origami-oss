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

#import "DEInspectorRecentFontCache.h"

#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>

static NSUInteger kNumberOfRecents = 5;

// We subclass this so we know if it's a recent font item or not
@interface DERecentFontMenuItem : NSMenuItem
@end

@implementation DERecentFontMenuItem
@end

@implementation DEInspectorRecentFontCache

+ (NSArray<NSString *> *)recentFonts
{
  return DEPreferences.recentFonts;
}

+ (void)registerRecentFont:(NSString *)fontName
{
  NSArray<NSString *> *const current = DEPreferences.recentFonts;
  NSMutableArray<NSString *> *newRecents = current ? current.mutableCopy : [NSMutableArray new];
  if (newRecents.count == 0) {
    [newRecents addObject:fontName];
  } else {
    // Check if this item already exists in our recent list
    // If so, we don't want to pop one, we want to pop the existing one
    // and move this to the front
    if ([newRecents containsObject:fontName]) {
      newRecents = [[newRecents filter:^BOOL(NSString *_Nonnull obj) {
        return !([obj isEqualToString:fontName]);
      }] mutableCopy];
    } else {
      // Didn't exist, so just pop the oldest recent font
      if (newRecents.count >= kNumberOfRecents) {
        [newRecents removeLastObject];
      }
    }
    [newRecents insertObject:fontName atIndex:0];
  }
  DEPreferences.recentFonts = [newRecents copy];
}

+ (void)injectRecentItemsIntoMenu:(NSMenu *)menu target:(id)target action:(SEL)action
{
  // First, strip out any existing recent items from this menu
  menu.itemArray = [menu.itemArray filter:^BOOL(NSMenuItem *_Nonnull obj) {
    return ![obj isKindOfClass:DERecentFontMenuItem.class];
  }];
  // Add the recent items
  NSArray<NSString *> *const recent = [DEInspectorRecentFontCache recentFonts];
  if (recent.count > 0) {
    // First insert our separator
    [menu insertItem:[NSMenuItem separatorItem] atIndex:0];
    // Insert in reverse at index 0 so we will end up with correct ordering
    for (NSString *const recentFontName in recent.reverseObjectEnumerator) {
      DERecentFontMenuItem *const recentItem = [[DERecentFontMenuItem alloc] initWithTitle:recentFontName
                                                                                    action:action
                                                                             keyEquivalent:@""];
      recentItem.representedObject = recentFontName;
      recentItem.target = target;
      [menu insertItem:recentItem atIndex:0];
    }
  }
}

@end
