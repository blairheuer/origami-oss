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

#import <ComponentInfoLib/DEPatchInfoContentController.h>
#import <DYDesktop/DYViewController.h>
#import <Utils/DDefines.h>

@class DEPatchInstance;
@class DEPatchLibraryInfo;
@protocol DEPatchPromptEditorContentProvider;

NS_ASSUME_NONNULL_BEGIN

/**
 A patch editor with an interface for using LLMs to generate patch source. The
 editor UI and flow are content-agnostic; the per-content-type behavior (where
 source lives, which request manager and system prompt to use, etc.) is supplied
 by an injected content provider. Used for both Javascript patches and the shader
 layer.
 */
@interface DEPatchPromptEditorViewController : DYViewController <DEPatchInfoContentController>
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithPatchInstance:(DEPatchInstance *)instance
                      contentProvider:(id<DEPatchPromptEditorContentProvider>)contentProvider
                             editable:(BOOL)editable NS_DESIGNATED_INITIALIZER;

/// Convenience initializer for a Javascript patch.
- (instancetype)initWithJavaScriptPatchInstance:(DEPatchInstance *)instance
                                    libraryInfo:(DEPatchLibraryInfo *)libraryInfo
                                  openJSConsole:(void (^)(void))openJSConsole
                                       editable:(BOOL)editable;

@end

NS_ASSUME_NONNULL_END
