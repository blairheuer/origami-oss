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

#import <Utils/DDefines.h>

@class DEVisualLayoutLayer;

NS_ASSUME_NONNULL_BEGIN

@class DEVisualLayoutContainer;

@interface DESmartGroupingWithLayout : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Smart group with layout takes into consideration the layers to be grouped, and figures out the best properties to that group
 so the grouped layers can keep as much as possible their original visual layout.

 @param children the layers to be grouped
 @return a group with layout properties based on how visually placed are its children.
 */
+ (DEVisualLayoutContainer *)smartLayoutGroupingLayers:(NSArray<DEVisualLayoutLayer __kindof *> *)children
                                            parentSize:(CGSize)parentSize;

/**
 For an existing group that wants to enable smart layout.
 This function uses the children of the group and figures out the best properties for that group
 so its children can keep their original visual layout as much as possible

 @param group. A visual layout container with children and that has no layout enabled.
 @return a group with layout properties based on how visually placed are its children.
 */
+ (DEVisualLayoutContainer *)smartLayoutOnGroup:(DEVisualLayoutContainer *)group;

@end

NS_ASSUME_NONNULL_END
