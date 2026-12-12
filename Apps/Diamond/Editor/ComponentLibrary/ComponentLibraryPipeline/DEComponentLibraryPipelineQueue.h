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

#import <ComponentLibraryPipeline/DEComponentLibraryOperation.h>

@class DEComponentLibraryOperation;
@class DEComponentLibraryPipeline;

NS_ASSUME_NONNULL_BEGIN

@protocol DEComponentLibraryPipelineQueueDelegate;

/**
 Create an instance of this to be able to execute an operation pipeline.
 You can use one instance to run multiple pipelines or you can execute pipelines in parallel
 by having multiple queue instances. Each queue will delegate to its own background queue
 */
@interface DEComponentLibraryPipelineQueue : NSOperationQueue <DEComponentLibraryOperationDelegate>

+ (nullable instancetype)newWithDelegate:(id<DEComponentLibraryPipelineQueueDelegate>)delegate;

/**
 * @abstract Enqueues a pipeline of operations to the queue.
 *
 * @discussion Queues up a pipeline for execution. You can enqeue multiple pipelines ready for execution.
 * If one pipeline fails, the next will execute. Operations inside of pipelines are dependent, pipelines themselves can be independent.
 * However, often you will want a pipeline to succeed before running another one.
 */
- (void)enqueuePipeline:(DEComponentLibraryPipeline *)pipeline;
- (void)enqueuePipeline:(DEComponentLibraryPipeline *)pipeline
  withDependencyOnPrevious:(BOOL)addDependencyToPreviousPipeline;

/**
 * @abstract Cancels all operations
 *
 * @discussion Attempts to cancel all queued and executing operations.
 * As the documentation for @c cancelAllOperations states, this does not
 * automatically cancel the operations, nor does it automatically remove operations currently in the queue.
 * Instead, calls the @c cancel function on each operation.
 * Each operation must check whether it has been cancelled and move to a finished state.
 *
 * Aside from attempting to cancel the operations, this also suspends the queue.
 *
 * @note This still triggers delegates, but only after the operations have been marked as @c finished as a result of being cancelled.
 * @note Once all operations have been marked as @c finished, they are removed from the queue, then all pipelines are removed from the queue.
 */
- (void)cancelAllOperationsAndSuspend;

@end

@protocol DEComponentLibraryPipelineQueueDelegate <NSObject>

/**
 This will be called when a new pipeline is about to begin processing
 */
- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
  pipelineWillBeginExecuting:(DEComponentLibraryPipeline *)pipeline;

/**
 This will be called whenever the pipeline has finished without any errors
 */
- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
   pipelineDidSucceed:(DEComponentLibraryPipeline *)pipeline;

/**
 Called whenever an operation has finished executing. At this point you can read any operation output, which makes this a good place for analytics logging.
 This will be called for failures and success
 */
- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
             pipeline:(DEComponentLibraryPipeline *)pipeline
      didRunOperation:(__kindof DEComponentLibraryOperation *)operation
                error:(nullable NSError *)error;

/**
 * @abstract Notifies delegate when operations have finished
 *
 * @discussion When an operation finishes, it is removed from the queue.
 * When all operations that have previously been added to queue finish, this will be called.
 *
 * @note This may be called again if more operations are added to the queue after all previous operations have completed.
 * For example, if three operations are added to the queue, and all three finish, this will be called. If two more operations are added
 * and finish, this will be called again.
 *
 * @note Cancelling operations in the queue will still mark them as "finished". However, if they were finished due to cancellation, that may influence what actions are taken as a result.
 */
- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
  didFinishAllCurrentOperationsWithCancellation:(BOOL)wasCancelled;

/**
 * @abstract Notifies delegate about progress to completion
 *
 * @discussion Provides updates about the progress of completed operations.
 * Progress is calculated by observing when operations have finished, then determining the index of this
 * operation within the list of all operations from the enqueued pipelines.
 * For example, a few pipelines have been enqueued, which equates to 17 total operations.
 * When an operation from a pipeline completes, the total number of previously-completed operations
 * up to that point is tallied, then that value is divided by the total number of operations (17 in this example).
 * The quotient is the @c progress.
 *
 * @note If operations are enqueued to the queue directly instead of using pipelines, this will not be called, as there will be no associated @c currentPipeline.
 *
 * @param queue The queue executing the operation.
 * @param progress The progress toward completion of all the currently-enqueue pipeline operations.
 * @param currentPipeline The pipeline from which the just-executed operation is associated with.
 */
- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
    didUpdateProgress:(CGFloat)progress
      currentPipeline:(nullable DEComponentLibraryPipeline *)currentPipeline;

@end

NS_ASSUME_NONNULL_END
