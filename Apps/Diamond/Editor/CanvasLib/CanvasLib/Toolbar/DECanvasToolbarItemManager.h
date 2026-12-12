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

#ifndef DE_DECanvasToolbarItemManager_h
#define DE_DECanvasToolbarItemManager_h

#import <vector>

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DECanvasToolbarItem;

/**
 Handles providing toolbar items, including loading those from plugins and providing
 info about the items.
 */
@interface DECanvasToolbarItemManager : NSObject

/**
 This should be called to prepare the builtin toolbar items as well as loading any from plugins

 @param block A block that will be called when the tools are ready.
 */
- (void)loadToolbarItemsWithCompletion:(void (^)(std::vector<std::vector<id<DECanvasToolbarItem>>> items))block;

/**
 Returns a vector of groups of items. There will be space between the groups so this can be used to group
 logic and items together
 */
@property (nonatomic, readonly) std::vector<std::vector<id<DECanvasToolbarItem>>> &groupedToolbarItems;

/**
 This returns a flattened list of items that should be used to populate the touch bar
 */
@property (nonatomic, readonly) std::vector<id<DECanvasToolbarItem>> &touchBarItems;

/**
 This can be used to lookup a toolbar item based on the shortcut key.
 If no matching item is found this will return nil

 @param shortcut The shortcut key to check for (e.g. 's')
 @return Either a valid tool or nil
 */
- (nullable __kindof id<DECanvasToolbarItem>)itemForShortcut:(NSString *)shortcut;

/**
 This returns the flattened index of the specified item

 @param item The item to find the index of
 @return A valid index (or NSNotFound if the item does not exist)
 */
- (NSUInteger)touchBarIndexForItem:(id<DECanvasToolbarItem>)item;

/**
 This can be used to lookup a touchbar item based on the index

 @param index The index of the item to find
 @return Either a valid tool or nil
 */
- (nullable __kindof id<DECanvasToolbarItem>)touchBarItemForIndex:(NSUInteger)index;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasToolbarItemManager_h
