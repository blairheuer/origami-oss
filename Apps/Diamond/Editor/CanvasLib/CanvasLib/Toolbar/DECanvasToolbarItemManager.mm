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

#import "DECanvasToolbarItemManager.h"

#import <algorithm>
#import <string>

#import <EngineTypeAdapter/objc_interop.h>
#import <folly/container/F14Map.h>

#import "DECanvasDefaultToolbarItems.h"
#import "DECanvasToolbarItem.h"

@implementation DECanvasToolbarItemManager {
  std::vector<std::vector<id<DECanvasToolbarItem>>> _items;
  // We need to just keep a flat array for the touchbar
  std::vector<id<DECanvasToolbarItem>> _touchbarItems;
  folly::F14FastMap<std::string, id<DECanvasToolbarItem>> _itemsByShortcut;
}

- (void)loadToolbarItemsWithCompletion:(void (^)(std::vector<std::vector<id<DECanvasToolbarItem>>> items))block
{
  // Load the default items
  for (NSUInteger i = 0; i < [self.class _numberOfDefaultSections]; i++) {
    _items.push_back([self.class _itemsForDefaultSection:i]);
  }
  [self _prepareTouchbarItems];
  [self _mapItemsByShortcut];
  block(_items);
}

#pragma mark - Default Tools

+ (NSUInteger)_numberOfDefaultSections
{
  return 2;
}

+ (std::vector<id<DECanvasToolbarItem>>)_itemsForDefaultSection:(NSUInteger)section
{
  if (section == 0) {
    // The drawing tools/interaction tools
    return {
      groupToolbarItem(),
      rectangleToolbarItem(),
      ellipseToolbarItem(),
      textToolbarItem(),
      hitAreaToolbarItem(),
    };
  }

  return {};
}

- (std::vector<std::vector<id<DECanvasToolbarItem>>> &)groupedToolbarItems
{
  return _items;
}

- (std::vector<id<DECanvasToolbarItem>> &)touchBarItems
{
  return _touchbarItems;
}

#pragma mark - Helpers

- (void)_prepareTouchbarItems
{
  std::vector<id<DECanvasToolbarItem>> output;
  for (const std::vector<id<DECanvasToolbarItem>> &l : _items) {
    output.insert(output.end(), l.begin(), l.end());
  }
  _touchbarItems = output;
}

- (void)_mapItemsByShortcut
{
  // We can enumerate the touchbarItems here as it's just a flattened version of the grouped items
  for (const auto &item : _touchbarItems) {
    const auto str = diamond::fromNSString(item.shortcut.lowercaseString);
    _itemsByShortcut[str] = item;
  }
}

- (id<DECanvasToolbarItem>)itemForShortcut:(NSString *)shortcut
{
  const auto str = diamond::fromNSString(shortcut.lowercaseString);
  const auto &it = _itemsByShortcut.find(str);
  if (it != _itemsByShortcut.end()) {
    return it->second;
  }
  return nil;
}

- (NSUInteger)touchBarIndexForItem:(id<DECanvasToolbarItem>)item
{
  const auto &it = std::find(_touchbarItems.begin(), _touchbarItems.end(), item);
  if (it != _touchbarItems.end()) {
    return it - _touchbarItems.begin();
  }
  return NSNotFound;
}

- (id<DECanvasToolbarItem>)touchBarItemForIndex:(NSUInteger)index
{
  if (index >= _touchbarItems.size()) {
    return nil;
  }
  return _touchbarItems.at(index);
}

@end
