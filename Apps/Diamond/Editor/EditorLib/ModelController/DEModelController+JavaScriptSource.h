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

#import <EditorLib/DEModelController.h>

@class DEJavaScriptSourceChange;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEResourceInfo;

NS_ASSUME_NONNULL_BEGIN

/// A JavaScript patch's script: the file its first input refers to. Several patches can share one script file (duplicates
/// do), and changing it changes all of them, as the in-app script editor does.
@interface DEModelController (JavaScriptSource)

/// The script of a JavaScript patch, or nil when it has none.
- (nullable NSString *)javaScriptSourceOfPatch:(DEPatchInstance *)patch;

/// Each JavaScript patch in the root and document components that uses the same script file as `patch`, `patch` included.
- (void)enumerateJavaScriptPatchesSharingScriptOfPatch:(DEPatchInstance *)patch
                                                 block:(void(NS_NOESCAPE ^)(DEPatchContainer *container,
                                                                            DEPatchInstance *instance))block;

/// A new script resource holding `source`, written to its own file so undo keeps earlier scripts. It reaches the document's
/// resources and the engine when an insertion model that lists it in `resources` is inserted.
- (nullable DEResourceInfo *)scriptResourceWithSource:(NSString *)source;

/// The change that gives `patch`, and every JavaScript patch sharing its script, a new script file with `source`, taking the
/// ports it defines and keeping each patch's selected type. The new file goes to the engine in the same change, so the
/// change is synchronous and one undo step. A script that does not define a patch gives the error instead.
- (DEJavaScriptSourceChange *)changeSettingJavaScriptSource:(NSString *)source ofPatch:(DEPatchInstance *)patch;

@end

NS_ASSUME_NONNULL_END
