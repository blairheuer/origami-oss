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

#import "DEComponentLibraryPipelineQueue.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEComponentLibraryOperation.h"
#import "DEComponentLibraryPipeline.h"

@implementation DEComponentLibraryPipelineQueue {
  __weak id<DEComponentLibraryPipelineQueueDelegate> _delegate;
  NSMutableArray<DEComponentLibraryPipeline *> *_pipelines;

  dispatch_queue_t _consistencyQueue;

  NSHashTable *_completedPipelines;
}

+ (instancetype)newWithDelegate:(id<DEComponentLibraryPipelineQueueDelegate>)delegate
{
  DEComponentLibraryPipelineQueue *queue = [self new];
  if (queue) {
    queue->_delegate = delegate;
    queue->_pipelines = [@[] mutableCopy];
    queue->_consistencyQueue =
      dispatch_queue_create("com.facebook.origami.componentstore.pipelinequeue", DISPATCH_QUEUE_SERIAL);
    DEMarkQueue(queue->_consistencyQueue);
    queue->_completedPipelines = [NSHashTable weakObjectsHashTable];

    // Begin in a suspended state
    queue.suspended = YES;
  }
  return queue;
}

- (void)enqueuePipeline:(DEComponentLibraryPipeline *)pipeline
{
  [self enqueuePipeline:pipeline withDependencyOnPrevious:YES];
}

- (void)enqueuePipeline:(DEComponentLibraryPipeline *)pipeline
  withDependencyOnPrevious:(BOOL)addDependencyToPreviousPipeline
{
  NSArray<DEComponentLibraryOperation *> *const operations = pipeline.pipelineOperations;
  for (DEComponentLibraryOperation *const operation in operations) {
    [operation setDelegate:self];
  }

  if (addDependencyToPreviousPipeline) {
    // Link the first operation in this pipeline with the last operation from the previous pipeline.
    // This ensures that newly-enqueued operation will not run until the last operation from the previous pipeline completes.
    // If the queue is cancelled before this operation runs, then all following operations will be cancelled.
    if (DEComponentLibraryPipeline *const lastPipelineInQueue = [_pipelines lastObject]) {
      DEComponentLibraryOperation *const lastOperationInPreviousPipeline = [lastPipelineInQueue lastOperation];
      DEComponentLibraryOperation *const firstOperationInThisPipeline = [operations firstObject];
      if (firstOperationInThisPipeline && lastOperationInPreviousPipeline) {
        [firstOperationInThisPipeline addDependency:lastOperationInPreviousPipeline];
      }
    }
  }

  [_pipelines addObject:pipeline];

  // @NOTE: waitUntilFinished will block the current thread until all operations have finished.
  // We probably don't want that, instead let control return to the caller.
  [self addOperations:operations waitUntilFinished:NO];
}

#pragma mark - Cancel

- (void)cancelAllOperationsAndSuspend
{
  [self cancelAllOperations];
  [_delegate pipelineQueue:self didFinishAllCurrentOperationsWithCancellation:YES];
  self.suspended = YES;
}

#pragma mark - DEComponentLibraryOperationDelegate

- (void)operationDidBeginExecuting:(DEComponentLibraryOperation *)operation
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _processOperationDidBeginExecuting:operation];
  });
}

- (void)operation:(DEComponentLibraryOperation *)operation didFinishWithError:(nullable NSError *)error
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    [weakSelf _processOperation:operation didFinishWithError:error];
  });
}

#pragma mark - Operation delegate processing

- (void)_processOperationDidBeginExecuting:(DEComponentLibraryOperation *)operation
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  // Find the pipeline that initialized this operation
  DEComponentLibraryPipeline *const pipelineContainingOperation = [self _pipelineAssociatedWithOperation:operation];
  if (!pipelineContainingOperation) {
    return;
  }

  // Determine if this operation was the first in the array of pipelineOperations.
  // If so, this pipeline "will begin executing".
  if (DEComponentLibraryOperation *const firstOperationInPipeline =
        [pipelineContainingOperation.pipelineOperations firstObject]) {
    if (operation == firstOperationInPipeline) {
      [_delegate pipelineQueue:self pipelineWillBeginExecuting:pipelineContainingOperation];

      // This is the first operation in the first pipeline. Start the progress updates.
      if (pipelineContainingOperation == [_pipelines firstObject]) {
        [_delegate pipelineQueue:self didUpdateProgress:0.0 currentPipeline:pipelineContainingOperation];
      }
    }
  }
}

- (void)_processOperation:(DEComponentLibraryOperation *)operation didFinishWithError:(nullable NSError *)error
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  // Find the pipeline that initialized this operation
  DEComponentLibraryPipeline *const pipelineContainingOperation = [self _pipelineAssociatedWithOperation:operation];
  if (!pipelineContainingOperation) {
    return;
  }

  [_delegate pipelineQueue:self pipeline:pipelineContainingOperation didRunOperation:operation error:error];

  [self _notifyDelegateWithProgressForCompletedOperation:operation inPipeline:pipelineContainingOperation];

  if (operation == [pipelineContainingOperation lastOperation]) {
    // The last operation in the pipeline has finished. Notify the delegate.
    [_delegate pipelineQueue:self pipelineDidSucceed:pipelineContainingOperation];

    [_completedPipelines addObject:pipelineContainingOperation];
  }

  if ([self _didFinishAllPipelines]) {
    // All operations in all current pipelines have finished executing. Purge the pipelines.
    [_pipelines removeAllObjects];
    [_completedPipelines removeAllObjects];

    // Notify the delegate if the operations have finished executing due to cancellation
    // or if they've finished successfully.
    const BOOL didFinishDueToCancellation = [self _didCancelAllCurrentOperations];
    [_delegate pipelineQueue:self didFinishAllCurrentOperationsWithCancellation:didFinishDueToCancellation];
  }
}

