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

@protocol DDebugConsoleOutput;

NS_ASSUME_NONNULL_BEGIN

/**
 Simple object to represent a menu item, which can invoke an action on a target when selected.
 The action can potentially take 2 arguments, the Menu Item instance and an instance of the console output.
 The following are all valid handlers:
   -(void)handleMenuAction
   -(void)handleMenuAction:(DDebugCommandMenuItem *)item
   -(void)handleMenuAction:(DDebugCommandMenuItem *)item output:(id<DDebugConsoleOutput>)output
 */
@interface DDebugCommandMenuItem : NSObject
@property (nonatomic, strong) id target;
@property (nonatomic, assign) SEL action;
@property (nonatomic, copy) NSString *label;

/**
 Helper initializer to create a menu item. Could be nil if the system fails to allocate the object
 */
+ (nullable instancetype)menuItemWithLabel:(NSString *)label target:(id)target action:(SEL)action;
@end

/**
 Helper class to show a list of options and handle the text input response
 */
@interface DDebugCommandMenu : NSObject

/**
 This adds an item to the menu. This item can be nil so that you can simply use the +menuItemWithLabel initializer above.
 If the item happens to be nil it will not be shown in the menu
 */
- (void)addMenuItem:(DDebugCommandMenuItem *_Nullable)menuItem;

/**
 Use this to show the menu in the debug console. After showing the menu you should
 return DDebugCommandActionWaitForTextInput and then when the text input callback is invoked you must call
 the method below to process the menu
 */
- (void)showMenuWithOutput:(id<DDebugConsoleOutput>)output;

/**
 Tries to see if a valid menu item index was specified. If it was then this method will return YES and invoke the menu item action.
 If the selection is invalid then this will return NO. In this case an error message will be displayed and the menu will be re-shown automatically.
 When this returns NO you should just return DDebugCommandActionWaitForTextInput so the menu can be used again
 */
- (BOOL)handleMenuWithInput:(NSString *)input output:(id<DDebugConsoleOutput>)output;

/**
 This can be used to get the index of a menu item. Generally you will call this in a menu handler action so that you can
 perform logic based on the selected index. If the menu item doesn't exist in this menu then this will return \c NSNotFound
 */
- (NSUInteger)indexOfMenuItem:(DDebugCommandMenuItem *)menuItem;

@end

NS_ASSUME_NONNULL_END
