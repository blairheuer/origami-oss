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

#import <AIGenerationCore/DECopilotRequestProvider.h>
#import <AIGenerationCore/DESystemPromptLibrary.h>
#import <AIGenerationProviderLib/DEAIGenerationRequestTarget.h>
#import <EditorLib/DEAIGenerationSettings.h>
#import <EditorLib/DEShaderPatchRequestManager.h>
#import <Model/DEPatchModel.h>
#import <Utils/NSOperationQueue+DAdditions.h>

#import "DEJavascriptAIGenerationRequestProviderFactory.h"

#pragma mark - DEShaderPatchRequestResult

@implementation DEShaderPatchRequestResult

- (instancetype)initWithPrompt:(NSString *)prompt
                  resultSource:(nullable NSString *)resultSource
                         title:(nullable NSString *)title
                         error:(nullable NSError *)error
                 requestTarget:(nullable DEAIGenerationRequestTarget *)requestTarget
                        edited:(BOOL)edited
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _prompt = [prompt copy];
  _resultSource = [resultSource copy];
  _title = [title copy];
  _error = error;
  _requestTarget = requestTarget;
  _edited = edited;
  return self;
}

@end

#pragma mark - DEShaderPatchRequestManager

@implementation DEShaderPatchRequestManager {
  NSOperationQueue *_requestQueue;
  // Keyed by @(DEIdentifier) — stores pending results that haven't been consumed yet
  NSMutableDictionary<NSNumber *, DEShaderPatchRequestResult *> *_pendingResults;
  // Keyed by @(DEIdentifier) — stores active completion callbacks
  NSMutableDictionary<NSNumber *, DEShaderPatchRequestCompletionBlock> *_completionBlocks;
  // Keyed by @(DEIdentifier) — tracks in-flight operation count
  NSMutableSet<NSNumber *> *_activeRequestIdentifiers;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _requestQueue = [NSOperationQueue new];
  _requestQueue.name = @"ComponentInfoLib.DEShaderPatchRequestManager.shaderRequests";
  _pendingResults = [NSMutableDictionary new];
  _completionBlocks = [NSMutableDictionary new];
  _activeRequestIdentifiers = [NSMutableSet new];
  return self;
}

#pragma mark - Private Helpers

- (NSNumber *)_keyForPatchInstance:(DEPatchInstance *)instance
{
  return @(instance.identifier);
}

#pragma mark - Request Submission

