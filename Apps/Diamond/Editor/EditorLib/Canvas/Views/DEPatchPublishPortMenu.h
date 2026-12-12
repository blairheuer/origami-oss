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

#ifndef DE_DEPatchPublishPortMenu_h
#define DE_DEPatchPublishPortMenu_h

#import <Cocoa/Cocoa.h>
#import <Model/DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchInstance;
@class DEPortBindingsState;
@class DETypeInfo;

/**
 Simple model to hold a port ID + component.
 */
@interface DEPatchPublishPortMenuPortComponentPair : NSObject
@property (nonatomic, assign) DEIdentifier portID;
@property (nonatomic, assign) NSUInteger component;

+ (instancetype)pairWithPort:(DEIdentifier)port component:(NSUInteger)component;

@end

/**
 Helper class to build a menu allowing for port/component selection to bind to. This menu will be shown when a connection
 is dragged to a layer in the canvas, so we can determine the port to bound
 */
@interface DEPatchPublishPortMenu : NSObject

/**
 Builds up a new port publishing menu. This menu will group ports by category and add items for each component for vector ports

 @param patch The patch to build the menu from
 @param target The target to handle the action
 @param action The action that will be called when an item is selected. The action will pass the NSMenuItem, which will have a representedObject of type DEPatchPublishPortMenuPortComponentPair
 @param type If set, this will ONLY show ports that are compatible with the type/subtype. If nil we will show all ports
 @param bindingsState This allows us to show already bound ports in a different manner
 @return A new menu that can be presented to select a port for the layer
 */
+ (NSMenu *)portPublishingMenuForPatch:(DEPatchInstance *)patch
                                target:(id)target
                                action:(SEL)action
                     filterPortsByType:(nullable DETypeInfo *)type
                         bindingsState:(DEPortBindingsState *)bindingsState;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DEPatchPublishPortMenu_h
