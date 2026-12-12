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

#import "DEComponentLibraryPublisher.h"

#import <Common/DDocument.h>
#import <ComponentLibraryPipeline/DEComponentLibraryPipelineQueue.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryPublisherProgressModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DebugCore/DebugCore.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEComponentLibraryDiskWriterPipeline.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEModelController.h>
#import <Utils/NSError+DEAdditions.h>

static NSString *const kDEComponentStoreSystemPublisherErrorDomain =
  @"com.facebook.origami.componentlibrary.publishing.error";
static const NSInteger kDEComponentStoreSystemPublisherErrorCode = 0;

@interface DEComponentLibraryPublisher () <DEComponentLibraryPipelineQueueDelegate>
@end

@implementation DEComponentLibraryPublisher {
  DEDocument *_currentOrigamiDocument;
  __weak DEModelController *_modelController;
  DEComponentPublishingSystemInfoModel *_systemInfoModel;

  void (^_progressBlock)(DEComponentLibraryPublisherProgressModel *progress);
  void (^_completionBlock)(NSError *_Nullable error);

  DEComponentLibraryPipelineQueue *_queue;
  DEComponentLibraryDiskWriterPipeline *_diskWriterPipeline;
}

- (instancetype)initWithDocument:(DEDocument *)document modelController:(DEModelController *)modelController
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _currentOrigamiDocument = document;
  _modelController = modelController;
  _systemInfoModel = modelController.systemInfoModel;

  _queue = [DEComponentLibraryPipelineQueue newWithDelegate:self];
  _queue.maxConcurrentOperationCount = 3;

  return self;
}

#pragma mark - Publish

- (void)publishWithProgressOnMainQueue:
          (nullable void (^)(DEComponentLibraryPublisherProgressModel *progress))progressBlock
                 completionOnMainQueue:(nullable void (^)(NSError *_Nullable error))completion
{
  _progressBlock = progressBlock;
  _completionBlock = completion;

  [self _setupAndRunPublishingPipelines];
}

#pragma mark - Cancel

- (void)cancel
{
  [_queue cancelAllOperationsAndSuspend];
}

#pragma mark - Retry

- (void)retry
{
  DEReportMustFixIfFalse(
    _queue.suspended,
    @"The queue is currently in a non-suspended state, i.e. it is currently running. Attempted to retry when the queue may not have reached a failure state yet");
  DEReportMustFixIfNil(_completionBlock, @"Unexpectedly found nil for the completion block");
  DEReportMustFixIfNil(_progressBlock, @"Unexpectedly found nil for the progress block");
  [self _setupAndRunPublishingPipelines];
}

- (void)_setupAndRunPublishingPipelines
{
  [self _setupAndRunPublishingPipelinesWithSystemMakerFileURL:_currentOrigamiDocument.fileURL
                                 canTryToConvertToOrigamiFile:YES];
}

- (void)_setupAndRunPublishingPipelinesWithSystemMakerFileURL:(NSURL *const)systemMakerFileURL
                                 canTryToConvertToOrigamiFile:(const BOOL)canTryToConvertToOrigamiFile
{
  // Confirm that system maker file is valid.
  if (NSString *systemMakerFilePath = systemMakerFileURL.path; systemMakerFilePath.length == 0 ||
      ![[NSFileManager defaultManager] isReadableFileAtPath:systemMakerFileURL.path]) {
    [self _notifyCompletionBlockWithError:
            [NSError generateErrorWithDescription:NSLocalizedString(
                                                    @"System maker file is unavailable, unable to publish system.", nil)
                                    failureReason:nil
                               recoverySuggestion:nil
                                      errorDomain:kDEComponentStoreSystemPublisherErrorDomain
                                        errorCode:kDEComponentStoreSystemPublisherErrorCode]];
    return;
  }

  // Check if we need to convert system maker file from .diamond to .origami.
  const BOOL needsToConvertSystemMakerToOrigamiFile = [self _userWantsToPublishToComponentStore] &&
    [systemMakerFileURL.pathExtension isEqualToString:DDocumentBundleExtension];

  // If we need to zip, then zip and try again.
  if (needsToConvertSystemMakerToOrigamiFile) {
    if (canTryToConvertToOrigamiFile) {
      auto __weak weakSelf = self;
      [_currentOrigamiDocument zipDocumentWithCallback:^(NSURL *zipURL, NSError *error) {
        [weakSelf _setupAndRunPublishingPipelinesWithSystemMakerFileURL:zipURL canTryToConvertToOrigamiFile:NO];
      }];
    } else {
      [self
        _notifyCompletionBlockWithError:
          [NSError
            generateErrorWithDescription:
              NSLocalizedString(
                @"Needed to convert system maker file from diamond to origami, but already tried once. Unable to publish system.",
                nil)
                           failureReason:nil
                      recoverySuggestion:nil
                             errorDomain:kDEComponentStoreSystemPublisherErrorDomain
                               errorCode:kDEComponentStoreSystemPublisherErrorCode]];
    }
    return;
  }

  _diskWriterPipeline = [DEComponentLibraryDiskWriterPipeline pipelineWithCurrentDocument:_currentOrigamiDocument
                                                                          modelController:_modelController];

  [_queue enqueuePipeline:_diskWriterPipeline];

  if ([self _userWantsToPublishToComponentStore]) {
    NSError *pipelinesError = nil;
    auto __weak weakSelf = self;
    NSArray<DEComponentLibraryPipeline *> *const storeUploadPipelines = [[DEComponentStoreManager sharedInstance]
      componentStoreUploadPipelinesForSystemInfoModel:_systemInfoModel
                                         makerFileURL:systemMakerFileURL
                                     diskWriterResult:^DEComponentLibraryDiskWriterResult *_Nullable {
                                       return [weakSelf _getDiskWriterDependencyModel];
                                     }
                                                error:&pipelinesError];
    if (pipelinesError || storeUploadPipelines.count == 0) {
      [self _notifyCompletionBlockWithError:pipelinesError];
      return;
    }

    for (DEComponentLibraryPipeline *const pipeline in storeUploadPipelines) {
      [_queue enqueuePipeline:pipeline];
    }
  }

  // Begin the queue
  _queue.suspended = NO;
}

