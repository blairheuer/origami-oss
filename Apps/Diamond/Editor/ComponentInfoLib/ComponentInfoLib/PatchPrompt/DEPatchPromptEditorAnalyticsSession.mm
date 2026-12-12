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

#import "DEPatchPromptEditorAnalyticsSession.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>

@implementation DEPatchPromptEditorAnalyticsSession {
  NSString *_documentId;
  NSString *_previousDocumentId;
  NSString *_pxCode;
  DEIdentifier _patchIdentifier;
}

- (instancetype)initWithDocumentIdentifier:(NSString *)documentIdentifier
                        previousDocumentId:(nullable NSString *)previousDocumentId
                            pixelcloudCode:(nullable NSString *)pixelcloudCode
                           patchIdentifier:(DEIdentifier)patchIdentifier
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _documentId = documentIdentifier;
  _previousDocumentId = previousDocumentId;
  _pxCode = pixelcloudCode;
  _patchIdentifier = patchIdentifier;
  return self;
}

#pragma mark - Type Helpers

NS_INLINE NSString *DEPatchPromptEditorStateToString(DEPatchPromptEditorState state)
{
  switch (state) {
    case DEPatchPromptEditorStateNew:
      return @"new";
    case DEPatchPromptEditorStateEdit:
      return @"edit";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchPromptEditorState, state);
  }
}

NS_INLINE NSString *DEPatchPromptEditorRequestTypeToString(DEPatchPromptEditorRequestType type)
{
  switch (type) {
    case DEPatchPromptEditorRequestTypeNew:
      return @"new";
    case DEPatchPromptEditorRequestTypeEdit:
      return @"edit";
    case DEPatchPromptEditorRequestTypeRefresh:
      return @"refresh";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchPromptEditorRequestType, type);
  }
}

#pragma mark - Events

- (void)logEditorOpened:(DEPatchPromptEditorState)state currentPrompt:(nullable DEPatchPromptState *)currentPrompt
{
  [[DEFalcoAnalytics sharedAnalytics] logJSEditorOpened:_documentId
                                     previousDocumentId:_previousDocumentId
                                         pixelcloudCode:_pxCode
                                        patchIdentifier:_patchIdentifier
                                                  state:DEPatchPromptEditorStateToString(state)
                                         originalPrompt:currentPrompt.originalPrompt
                                            promptEdits:currentPrompt.additionalEdits];
}

- (void)logEditorClosed:(DEPatchPromptEditorState)state currentPrompt:(nullable DEPatchPromptState *)currentPrompt
{
  [[DEFalcoAnalytics sharedAnalytics] logJSEditorClosed:_documentId
                                     previousDocumentId:_previousDocumentId
                                         pixelcloudCode:_pxCode
                                        patchIdentifier:_patchIdentifier
                                                  state:DEPatchPromptEditorStateToString(state)
                                         originalPrompt:currentPrompt.originalPrompt
                                            promptEdits:currentPrompt.additionalEdits];
}

- (void)logCodeEditorExpanded:(BOOL)expanded
{
  if (expanded) {
    [[DEFalcoAnalytics sharedAnalytics] logJSCodeEditorExpanded:_documentId
                                             previousDocumentId:_previousDocumentId
                                                 pixelcloudCode:_pxCode
                                                patchIdentifier:_patchIdentifier];
  } else {
    [[DEFalcoAnalytics sharedAnalytics] logJSCodeEditorCollapsed:_documentId
                                              previousDocumentId:_previousDocumentId
                                                  pixelcloudCode:_pxCode
                                                 patchIdentifier:_patchIdentifier];
  }
}

- (void)logRequestCancelled:(DEPatchPromptEditorRequestType)type
{
  [[DEFalcoAnalytics sharedAnalytics] logJSCodeEditorRequestCancelled:_documentId
                                                   previousDocumentId:_previousDocumentId
                                                       pixelcloudCode:_pxCode
                                                          requestType:DEPatchPromptEditorRequestTypeToString(type)
                                                      patchIdentifier:_patchIdentifier];
}

- (void)logRequestedPrompt:(NSString *)prompt
{
  [[DEFalcoAnalytics sharedAnalytics] logJSCodeEditorRequestPrompt:_documentId
                                                previousDocumentId:_previousDocumentId
                                                    pixelcloudCode:_pxCode
                                                   patchIdentifier:_patchIdentifier
                                                    originalPrompt:prompt
                                                       promptEdits:@[]];
}

- (void)logRequestedPromptEdit:(NSString *)promptEdit existingPrompt:(nullable DEPatchPromptState *)existing
{
  [[DEFalcoAnalytics sharedAnalytics]
    logJSCodeEditorRequestPromptEdit:_documentId
                  previousDocumentId:_previousDocumentId
                      pixelcloudCode:_pxCode
                     patchIdentifier:_patchIdentifier
                      originalPrompt:existing.originalPrompt
                         promptEdits:[existing.additionalEdits ?: @[] arrayByAddingObject:promptEdit]];
}

- (void)logRequestedRefresh:(nullable DEPatchPromptState *)existing
{
  [[DEFalcoAnalytics sharedAnalytics] logJSCodeEditorRequestPromptRefresh:_documentId
                                                       previousDocumentId:_previousDocumentId
                                                           pixelcloudCode:_pxCode
                                                          patchIdentifier:_patchIdentifier
                                                           originalPrompt:existing.originalPrompt
                                                              promptEdits:existing.additionalEdits];
}

- (void)logRequestedFinishedWithPrompt:(nullable DEPatchPromptState *)prompt
                          codeResponse:(nullable NSString *)jsResponse
                                 error:(nullable NSString *)error
                           requestType:(DEPatchPromptEditorRequestType)type
{
  [[DEFalcoAnalytics sharedAnalytics] logJSCodeEditorRequestFinished:_documentId
                                                  previousDocumentId:_previousDocumentId
                                                      pixelcloudCode:_pxCode
                                                     patchIdentifier:_patchIdentifier
                                                      originalPrompt:prompt.originalPrompt
                                                         promptEdits:prompt.additionalEdits
                                                        codeResponse:jsResponse
                                                       responseError:error
                                                         requestType:DEPatchPromptEditorRequestTypeToString(type)];
}

@end
