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

#import "DEDropdownMenu.h"

const DEDropdownMenu menuWithItems(const std::vector<DEDropdownMenuItem> &items,
                                   id target,
                                   SEL selector,
                                   NSInteger selectedIndex,
                                   DEDropDownMenuToolTipType toolTipType)
{
  NSMenu *m = [[NSMenu alloc] initWithTitle:@""];
  m.autoenablesItems = NO;

  NSMenuItem *selectedItem;
  NSInteger idx = 0;
  for (const auto &itemStruct : items) {
    if (itemStruct.isSeparator()) {
      [m addItem:[NSMenuItem separatorItem]];
    } else {
      BOOL header = itemStruct.isHeader();

      NSMenuItem *item = [m addItemWithTitle:itemStruct.title ?: @"" action:NULL keyEquivalent:@""];
      item.representedObject = itemStruct.representedObject;
      item.indentationLevel = itemStruct.indent;
      item.image = itemStruct.image;
      item.target = header ? nil : target;
      item.action = header ? nil : selector;
      if (toolTipType == DEDropDownMenuToolTipTypeIndex) {
        item.toolTip = [NSString stringWithFormat:@"Index: %ld", static_cast<long>(idx)];
      }
      item.state = idx == selectedIndex ? NSControlStateValueOn : NSControlStateValueOff;
      item.enabled = !header && !itemStruct.disabled;

      if (idx == selectedIndex) {
        selectedItem = item;
      }
    }

    idx++;
  }
  return {m, selectedItem};
}
