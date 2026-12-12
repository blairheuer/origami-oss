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

#import <EditorAnalytics/DEAnalyticsSources.h>

// Possible actions when selecting a main from the patch picker. Even if 'Delete' is a possible action, it is
// currently not included in this enum as it is being handled by a different protocol function.
typedef NS_ENUM(NSInteger, DEPatchPickerAction) {
  // Insert a patch/layer.
  DEPatchPickerActionInsert,

  // Replace the focused patch/layer with the selected main.
  DEPatchPickerActionReplace,

  // Wrap focused layer(s) with the selected main (must be a container type patch).
  DEPatchPickerActioWrap,
};

NS_INLINE DEPatchPickerAction DEPatchPickerActionFromDEAnalyticsSource(DEAnalyticsSource source)
{
  DEPatchPickerAction action;
  switch (source) {
    case DEAnalyticsSourceMenuItemReplaceLayer:
    case DEAnalyticsSourceMenuItemReplaceLayerAlternate:
    case DEAnalyticsSourceRightClickMenuItemReplaceLayer:
    case DEAnalyticsSourceRightClickMenuItemReplaceLayerAlternate:
    case DEAnalyticsSourceRightClickMenuItemReplacePatch:
    case DEAnalyticsSourceRightClickMenuItemReplacePatchAlternate:
      action = DEPatchPickerActionReplace;
      break;

    case DEAnalyticsSourceUndefined:
    case DEAnalyticsSourceMenuItem:
    case DEAnalyticsSourceMenuItemAlternate:
    case DEAnalyticsSourceWelcomeWindow:
    case DEAnalyticsSourceToolbarItem:
    case DEAnalyticsSourceToolbarItemAlternate:
    case DEAnalyticsSourceDoubleClick:
    case DEAnalyticsSourceMenuItemInsertPatch:
    case DEAnalyticsSourceMenuItemInsertPatchAlternate:
    case DEAnalyticsSourceMenuItemReplacePatch:
    case DEAnalyticsSourceMenuItemReplacePatchAlternate:
    case DEAnalyticsSourcInsertPatchWithHotkey:
    case DEAnalyticsSourceDraggedConnectionToEmptyArea:
    default:
      action = DEPatchPickerActionInsert;
      break;
  }
  return action;
}
