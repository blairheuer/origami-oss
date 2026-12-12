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

// Possible sources for analytics events
typedef NS_ENUM(NSInteger, DEAnalyticsSource) {
  // An undefined source.
  DEAnalyticsSourceUndefined = 0,

  // An item on the menu. It doesn't differentiate between the shortcut or manual selection.
  DEAnalyticsSourceMenuItem,

  // An alternate item on the menu. Selected by pressing a modifier key.
  DEAnalyticsSourceMenuItemAlternate,

  // The Origami Welcome Window.
  DEAnalyticsSourceWelcomeWindow,

  // A toolbar item.
  DEAnalyticsSourceToolbarItem,

  // Am alternate toolbar item presses in combination of a modifier key.
  DEAnalyticsSourceToolbarItemAlternate,

  // A double click event.
  DEAnalyticsSourceDoubleClick,

  // Replace Layer item on the menu.
  DEAnalyticsSourceMenuItemReplaceLayer,

  // Replace Layer item on the menu by pressing a modifier key.
  DEAnalyticsSourceMenuItemReplaceLayerAlternate,

  // Replace Layer Right click menu item.
  DEAnalyticsSourceRightClickMenuItemReplaceLayer,

  // Replace Layer Right click menu item by pressing a modifier key.
  DEAnalyticsSourceRightClickMenuItemReplaceLayerAlternate,

  // Replace Patch Right click menu item.
  DEAnalyticsSourceRightClickMenuItemReplacePatch,

  // Replace Patch Right click menu item by pressing a modifier key.
  DEAnalyticsSourceRightClickMenuItemReplacePatchAlternate,

  // Insert Patch item on the menu.
  DEAnalyticsSourceMenuItemInsertPatch,

  // Insert Patch item on the menu by pressing a modifier key.
  DEAnalyticsSourceMenuItemInsertPatchAlternate,

  // Replace Patch item on the menu.
  DEAnalyticsSourceMenuItemReplacePatch,

  // Replace Patch item on the menu by pressing a modifier key.
  DEAnalyticsSourceMenuItemReplacePatchAlternate,

  // When inserting a patch without the library, just by usung a hotkey.
  DEAnalyticsSourcInsertPatchWithHotkey,

  // When insertion was triggered by dragging to an empty area
  DEAnalyticsSourceDraggedConnectionToEmptyArea,
};

NS_INLINE NSString *SourceNameFromDEAnalyticsSource(DEAnalyticsSource source)
{
  switch (source) {
    case DEAnalyticsSourceUndefined:
      return @"";
    case DEAnalyticsSourceMenuItem:
      return @"Menu Item";
    case DEAnalyticsSourceMenuItemAlternate:
      return @"Menu Item Alternate";
    case DEAnalyticsSourceWelcomeWindow:
      return @"Welcome Window";
    case DEAnalyticsSourceToolbarItem:
      return @"Toolbar Item";
    case DEAnalyticsSourceToolbarItemAlternate:
      return @"Toolbar Item Alternate";
    case DEAnalyticsSourceDoubleClick:
      return @"Double Click";
    case DEAnalyticsSourceMenuItemReplaceLayer:
      return @"Replace Layer Menu Item";
    case DEAnalyticsSourceMenuItemReplaceLayerAlternate:
      return @"Replace Layer Menu Item Alternate";
    case DEAnalyticsSourceRightClickMenuItemReplaceLayer:
      return @"Replace Layer Right Click Menu Item";
    case DEAnalyticsSourceRightClickMenuItemReplaceLayerAlternate:
      return @"Replace Layer Right Click Menu Item Alternate";
    case DEAnalyticsSourceRightClickMenuItemReplacePatch:
      return @"Replace Patch Right Click Menu Item";
    case DEAnalyticsSourceRightClickMenuItemReplacePatchAlternate:
      return @"Replace Patch Right Click Menu Item Alternate";
    case DEAnalyticsSourceMenuItemInsertPatch:
      return @"Insert Patch Menu Item";
    case DEAnalyticsSourceMenuItemInsertPatchAlternate:
      return @"Insert Patch Menu Item Alternate";
    case DEAnalyticsSourceMenuItemReplacePatch:
      return @"Replace Patch Menu Item";
    case DEAnalyticsSourceMenuItemReplacePatchAlternate:
      return @"Replace Patch Menu Item Alternate";
    case DEAnalyticsSourcInsertPatchWithHotkey:
      return @"Insert Patch with Hotkey";
    case DEAnalyticsSourceDraggedConnectionToEmptyArea:
      return @"Insert Patch by dragging connection to empty area";
    default:
      return nil;
  }
}
