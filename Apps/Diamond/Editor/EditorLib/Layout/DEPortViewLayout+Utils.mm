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

#import "DEPortViewLayout+Utils.h"

#import <EditorLib/DEPortValueViewController.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <DiamondPreferences/DEPreferences.h>

@implementation DEPortViewLayout (Utils)

- (CGSize)defaultValueViewSize
{
  // If not hidden (or forced visible) then defer to port class to determine
  // the default size of the value view, if any.
  if (!self.portModel.editorData.hiddenValue || self.overrideHiddenValue) {
    if (const Class typeClass = [DEPortValueViewController valueTypeClass:self.portModel]) {
      return [typeClass defaultSizeForPort:self.portModel location:self.location];
    }
  }

  // Return a reasonable default for hidden or unknown ports.
  return {
    .height = 2 * deGrid,
    .width = 2 * deGrid,
  };
}

- (BOOL)canUseExtraWidth
{
  if (!DEPreferences.expandPortsToFillAvailableSpace) {
    return NO;
  }

  if (!self.portModel.editorData.hiddenValue || self.overrideHiddenValue) {
    if (const Class typeClass = [DEPortValueViewController valueTypeClass:self.portModel]) {
      return [typeClass supportsCustomSize];
    }
  }
  return NO;
}

@end
