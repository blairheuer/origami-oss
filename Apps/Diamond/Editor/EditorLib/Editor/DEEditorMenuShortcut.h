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

#import <Cocoa/Cocoa.h>
#import <EditorUtils/DEEditorDefines.h>

typedef BOOL (^DEValidateMenuItemBlock)(id target, NSMenuItem *item);

// Model for registered menu shortcut handlers. Won't retain target!
@interface DEEditorMenuShortcut : NSObject

+ (instancetype)shortcutWithSelector:(SEL)selector target:(id)target enabled:(DEValidateMenuItemBlock)enabled;
+ (instancetype)shortcutWithSelector:(SEL)selector
                              target:(id)target
                           responder:(DEEditorResponder)responder
                             enabled:(DEValidateMenuItemBlock)enabled;

- (BOOL)validateMenuItemShortcutWithItem:(NSMenuItem *)item;

@property (nonatomic, readonly, assign) BOOL hasSpecificResponder;

@property (nonatomic, readonly, assign) DEEditorResponder responder;

@property (nonatomic, readonly, weak) id target;

@property (nonatomic, readonly, assign) SEL selector;

@property (nonatomic, readonly, copy) DEValidateMenuItemBlock validationBlock;

@end
