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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 A content-agnostic snapshot of the prompt history stored in a patch's editor
 data. Mirrors the per-content REModel prompt objects (Javascript / shader) so
 the shared prompt editor can read and write prompt history without depending on
 a specific content type. Providers convert to and from this type.
 */
D_FINAL_CLASS
@interface DEPatchPromptState : NSObject

/// The in-progress prompt text that has not yet been submitted.
@property (nonatomic, readonly, copy) NSString *unsubmittedPrompt;
/// The prompt that produced the original generation.
@property (nonatomic, readonly, copy) NSString *originalPrompt;
/// Subsequent edit prompts applied after the original generation.
@property (nonatomic, readonly, copy) NSArray<NSString *> *additionalEdits;
/// A user rating for the last result (0 if unrated).
@property (nonatomic, readonly, assign) NSUInteger lastRating;
/// Whether the code editor was left expanded.
@property (nonatomic, readonly, assign) BOOL codeEditorExpanded;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithUnsubmittedPrompt:(NSString *)unsubmittedPrompt
                           originalPrompt:(NSString *)originalPrompt
                          additionalEdits:(NSArray<NSString *> *)additionalEdits
                               lastRating:(NSUInteger)lastRating
                       codeEditorExpanded:(BOOL)codeEditorExpanded NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
