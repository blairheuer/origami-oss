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

#import "DEEditorShortcutRouter.h"

#import <objc/runtime.h>

@implementation DEEditorShortcutRouter {
  NSHashTable<id<DEEditorHotkeyHandler>> *_hotkeyHandlers;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _isHoldingShortcutKey = NO;
  _hotkeyHandlers = [NSHashTable weakObjectsHashTable];

  return self;
}

#pragma mark - Hotkeys

- (void)addHandlerForHotkeys:(id<DEEditorHotkeyHandler>)handler
{
  [_hotkeyHandlers addObject:handler];
}

#pragma mark - NSResponder

- (BOOL)handleSpecialHotkeysWithEvent:(NSEvent *)event
{
  _isHoldingShortcutKey = YES;
  for (id<DEEditorHotkeyHandler> handler in _hotkeyHandlers) {
    // If we get YES back then this hotkey has been handled
    if ([handler handleSpecialHotkeyWithEvent:event]) {
      return YES;
    }
  }

  // Not handled so try to interpret as a normal keyboard shortcut
  return NO;
}

- (void)handleHotkey:(NSString *)hotkey event:(NSEvent *)event
{
  NSString *text = hotkey;
  if (text.length > 0) {
    // Only trim white space characters when the hotkey is not empty text. For some reason when you
    // press Option + I, Option + E, and option + U, the hotkey value is empty. So we should not treat
    // these the same as hotkeys that are full of spaces
    text = [hotkey stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) {
      // the hotkey was just full of spaces then we should not proccess it and not make it excessively
      // beep when you press the space bar
      return;
    }
  }

  for (id<DEEditorHotkeyHandler> handler in _hotkeyHandlers) {
    // If we get YES back then this hotkey has been handled
    if ([handler handleHotkey:text withEvent:event]) {
      return;
    }
  }

  // Simulate the responder not found behavior of macOS
  NSBeep();
}

- (BOOL)handleReleaseSpecialHotKeysWithEvent:(NSEvent *)event
{
  _isHoldingShortcutKey = NO;

  NSArray<id<DEEditorHotkeyHandler>> *handlers = _hotkeyHandlers.allObjects;
  for (id<DEEditorHotkeyHandler> handler in handlers) {
    // If we get YES back then this hotkey has been handled
    if ([handler handleReleaseSpecialHotkeyWithEvent:event]) {
      return YES;
    }
  }

  // Not handled so try to interpret as a normal keyboard shortcut
  return NO;
}

@end
