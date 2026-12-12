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

#import <DesktopUIUtils/DEWindowControllerBase.h>
#import <Utils/DDefines.h>

@class DEPreferenceCategory;

/// Window controller for the main application settings window.
@interface DESettingsWindowController : DEWindowControllerBase

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithEditablePreferences:(NSDictionary<NSString *, DEPreferenceCategory *> *)editablePreferences
  NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE
- (instancetype)initWithWindow:(NSWindow *)window NS_UNAVAILABLE;

/// Selects the preference tab with the given title.
- (void)selectWithTitle:(NSString *)title;

// Selects the AI tab.
- (void)openAISettings;

// Selects the Component's tab, and the local libraries sub-tab
- (void)openLocalLibraries;

@end
