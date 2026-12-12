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

#import <Model/DEIdentifier.h>
#import <Utils/DDEfines.h>

@class DEAIGenerationRequestTarget;
@class DEShaderPatchRequestManager;
@class DEPatchInstance;

NS_ASSUME_NONNULL_BEGIN

/// Delegate protocol for receiving shader AI request lifecycle events.
/// All methods are called on the main thread.
@protocol DEShaderPatchRequestManagerDelegate <NSObject>

- (void)shaderPatchRequestManager:(DEShaderPatchRequestManager *)manager
  didBeginRequestForPatchIdentifier:(DEIdentifier)patchIdentifier;

- (void)shaderPatchRequestManager:(DEShaderPatchRequestManager *)manager
  didEndRequestForPatchIdentifier:(DEIdentifier)patchIdentifier;

@end

/**
 Result object returned when a background shader AI request completes.
 Stores the prompt, generated shader source, error state, and whether it was an edit.
 */
D_FINAL_CLASS
@interface DEShaderPatchRequestResult : NSObject

@property (nonatomic, readonly, copy) NSString *prompt;
@property (nullable, nonatomic, readonly, copy) NSString *resultSource;
@property (nullable, nonatomic, readonly, strong) NSError *error;
@property (nonatomic, readonly, assign) BOOL edited;
@property (nullable, nonatomic, readonly, copy) NSString *title;
@property (nullable, nonatomic, readonly, strong) DEAIGenerationRequestTarget *requestTarget;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPrompt:(NSString *)prompt
                  resultSource:(nullable NSString *)resultSource
                         title:(nullable NSString *)title
                         error:(nullable NSError *)error
                 requestTarget:(nullable DEAIGenerationRequestTarget *)requestTarget
                        edited:(BOOL)edited NS_DESIGNATED_INITIALIZER;

@end

/**
 Callback block invoked when a request completes for a given patch.
 Called on the main thread.
 */
typedef void (^DEShaderPatchRequestCompletionBlock)(DEShaderPatchRequestResult *result);

/**
 Block called when a request completes with no active observer (i.e. the popover
 is closed). Called on the main thread. The patchIdentifier can be used to look up
 the patch instance from the current graph. The result is also stored in
 pendingResults for the popover to consume on next open.
 */
typedef void (^DEShaderPatchRequestBackgroundHandler)(DEIdentifier patchIdentifier, DEShaderPatchRequestResult *result);

/**
 Manages shader AI request lifecycle independently of the popover.
 Owned by DEEditorViewController so requests persist across popover
 open/close cycles. Supports one active request per patch at a time.
 */
@interface DEShaderPatchRequestManager : NSObject

- (instancetype)init NS_DESIGNATED_INITIALIZER;
+ (instancetype)new NS_UNAVAILABLE;

/// Delegate notified when shader AI requests begin and end for a patch.
@property (nullable, nonatomic, weak) id<DEShaderPatchRequestManagerDelegate> delegate;

/**
 Called when a request completes and no observer is registered.
 Use this to apply the result to the patch model in the background.
 */
@property (nullable, nonatomic, copy) DEShaderPatchRequestBackgroundHandler backgroundResultHandler;

#pragma mark - Request Submission

/**
 Submit a new shader generation request for the given patch.
 Cancels any existing in-flight request for the same patch.
 */
- (void)submitRequestForPatchInstance:(DEPatchInstance *)instance
                               prompt:(NSString *)prompt
                           completion:(nullable DEShaderPatchRequestCompletionBlock)completion;

/**
 Submit an edit request for the given patch.
 Cancels any existing in-flight request for the same patch.
 */
- (void)submitEditRequestForPatchInstance:(DEPatchInstance *)instance
                               editPrompt:(NSString *)editPrompt
                            currentSource:(NSString *)currentSource
                               completion:(nullable DEShaderPatchRequestCompletionBlock)completion;

#pragma mark - Result Management

/**
 Returns and removes a pending result for the given patch, if one exists.
 Returns nil if no result is available (request still in-flight or no request made).
 */
- (nullable DEShaderPatchRequestResult *)consumeResultForPatchInstance:(DEPatchInstance *)instance;

/**
 Returns YES if there is an active (in-flight) request for the given patch.
 */
- (BOOL)hasActiveRequestForPatchInstance:(DEPatchInstance *)instance;

#pragma mark - Cancellation

/**
 Cancel any in-flight request for the given patch.
 Also removes any pending result.
 */
- (void)cancelRequestForPatchInstance:(DEPatchInstance *)instance;

/**
 Cancel all in-flight requests and clear all pending results.
 */
- (void)cancelAllRequests;

#pragma mark - Observation

/**
 Register a completion block to be called when the request for the given
 patch completes. Useful for when the popover is re-opened while a request
 is still in-flight. Replaces any previously registered completion for this patch.
 */
- (void)observeRequestForPatchInstance:(DEPatchInstance *)instance
                            completion:(DEShaderPatchRequestCompletionBlock)completion;

/**
 Remove the observer for the given patch. Call this when the popover
 is being dismissed to unsubscribe without cancelling the request.
 */
- (void)removeObserverForPatchInstance:(DEPatchInstance *)instance;

@end

NS_ASSUME_NONNULL_END
