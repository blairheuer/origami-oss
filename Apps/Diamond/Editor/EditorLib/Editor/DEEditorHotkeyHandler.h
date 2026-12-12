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

@class NSEvent;

@protocol DEEditorHotkeyHandler <NSObject>

// Allows handlers to handle special hotkeys (e.g. Option+D) before the hotkey is parsed as text and handled
- (BOOL)handleSpecialHotkeyWithEvent:(NSEvent *)e;

// If this returns YES then the hotkey has been considered handled.
// If NO is returned then the shortcut router will try the next registered handler.
// If none of the handlers handle the hotkey then an NSBeep() will occur;
- (BOOL)handleHotkey:(NSString *)hotkey withEvent:(NSEvent *)event;

// Allows handlers to detect when special hotkeys are released
- (BOOL)handleReleaseSpecialHotkeyWithEvent:(NSEvent *)e;

@end