#pragma mark - Store-Upload pipelines

- (BOOL)_userWantsToPublishToComponentStore
{
  return [DEComponentStoreManager sharedInstance].componentStoreIsAvailable &&
    _systemInfoModel.destinationModel.publishToStore && _systemInfoModel.destinationModel.storeDetailsModel != nil;
}

- (DEComponentLibraryDiskWriterResult *)_getDiskWriterDependencyModel
{
  return [_diskWriterPipeline readOutput];
}

#pragma mark - DEComponentLibraryPipelineQueueDelegate

- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
  pipelineWillBeginExecuting:(DEComponentLibraryPipeline *)pipeline
{
}

- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue pipelineDidSucceed:(DEComponentLibraryPipeline *)pipeline
{
}

- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
             pipeline:(DEComponentLibraryPipeline *)pipeline
      didRunOperation:(__kindof DEComponentLibraryOperation *)operation
                error:(nullable NSError *)error
{
  if (error) {
    [self _notifyCompletionBlockWithError:error];
    [_queue cancelAllOperationsAndSuspend];

    // Log analytics for "when" the operation failed. Specifically, which operation in the queue, and "how" the user attempted to publish.
    NSString *const operationName = NSStringFromClass([operation class]);
    const BOOL userDidAttemptToPublishLocally = (_systemInfoModel.destinationModel.localExportDirectoryURL != nil);
    const BOOL userDidAttemptToPublishToStore = [self _userWantsToPublishToComponentStore];
    [[DEFalcoAnalytics sharedAnalytics]
      logComponentPublishingWizardDidFailOperationWithClassName:operationName
                                     didAttemptToPublishLocally:userDidAttemptToPublishLocally
                                     didAttemptToPublishToStore:userDidAttemptToPublishToStore
                                              libraryIdentifier:_systemInfoModel.detailsModel.systemID];

  }
}

- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
  didFinishAllCurrentOperationsWithCancellation:(BOOL)wasCancelled
{
  if (wasCancelled) {
    return;
  }
  // Log analytics for how the user published. Whether locally, to the store and/or both.
  const BOOL userDidPublishLocally = (_systemInfoModel.destinationModel.localExportDirectoryURL != nil);
  const BOOL userDidPublishToStore = [self _userWantsToPublishToComponentStore];
  [[DEFalcoAnalytics sharedAnalytics]
    logComponentPublishingWizardDidPublishLocally:userDidPublishLocally
                                didPublishToStore:userDidPublishToStore
                                libraryIdentifier:_systemInfoModel.detailsModel.systemID];

  [self _notifyCompletionBlockWithError:nil];
}

- (void)pipelineQueue:(DEComponentLibraryPipelineQueue *)queue
    didUpdateProgress:(CGFloat)progress
      currentPipeline:(nullable DEComponentLibraryPipeline *)currentPipeline
{
  [self _notifyProgressBlockForPipeline:currentPipeline completedProgress:progress];
}

#pragma mark - Utils

- (void)_notifyCompletionBlockWithError:(nullable NSError *)error
{
  if (auto completionBlock = _completionBlock) {
    dispatch_async(dispatch_get_main_queue(), ^{
      completionBlock(error);
    });
  }
}

- (void)_notifyProgressBlockForPipeline:(DEComponentLibraryPipeline *)pipeline
                      completedProgress:(CGFloat)completedProgress
{
  NSString *const title = _getProgressTitle();
  NSNumberFormatter *const numberFormatter = _getNumberFormatter();

  NSString *humanReadableProgress = [numberFormatter stringFromNumber:@(completedProgress)];
  if (!humanReadableProgress) {
    DEReportMustFix(@"Could not convert progress value: %@ to human readable string.", @(completedProgress));
    humanReadableProgress = @"";
  }

  DEComponentLibraryPublisherProgressModel *const progressModel =
    [[DEComponentLibraryPublisherProgressModel alloc] initWithProgress:completedProgress
                                                 humanReadableProgress:humanReadableProgress
                                                           titleString:title];

  // If the publish fails or the user cancelled early, self is deallocated.
  // Prevent calling the progress block for this case.
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      strongSelf->_progressBlock(progressModel);
    }
  });
}

static NSString *_getProgressTitle()
{
  static NSString *title = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    title = NSLocalizedString(@"Publishing your components...", nil);
  });
  return title;
}

static NSNumberFormatter *_getNumberFormatter()
{
  static NSNumberFormatter *numberFormatter = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    numberFormatter = [NSNumberFormatter new];
    [numberFormatter setNumberStyle:NSNumberFormatterPercentStyle];
    [numberFormatter setMinimumFractionDigits:1];
  });

  return numberFormatter;
}

@end