#pragma mark - Utils

- (BOOL)_didFinishAllPipelines
{
  for (DEComponentLibraryPipeline *const pipeline in _pipelines) {
    const BOOL didFinishAllOperations = [pipeline allOperationsHaveFinished];
    const BOOL pipelineHasBeenMarkedComplete = [_completedPipelines containsObject:pipeline];
    if (didFinishAllOperations == NO || pipelineHasBeenMarkedComplete == NO) {
      return NO;
    }
  }

  return YES;
}

- (BOOL)_didCancelAllCurrentOperations
{
  // Checks if all operations currently in the queue have been marked as cancelled.
  // If there are no operations, return NO because nothing has been cancelled.
  NSArray<NSOperation *> *const ops = self.operations;
  if (ops.count == 0) {
    return NO;
  }

  for (NSOperation *const operation in ops) {
    if (!operation.isCancelled) {
      // If even one operation is still expected to execute, return early.
      // Although, it's expected to cancel all operations. Not just one.
      return NO;
    }
  }

  // All current operations in the queue have been cancelled.
  return YES;
}

- (nullable DEComponentLibraryPipeline *)_pipelineAssociatedWithOperation:(DEComponentLibraryOperation *)operation
{
  if (_pipelines.count == 0) {
    return nil;
  }

  // This returns the pipeline that contains the operation, by checking which array of pipelineOperations contains the operation.
  for (DEComponentLibraryPipeline *const pipeline in _pipelines) {
    for (DEComponentLibraryOperation *const pipelineOperation in pipeline.pipelineOperations) {
      if (pipelineOperation == operation) {
        return pipeline;
      }
    }
  }

  DEReportMustFix(
    @"There should be one, and only one pipeline that has this operation. Even if other pipelines have instances of the same operation classType. Pipelines: %@. Operation: %@",
    _pipelines,
    operation);
  return nil;
}

#pragma mark - Utils - Progress

- (void)_notifyDelegateWithProgressForCompletedOperation:(DEComponentLibraryOperation *)operation
                                              inPipeline:(DEComponentLibraryPipeline *)pipelineContainingOperation
{
  const NSUInteger totalNumberOfOperationsInPipelines = [self _totalNumberOfOperationsInPipelines];
  if (totalNumberOfOperationsInPipelines == 0) {
    return;
  }

  const NSUInteger indexOfOperationInQueue = [self _getIndexOfOperationInQueue:operation
                                                        fromContainingPipeline:pipelineContainingOperation];
  if (indexOfOperationInQueue == NSNotFound) {
    return;
  }

  const NSUInteger totalNumberOfCompletedOperations = (indexOfOperationInQueue + 1);

  const CGFloat completedPercentageAsDecimalValue =
    (static_cast<CGFloat>(totalNumberOfCompletedOperations) / static_cast<CGFloat>(totalNumberOfOperationsInPipelines));

  [_delegate pipelineQueue:self
         didUpdateProgress:completedPercentageAsDecimalValue
           currentPipeline:pipelineContainingOperation];
}

- (NSUInteger)_getIndexOfOperationInQueue:(DEComponentLibraryOperation *)operation
                   fromContainingPipeline:(DEComponentLibraryPipeline *)pipelineContainingOperation
{
  if (![[pipelineContainingOperation pipelineOperations] containsObject:operation]) {
    return NSNotFound;
  }

  const NSUInteger indexOfPipeline = [_pipelines indexOfObject:pipelineContainingOperation];
  if (indexOfPipeline == NSNotFound) {
    return NSNotFound;
  }

  const NSUInteger indexOfOperationInPipeline =
    [[pipelineContainingOperation pipelineOperations] indexOfObject:operation];
  if (indexOfOperationInPipeline == NSNotFound) {
    return NSNotFound;
  }

  NSUInteger totalNumberOfOperationsUpToThisPoint = 0;
  for (NSUInteger index = 0; index < indexOfPipeline; index++) {
    DEComponentLibraryPipeline *const pipelineAtIndex = [_pipelines objectAtIndex:index];
    totalNumberOfOperationsUpToThisPoint += [pipelineAtIndex pipelineOperations].count;
  }

  return (totalNumberOfOperationsUpToThisPoint + indexOfOperationInPipeline);
}

- (NSUInteger)_totalNumberOfOperationsInPipelines
{
  if (_pipelines.count == 0) {
    return 0;
  }
  return [[_pipelines
         reduce:^NSNumber *_Nullable(NSNumber *prev, DEComponentLibraryPipeline *_Nonnull current, NSUInteger idx) {
           return @([prev unsignedLongValue] + [current pipelineOperations].count);
         }
    withInitial:nullptr] unsignedLongValue];
}

@end
