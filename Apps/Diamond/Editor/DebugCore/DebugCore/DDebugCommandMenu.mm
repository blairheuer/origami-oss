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

#import "DDebugCommandMenu.h"

#import <DEReportObjC/DEReportObjC.h>

#import "DDebugConsoleOutput.h"

@implementation DDebugCommandMenuItem
+ (instancetype)menuItemWithLabel:(NSString *)label target:(id)target action:(SEL)action
{
  DDebugCommandMenuItem *item = [[self alloc] init];
  if (!item) {
    return nil;
  }
  item->_label = [label copy];
  item->_target = target;
  item->_action = action;
  return item;
}

@end

@implementation DDebugCommandMenu {
  NSMutableArray<DDebugCommandMenuItem *> *_menuItems;
}

- (instancetype)init
{
  if (!(self = [super init])) {
    return nil;
  }
  _menuItems = [NSMutableArray array];
  return self;
}

- (void)addMenuItem:(DDebugCommandMenuItem *)menuItem
{
  if (!menuItem) {
    DEReportWarning(@"Tried to add a menu item that was nil");
    return;
  }
  [_menuItems addObject:menuItem];
}

- (void)showMenuWithOutput:(id<DDebugConsoleOutput>)output
{
  if (_menuItems.count == 0) {
    [output writeError:@"Tried to show a menu with no items"];
    return;
  }
  // Helper method to pad the index of the items, just to keep consistent spacing
  const NSUInteger maxNumber = [@(_menuItems.count - 1) stringValue].length;
  const auto padString = [&maxNumber](NSString *value) {
    return [value stringByPaddingToLength:maxNumber withString:@" " startingAtIndex:0];
  };
  // Display our items
  for (NSUInteger i = 0; i < _menuItems.count; ++i) {
    [output writeInfoSameLine:@"%@", padString([@(i) stringValue])];
    [output write:@" -> "];
    [output writeCommand:@"%@", _menuItems[i].label];
  }
  // Usually we show the range that can be selected but for only one option showing between 0 and 0 makes no sense
  if (_menuItems.count == 1) {
    [output writeInfo:@"Please enter a selection"];
  } else {
    [output writeInfo:@"Please enter a selection between 0 and %lu", (unsigned long)_menuItems.count - 1];
  }
}

- (BOOL)handleMenuWithInput:(NSString *)input output:(id<DDebugConsoleOutput>)output
{
  // Static formatter to parse the input
  static NSNumberFormatter *formatter = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    formatter = [NSNumberFormatter new];
    formatter.allowsFloats = NO;
  });
  // See if we got valid input or not
  NSNumber *const parsed = [formatter numberFromString:input];
  const NSUInteger value = parsed.unsignedIntegerValue;
  if (!parsed || value > _menuItems.count - 1) {
    // Out of range, try again
    [output writeError:@"Invalid selection"];
    [self showMenuWithOutput:output];
    return NO;
  }
  // Invoke the menu item
  // This is not const because of how we pass it to the invocation later, it can't be const
  DDebugCommandMenuItem *item = _menuItems[value];
  NSMethodSignature *const signature = [item.target methodSignatureForSelector:item.action];
  NSInvocation *const invocation = [NSInvocation invocationWithMethodSignature:signature];
  // Set args if our signature supports them
  if (signature.numberOfArguments >= 3) {
    [invocation setArgument:&item atIndex:2];
  }
  if (signature.numberOfArguments >= 4) {
    [invocation setArgument:&output atIndex:3];
  }
  invocation.selector = item.action;
  [invocation invokeWithTarget:item.target];
  return YES;
}

- (NSUInteger)indexOfMenuItem:(DDebugCommandMenuItem *)menuItem
{
  return [_menuItems indexOfObject:menuItem];
}

@end
