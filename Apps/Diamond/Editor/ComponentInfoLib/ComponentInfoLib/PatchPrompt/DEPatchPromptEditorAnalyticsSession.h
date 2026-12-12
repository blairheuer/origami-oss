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

#import <ComponentInfoLib/DEPatchPromptState.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEPatchPromptEditorState) {
  /// The editor has no previous LLM response
  DEPatchPromptEditorStateNew,
  /// The editor has an existing prompt and will open in edit mode
  DEPatchPromptEditorStateEdit,
};

typedef NS_ENUM(NSUInteger, DEPatchPromptEditorRequestType) {
  /// This request is making a new patch
  DEPatchPromptEditorRequestTypeNew,
  /// This request is editing after an initial prompt was used
  DEPatchPromptEditorRequestTypeEdit,
  /// This request is one that's already completed we're just doing it again (can be useful for variations)
  DEPatchPromptEditorRequestTypeRefresh,
};

@interface DEPatchPromptEditorAnalyticsSession : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentIdentifier:(NSString *)documentIdentifier
                        previousDocumentId:(nullable NSString *)previousDocumentId
                            pixelcloudCode:(nullable NSString *)pixelcloudCode
                           patchIdentifier:(DEIdentifier)patchIdentifier NS_DESIGNATED_INITIALIZER;

#pragma mark - Logging Events

- (void)logEditorOpened:(DEPatchPromptEditorState)state currentPrompt:(nullable DEPatchPromptState *)currentPrompt;
- (void)logEditorClosed:(DEPatchPromptEditorState)state currentPrompt:(nullable DEPatchPromptState *)currentPrompt;

- (void)logCodeEditorExpanded:(BOOL)expanded;

- (void)logRequestCancelled:(DEPatchPromptEditorRequestType)type;

// Since these events are called before we mutate our prompt editor data object
// we pass both the old object AND the new prompt. We know the context from
// the event so we can log all the information.
- (void)logRequestedPrompt:(NSString *)prompt;
- (void)logRequestedPromptEdit:(NSString *)promptEdit existingPrompt:(nullable DEPatchPromptState *)existing;
- (void)logRequestedRefresh:(nullable DEPatchPromptState *)existing;

- (void)logRequestedFinishedWithPrompt:(nullable DEPatchPromptState *)prompt
                          codeResponse:(nullable NSString *)jsResponse
                                 error:(nullable NSString *)error
                           requestType:(DEPatchPromptEditorRequestType)type;

@end

NS_ASSUME_NONNULL_END
