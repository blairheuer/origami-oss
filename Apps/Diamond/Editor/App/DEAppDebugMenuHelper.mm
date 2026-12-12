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

#import "DEAppDebugMenuHelper.h"

#import <AppKit/AppKit.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/DEUndoManager.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreference+Mutations.h>
#import <DiamondPreferences/DEPreferences.h>
#import <PreferencesCore/DEPreferenceKind.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEAppDebugMenuHelper

+ (NSArray<NSMenuItem *> *)debugMenuItems
{
  NSMutableArray<NSMenuItem *> *menuItems = [NSMutableArray new];

  // Preferences
  {
    // Filter toggleable preferences by type.
    NSMutableArray<DEPreference *> *experiments = [NSMutableArray new];
    for (DEPreference *preference in DEPreferences.allPreferenceObjects) {
      if (preference.type == DEPreferenceTypeBool || preference.options.count) {
        switch (preference.kind) {
          case DEPreferenceKindExperiment:
            [experiments addObject:preference];
            break;
          case DEPreferenceKindSetting:
          case DEPreferenceKindState:
            // We do not show state or user preferences in the debug menu.
            break;
          default:
            DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPreferenceKind, preference.kind);
            break;
        }
      }
    }

    NSMenu *submenu = [NSMenu new];

    // Add experiments
    if (experiments.count) {
      [submenu addItem:[[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Experiments", nil)
                                                  action:nil
                                           keyEquivalent:@""]];
      [self addPreferences:experiments toMenu:submenu];

      // Add reset menu item
      [submenu addItem:[NSMenuItem separatorItem]];
      NSMenuItem *resetMenuItem = [NSMenuItem new];
      resetMenuItem.title = NSLocalizedString(@"Reset Experiments to Defaults", nil);
      resetMenuItem.target = self;
      resetMenuItem.action = @selector(resetexperiments:);
      [submenu addItem:resetMenuItem];
    }

    NSMenuItem *reportMenuItem = [NSMenuItem new];
    reportMenuItem.title = NSLocalizedString(@"Preferences & Experiments Report", nil);
    reportMenuItem.target = self;
    reportMenuItem.action = @selector(preferencesReport:);
    [submenu addItem:reportMenuItem];

    // Put the submenu in a menu and add to result
    NSMenuItem *menuItem = [NSMenuItem new];
    menuItem.title = NSLocalizedString(@"Experiments", nil);
    menuItem.submenu = submenu;
    [menuItems addObject:menuItem];
  }

  return menuItems;
}

+ (void)addPreferences:(NSArray<DEPreference *> *)preferences toMenu:(NSMenu *)menu
{
  // Make sure that the preferences are always sorted alphabetically.
  preferences = [preferences sortedArrayUsingComparator:^NSComparisonResult(DEPreference *obj1, DEPreference *obj2) {
    return [obj1.name localizedCaseInsensitiveCompare:obj2.name];
  }];

  // Add preferences to menu
  for (DEPreference *preference in preferences) {
    NSString *title = preference.name;
    NSString *toolTip = preference.key;

    if (preference.desc.length > 0) {
      toolTip = [toolTip stringByAppendingFormat:@"\n\n%@", preference.desc];
    }
    if (preference.restartRequired) {
      title = [title stringByAppendingString:@" \u21BA"];
      toolTip = [toolTip stringByAppendingFormat:@"\n\n(Restart Required)"];
    }

    NSMenuItem *const menuItem = [NSMenuItem new];
    menuItem.title = title;
    menuItem.toolTip = toolTip;
    if (preference.options.count) {
      // If this has options then build an option submenu.
      NSMenu *const optionMenu = [NSMenu new];
      [preference.options enumerateObjectsUsingBlock:^(
                            DEPreferenceOption *_Nonnull option, NSUInteger optionIdx, BOOL *_Nonnull optionStop) {
        NSMenuItem *const optionMenuItem = [NSMenuItem new];
        optionMenuItem.title = option.name;
        optionMenuItem.tag = (NSInteger)optionIdx;
        optionMenuItem.target = self;
        optionMenuItem.action = @selector(toggleMenuItem:);
        optionMenuItem.representedObject = preference;
        [optionMenu addItem:optionMenuItem];
      }];
      [menuItem setSubmenu:optionMenu];
    } else {
      // No options so this toggles boolean.
      menuItem.tag = NSNotFound;
      menuItem.target = self;
      menuItem.action = @selector(toggleMenuItem:);
      menuItem.representedObject = preference;
    }
    [menu addItem:menuItem];
  }
}

