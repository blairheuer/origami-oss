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

#import <vector>

#import <Cocoa/Cocoa.h>
#import <EditorLib/DEEditorHotkeyHandler.h>
#import <EditorLib/DEEditorMenuShortcut.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/DEEditorDefines.h>

@interface DEEditorShortcutRouter : NSObject
@property (nonatomic, readonly) BOOL isHoldingShortcutKey;

#pragma mark - Hotkeys

// Surfaces that want to handle hotkeys should register themselves with this method
- (void)addHandlerForHotkeys:(id<DEEditorHotkeyHandler>)handler;

- (BOOL)handleSpecialHotkeysWithEvent:(NSEvent *)event;

- (void)handleHotkey:(NSString *)hotkey event:(NSEvent *)event;

- (BOOL)handleReleaseSpecialHotKeysWithEvent:(NSEvent *)event;

@end
