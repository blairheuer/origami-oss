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

#import <vector>

#import <Cocoa/Cocoa.h>

typedef NS_ENUM(NSInteger, DEDropDownMenuToolTipType) {
  DEDropDownMenuToolTipTypeNone,
  DEDropDownMenuToolTipTypeIndex,
};

struct DEDropdownMenuItem {
  NSString *title = nil;
  NSImage *image = nil;
  id<NSObject> representedObject = nil;
  NSInteger indent = 0;
  BOOL disabled = NO;

  bool operator==(const DEDropdownMenuItem &) const;

  bool isSeparator() const
  {
    return title == nil && representedObject == nil && indent == 0;
  }

  bool isHeader() const
  {
    return title != nil && representedObject == nil && indent == 0;
  }

  static DEDropdownMenuItem separator()
  {
    return {nil, nil, nil, 0};
  }
};

struct DEDropdownMenu {
  NSMenu *menu;
  NSMenuItem *selectedItem;
};

const DEDropdownMenu menuWithItems(const std::vector<DEDropdownMenuItem> &items,
                                   id target,
                                   SEL selector,
                                   NSInteger selectedIndex,
                                   DEDropDownMenuToolTipType toolTipType);
