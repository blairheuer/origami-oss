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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DECodeEditorLanguage.h>
#import <ViewUtils/DECodeEditorPlugin.h>
#import <ViewUtils/DECodeEditorTheme.h>

NS_ASSUME_NONNULL_BEGIN

/**
 This class can be used to edit code languages with syntax highlighting.
 */
@interface DECodeEditorView : NSTextView
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLanguage:(DECodeEditorLanguage)language theme:(id<DECodeEditorTheme>)theme;

- (instancetype)initWithLanguageService:(id<DECodeEditorLanguageService>)languageService
                                  theme:(id<DECodeEditorTheme>)theme NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithFrame:(CGRect)frame textContainer:(nullable NSTextContainer *)textContainer NS_UNAVAILABLE;
D_INIT_WITH_CODER_UNAVAILABLE

/**
 Call this to configure the plugins for this code editor instance. Plugins can provide additional behavior to the code editor.
 See `ViewUtils/CodeEditor/Plugins` for available options to instantiate here.
 */
- (void)configurePlugins:(NSArray<id<DECodeEditorPlugin>> *)plugins;

@end

NS_ASSUME_NONNULL_END