- (void)submitRequestForPatchInstance:(DEPatchInstance *)instance
                               prompt:(NSString *)prompt
                           completion:(nullable DEShaderPatchRequestCompletionBlock)completion
{
  if ([prompt stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length == 0) {
    return;
  }

  NSNumber *const key = [self _keyForPatchInstance:instance];

  // Cancel any existing request for this patch
  [self cancelRequestForPatchInstance:instance];

  // Store the completion block
  if (completion) {
    _completionBlocks[key] = [completion copy];
  }

  NSError *requestProviderError = nil;
  DEAIGenerationRequestTarget *const requestTarget = [DEAIGenerationSettings sharedSettings].selectedRequestTarget;
  id<DECopilotRequestProvider> const requestProvider =
    [DEJavascriptAIGenerationRequestProviderFactory requestProviderForTarget:requestTarget error:&requestProviderError];
  if (!requestProvider) {
    [self _deliverImmediateResultForKey:key
                                 prompt:prompt
                           resultSource:nil
                                  title:nil
                                  error:requestProviderError
                          requestTarget:requestTarget
                                 edited:NO];
    return;
  }

  // Mark as active
  [_activeRequestIdentifiers addObject:key];

  [_delegate shaderPatchRequestManager:self didBeginRequestForPatchIdentifier:key.unsignedIntegerValue];

  auto __weak weakSelf = self;
  NSNumber *const capturedKey = key;
  NSString *const systemPrompt = [[DESystemPromptLibrary sharedShaderLibrary] selectedPromptContents];

  NSOperation *const request =
    [requestProvider patchGenerationOperationWithPrompt:prompt
                                           systemPrompt:systemPrompt
                                               callback:^(NSString *resultSource, NSString *title, NSError *error) {
                                                 dispatch_async(dispatch_get_main_queue(), ^{
                                                   [weakSelf _handleCompletionForKey:capturedKey
                                                                              prompt:prompt
                                                                        resultSource:resultSource
                                                                               title:title
                                                                               error:error
                                                                       requestTarget:requestTarget
                                                                              edited:NO];
                                                 });
                                               }];
  DScheduleOperations({request}, {.queue = _requestQueue});
}

- (void)submitEditRequestForPatchInstance:(DEPatchInstance *)instance
                               editPrompt:(NSString *)editPrompt
                            currentSource:(NSString *)currentSource
                               completion:(nullable DEShaderPatchRequestCompletionBlock)completion
{
  if ([editPrompt stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length == 0) {
    return;
  }

  NSNumber *const key = [self _keyForPatchInstance:instance];

  // Cancel any existing request for this patch
  [self cancelRequestForPatchInstance:instance];

  // Store the completion block
  if (completion) {
    _completionBlocks[key] = [completion copy];
  }

  NSError *requestProviderError = nil;
  DEAIGenerationRequestTarget *const requestTarget = [DEAIGenerationSettings sharedSettings].selectedRequestTarget;
  id<DECopilotRequestProvider> const requestProvider =
    [DEJavascriptAIGenerationRequestProviderFactory requestProviderForTarget:requestTarget error:&requestProviderError];
  if (!requestProvider) {
    [self _deliverImmediateResultForKey:key
                                 prompt:editPrompt
                           resultSource:nil
                                  title:nil
                                  error:requestProviderError
                          requestTarget:requestTarget
                                 edited:YES];
    return;
  }

  // Mark as active
  [_activeRequestIdentifiers addObject:key];

  [_delegate shaderPatchRequestManager:self didBeginRequestForPatchIdentifier:key.unsignedIntegerValue];

  auto __weak weakSelf = self;
  NSNumber *const capturedKey = key;
  NSString *const systemPrompt = [[DESystemPromptLibrary sharedShaderLibrary] selectedPromptContents];

  NSOperation *const request =
    [requestProvider patchEditOperationWithEditPrompt:editPrompt
                                            currentJS:currentSource
                                         systemPrompt:systemPrompt
                                             callback:^(NSString *resultSource, NSString *title, NSError *error) {
                                               dispatch_async(dispatch_get_main_queue(), ^{
                                                 [weakSelf _handleCompletionForKey:capturedKey
                                                                            prompt:editPrompt
                                                                      resultSource:resultSource
                                                                             title:title
                                                                             error:error
                                                                     requestTarget:requestTarget
                                                                            edited:YES];
                                               });
                                             }];
  DScheduleOperations({request}, {.queue = _requestQueue});
}

#pragma mark - Result Management

- (nullable DEShaderPatchRequestResult *)consumeResultForPatchInstance:(DEPatchInstance *)instance
{
  NSNumber *const key = [self _keyForPatchInstance:instance];
  DEShaderPatchRequestResult *const result = _pendingResults[key];
  if (result) {
    [_pendingResults removeObjectForKey:key];
  }
  return result;
}

- (BOOL)hasActiveRequestForPatchInstance:(DEPatchInstance *)instance
{
  NSNumber *const key = [self _keyForPatchInstance:instance];
  return [_activeRequestIdentifiers containsObject:key];
}

#pragma mark - Cancellation

- (void)cancelRequestForPatchInstance:(DEPatchInstance *)instance
{
  NSNumber *const key = [self _keyForPatchInstance:instance];
  const BOOL wasActive = [_activeRequestIdentifiers containsObject:key];
  [_activeRequestIdentifiers removeObject:key];
  [_pendingResults removeObjectForKey:key];
  [_completionBlocks removeObjectForKey:key];
  if (wasActive) {
    [_delegate shaderPatchRequestManager:self didEndRequestForPatchIdentifier:key.unsignedIntegerValue];
  }
  // Note: We cancel all operations since NSOperationQueue doesn't support
  // per-key cancellation. This is acceptable since we typically have one
  // request at a time. If this becomes an issue, we can track operations
  // individually by key.
  [_requestQueue cancelAllOperations];
}

- (void)cancelAllRequests
{
  [_requestQueue cancelAllOperations];
  for (NSNumber *key in [_activeRequestIdentifiers copy]) {
    [_delegate shaderPatchRequestManager:self didEndRequestForPatchIdentifier:key.unsignedIntegerValue];
  }
  [_activeRequestIdentifiers removeAllObjects];
  [_pendingResults removeAllObjects];
  [_completionBlocks removeAllObjects];
}

#pragma mark - Observation

- (void)observeRequestForPatchInstance:(DEPatchInstance *)instance
                            completion:(DEShaderPatchRequestCompletionBlock)completion
{
  NSNumber *const key = [self _keyForPatchInstance:instance];
  _completionBlocks[key] = [completion copy];
}

- (void)removeObserverForPatchInstance:(DEPatchInstance *)instance
{
  NSNumber *const key = [self _keyForPatchInstance:instance];
  [_completionBlocks removeObjectForKey:key];
}

#pragma mark - Private

- (void)_deliverImmediateResultForKey:(NSNumber *)key
                               prompt:(NSString *)prompt
                         resultSource:(nullable NSString *)resultSource
                                title:(nullable NSString *)title
                                error:(nullable NSError *)error
                        requestTarget:(nullable DEAIGenerationRequestTarget *)requestTarget
                               edited:(BOOL)edited
{
  DEShaderPatchRequestResult *const result = [[DEShaderPatchRequestResult alloc] initWithPrompt:prompt
                                                                                   resultSource:resultSource
                                                                                          title:title
                                                                                          error:error
                                                                                  requestTarget:requestTarget
                                                                                         edited:edited];

  DEShaderPatchRequestCompletionBlock const completion = _completionBlocks[key];
  if (completion) {
    [_completionBlocks removeObjectForKey:key];
    completion(result);
    return;
  }

  _pendingResults[key] = result;
  if (_backgroundResultHandler) {
    _backgroundResultHandler(key.unsignedIntegerValue, result);
  }
}

- (void)_handleCompletionForKey:(NSNumber *)key
                         prompt:(NSString *)prompt
                   resultSource:(nullable NSString *)resultSource
                          title:(nullable NSString *)title
                          error:(nullable NSError *)error
                  requestTarget:(nullable DEAIGenerationRequestTarget *)requestTarget
                         edited:(BOOL)edited
{
  // Only process if this request is still active (hasn't been cancelled)
  if (![_activeRequestIdentifiers containsObject:key]) {
    return;
  }

  [_activeRequestIdentifiers removeObject:key];

  [_delegate shaderPatchRequestManager:self didEndRequestForPatchIdentifier:key.unsignedIntegerValue];

  DEShaderPatchRequestResult *const result = [[DEShaderPatchRequestResult alloc] initWithPrompt:prompt
                                                                                   resultSource:resultSource
                                                                                          title:title
                                                                                          error:error
                                                                                  requestTarget:requestTarget
                                                                                         edited:edited];

  // If there's an active observer, deliver immediately
  DEShaderPatchRequestCompletionBlock const completion = _completionBlocks[key];
  if (completion) {
    [_completionBlocks removeObjectForKey:key];
    completion(result);
  } else {
    // No observer — store result for later retrieval
    _pendingResults[key] = result;
    // Also notify the background handler so the result can be applied to the patch model
    if (_backgroundResultHandler) {
      _backgroundResultHandler(key.unsignedIntegerValue, result);
    }
  }
}

@end