+ (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  if ([menuItem.representedObject isKindOfClass:[DEPreference class]]) {
    DEPreference *preference = (DEPreference *)menuItem.representedObject;
    if (menuItem.tag == NSNotFound) {
      [menuItem setState:preference.boolValue];
    } else {
      DEPreferenceOption *option = preference.options[(NSUInteger)menuItem.tag];
      [menuItem setState:[preference.currentValue isEqual:option.value]];
    }
    return YES;
  } else if (menuItem.action == @selector(resetexperiments:) || menuItem.action == @selector(preferencesReport:)) {
    return YES;
  }

  return NO;
}

+ (void)toggleMenuItem:(NSMenuItem *)menuItem
{
  if ([menuItem.representedObject isKindOfClass:[DEPreference class]]) {
    DEPreference *preference = (DEPreference *)menuItem.representedObject;
    if (menuItem.tag == NSNotFound) {
      [preference setBoolValue:!preference.boolValue];
    } else {
      DEPreferenceOption *option = preference.options[(NSUInteger)menuItem.tag];
      preference.valueSetterBlock(option.value);
    }
  }
}

+ (void)resetexperiments:(NSMenuItem *)menuItem
{
  BOOL restartRequired = NO;
  for (DEPreference *preference in DEPreferences.allPreferenceObjects) {
    if (preference.kind == DEPreferenceKindExperiment) {
      [preference resetToDefault];
      if (preference.restartRequired) {
        restartRequired = YES;
      }
    }
  }

  NSAlert *alert = [NSAlert new];
  alert.messageText = NSLocalizedString(@"Experiments Reset", nil);
  if (restartRequired) {
    alert.informativeText =
      NSLocalizedString(@"You will need to restart Origami to set all Experiments to default.", nil);
  } else {
    alert.informativeText = NSLocalizedString(@"All Experiments have been reset to default.", nil);
  }
  [alert runModal];
}

+ (void)preferencesReport:(NSMenuItem *)menuItem
{
  NSMutableString *experiments = [NSMutableString string];
  NSMutableString *state = [NSMutableString string];
  NSMutableString *prefs = [NSMutableString string];

  for (DEPreference *preference in DEPreferences.allPreferenceObjects) {
    switch (preference.kind) {
      case DEPreferenceKindExperiment:
        [experiments appendFormat:@"%@:%@\n", preference.key, preference.printableValue];
        break;
      case DEPreferenceKindSetting:
        [prefs appendFormat:@"%@:%@\n", preference.key, preference.printableValue];
        break;
      case DEPreferenceKindState:
        [state appendFormat:@"%@:%@\n", preference.key, preference.printableValue];
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPreferenceKind, preference.kind);
        break;
    }
  }

  NSString *str =
    [NSString stringWithFormat:@"==== Experiments ====\n%@\n==== State ====\n%@\n==== Preferences ====\n%@",
                               experiments,
                               state,
                               prefs];

  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  [pasteboard declareTypes:@[ NSPasteboardTypeString ] owner:nil];
  [pasteboard setString:str forType:NSPasteboardTypeString];

  NSAlert *alert = [NSAlert new];
  alert.messageText = NSLocalizedString(@"Preferences Report", nil);
  alert.informativeText = NSLocalizedString(@"All your preferences have been copied to the clipboard.", nil);
  [alert runModal];
}

@end
