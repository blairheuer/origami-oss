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
#import <DEDevice/DEDeviceLibrary.h>
#import <EditorRemodel/DEWelcomeWindowItem.h>

@protocol DEWelcomeWindowDelegate <NSObject>

- (void)welcomeWindow:(NSWindow *)window didCreateNewDocumentWithDeviceKey:(NSString *)deviceKey;

- (void)welcomeWindowDidOpenOtherDocument:(NSWindow *)window;

- (void)welcomeWindow:(NSWindow *)window didOpenRecentURL:(NSURL *)URL;

- (void)welcomeWindow:(NSWindow *)window didCreateNewDocumentTemplateWithURL:(NSURL *)URL;

// FALSE, will default to Shared libraries if internal, local libraries if external.
// TRUE, will open local libraries regardless of internal/external.
- (void)welcomeWindowOpenComponentsPreferencesWithLocalLibraries:(BOOL)openLocalLibraries;

- (void)welcomeWindow:(NSWindow *)window didOpenLayerPickerForItem:(DEWelcomeWindowItem *)item;

@end
