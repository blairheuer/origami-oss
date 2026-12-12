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

@protocol DEComponentPopoverPortCreator;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 This class manages the menu shown when the "Add Port" action is invoked. It will display a list
 of port creators (see DEComponentPopoverPortCreator)
 */
@interface DEComponentPopoverAddPortMenuController : NSObject

/**
 Shows the add ports menu at the current cursor location

 @param onItemSelected The block to be called when an item is selected. If the menu is cancelled then this block won't be called
 */
+ (void)showAddPortMenuWithItemSelectedCallback:(void (^)(id<DEComponentPopoverPortCreator> creator))onItemSelected
                            addCategoryCallback:
                              (void (^_Nullable)(id<DEComponentPopoverPortCreator> creator))onAddCategoryCalled
                     includeLayerAndLayoutPorts:(BOOL)includeLayerAndLayoutPorts;

+ (void)showCopyOrDeletePortMenuWithPort:(DEPortModel *)port
                    copySelectedCallback:(void (^)(DEPortModel *port))onCopySelected
                          deleteCallback:(void (^)(DEPortModel *port))deleteCallback;

@end

NS_ASSUME_NONNULL_END
