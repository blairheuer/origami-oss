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

#import "DEInspectorFontUtils.h"

#import <Common/DFontManager.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/text/DTParseFont.h>

// Allow HelveticaNeue, San Francisco, Roboto
NSMenu *diamond::inspector::fontMenu(NSString *selectedName, DFontManager *fontManager, id target, SEL action)
{
  NSSet<NSString *> *const embeddedFontNames = fontManager.embeddedPostScriptNames;
  // If any of these are installed, they will show up
  NSArray *interfaceAppropriateFonts = @[
    @"Helvetica Neue",
    @"Segoe UI",
    @"Roboto",
    @"SF Compact Text",
    @"SF Compact Display",
    @"SF Pro Text",
    @"SF Pro Display",
    @"SF UI Text",
    @"SF UI Display",
    @"Optimistic",
    @"Optimistic Iris VF",
  ];

  NSMutableOrderedSet<NSString *> *const availableFamilies = [NSMutableOrderedSet orderedSet];
  NSMutableSet<NSString *> *const availableFontNames = [NSMutableSet set];
  for (DRFont *const font in fontManager.availableFonts) {
    if (font.familyName.length > 0) {
      [availableFamilies addObject:font.familyName];
    }
    if (font.fontName.length > 0) {
      [availableFontNames addObject:font.fontName];
    }
  }
  NSArray<NSString *> *const families =
    [availableFamilies.array sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
  NSArray *legitOptions = [families filter:^BOOL(NSString *familyName) {
    return [interfaceAppropriateFonts containsObject:familyName];
  }];
  NSArray *worseOptions = [families filter:^BOOL(NSString *familyName) {
    return ![interfaceAppropriateFonts containsObject:familyName];
  }];

  NSMenu *optionsMenu = [[NSMenu alloc] initWithTitle:@""];

  auto makeFontFamilyMenuItem = [&](NSArray<NSArray *> *familyMembers, NSString *familyName) {
    NSMenu *submenu = [[NSMenu alloc] initWithTitle:familyName];

    NSMenuItem *submenuItem = [NSMenuItem new];
    submenuItem.title = familyName;
    [submenuItem setSubmenu:submenu];

    for (NSArray *familyData in familyMembers) {
      NSString *fontName = familyData[0];
      NSString *weightName = familyData[1];
      NSMenuItem *item = [submenu addItemWithTitle:weightName action:action keyEquivalent:@""];
      item.target = target;
      item.representedObject = fontName;
      item.state = [selectedName isEqualToString:fontName];
    }

    return submenuItem;
  };

  auto makeFontFamilyMenuItemForName = [&](NSString *familyName) {
    NSArray<NSArray *> *const familyMembers =
      [[[NSFontManager sharedFontManager] availableMembersOfFontFamily:familyName] filter:^BOOL(NSArray *member) {
        return member.count > 0 && [availableFontNames containsObject:member.firstObject];
      }];
    return makeFontFamilyMenuItem(familyMembers, familyName);
  };

  // Fonts embedded in this prototype, listed first (grouped by family, only the embedded faces). These
  // travel with the document, so they take precedence in the picker over installed/system fonts.
  if (embeddedFontNames.count > 0) {
    NSFontManager *sharedFontManager = [NSFontManager sharedFontManager];
    NSMutableDictionary<NSString *, NSMutableArray<NSArray *> *> *membersByFamily = [NSMutableDictionary dictionary];
    for (NSString *fontName in embeddedFontNames) {
      NSFont *font = [NSFont fontWithName:fontName size:12];
      NSString *familyName = font.familyName ?: fontName;
      // Prefer the face label NSFontManager reports for this member; fall back to the display name.
      NSString *faceLabel = font.displayName ?: fontName;
      for (NSArray *member in [sharedFontManager availableMembersOfFontFamily:familyName]) {
        if (member.count > 1 && [member.firstObject isEqual:fontName]) {
          faceLabel = member[1];
          break;
        }
      }
      NSMutableArray<NSArray *> *members = membersByFamily[familyName];
      if (members == nil) {
        members = [NSMutableArray array];
        membersByFamily[familyName] = members;
      }
      [members addObject:@[ fontName, faceLabel ]];
    }

    NSMenuItem *headerItem = [optionsMenu
      addItemWithTitle:NSLocalizedString(@"In this prototype",
                                         @"Fonts menu section header for fonts embedded in the current prototype")
                action:NULL
         keyEquivalent:@""];
    headerItem.enabled = NO;
    NSArray<NSString *> *sortedFamilies =
      [membersByFamily.allKeys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
    for (NSString *familyName in sortedFamilies) {
      [optionsMenu addItem:makeFontFamilyMenuItem(membersByFamily[familyName], familyName)];
    }
    [optionsMenu addItem:[NSMenuItem separatorItem]];
  }

  // Add system items
  NSArray<NSArray *> *systemFamilyData = [DTSystemFontGetOptions() map:^id(NSString *variant) {
    NSString *fontName = [NSString stringWithFormat:@"%@-%@", DTFontSystemName, variant];
    return @[ fontName, variant ];
  }];
  [optionsMenu addItem:makeFontFamilyMenuItem(systemFamilyData, DTFontSystemName)];

  // -----
  [optionsMenu addItem:[NSMenuItem separatorItem]];

  // Add non-"System" installed system fonts
  for (NSString *familyName in legitOptions) {
    [optionsMenu addItem:makeFontFamilyMenuItemForName(familyName)];
  }

  // -----
  [optionsMenu addItem:[NSMenuItem separatorItem]];

  NSMenuItem *otherMenuItem =
    [optionsMenu addItemWithTitle:NSLocalizedString(@"Other", @"Title of menu item containing non-suggested fonts")
                           action:NULL
                    keyEquivalent:@""];
  [otherMenuItem setSubmenu:[[NSMenu alloc] initWithTitle:@""]];

  for (NSString *familyName in worseOptions) {
    [otherMenuItem.submenu addItem:makeFontFamilyMenuItemForName(familyName)];
  }

  return optionsMenu;
}
