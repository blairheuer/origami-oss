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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Allows for custom search implementations to be used for
 DEMenuSearchManager
 */
@protocol DEMenuSearchHandler <NSObject>

// Main filtering method to perform the actual search.
// Note. If you're elevating submenu items to the top level here
// you need to use -copy on the menu item, otherwise it will exist
// in multiple menus at once and that throws an exception
- (NSArray<NSMenuItem *> *)filterItems:(NSArray<NSMenuItem *> *)items withSearch:(NSString *)search;

@end

NS_ASSUME_NONNULL_END
