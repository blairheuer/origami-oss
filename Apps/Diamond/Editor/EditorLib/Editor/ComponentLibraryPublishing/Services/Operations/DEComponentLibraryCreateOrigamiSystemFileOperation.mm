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

#import "DEComponentLibraryCreateOrigamiSystemFileOperation.h"

#import <Common/DDocument.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryDiskWriterResult.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEComponentPublishingSystemExporter.h>
#import <EditorLib/DEModelController.h>
#import <Utils/NSError+DEAdditions.h>

#import "DESystemDocument.h"

static NSString *const kDEComponentStoreSystemPublisherErrorDomain =
  @"com.facebook.origami.componentlibrary.publisher.createOrigamiSystemFile.error";
static const NSInteger kDEComponentStoreSystemPublisherErrorCode = 0;

@implementation DEComponentLibraryCreateOrigamiSystemFileOperation {
  NSURL *_documentURL;
  __weak DEModelController *_modelController;
  DEComponentPublishingSystemExporter *_systemExporter;

  DEComponentLibraryDiskWriterResult *_destinationResultModel;
}

- (instancetype)initWithDocumentURL:(NSURL *)documentURL modelController:(DEModelController *)modelController
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _documentURL = documentURL;
  _modelController = modelController;
  return self;
}

- (nullable DEComponentLibraryDiskWriterResult *)
  _createDestinationURLFromSystemInfoModel:(DEComponentPublishingSystemInfoModel *)systemInfoModel
                        origamiDocumentURL:(NSURL *)origamiDocumentURL
                                 withError:(NSError *_Nullable *_Nullable)error
{
  NSURL *parentDirectoryURL;
  if (NSURL *const selectedDestinationURL = systemInfoModel.destinationModel.localExportDirectoryURL) {
    // User wants to publish locally, and has chosen a destination.
    parentDirectoryURL = selectedDestinationURL;
  } else {
    // Otherwise, the user only wants to publish to the store. Create a temporary directory to store the system file.
    parentDirectoryURL = [NSURL fileURLWithPath:NSTemporaryDirectory()];
  }

  if (!parentDirectoryURL) {
    // If this happens, we're probably experiencing an OS bug.
    // NSTemporaryDirectory should at least be valid directory URL.
    NSString *const description = NSLocalizedString(@"Failed to export system", nil);
    NSString *const rawFailureReasonString = [NSString
      stringWithFormat:
        @"Could not construct a parent directory URL. User-selected local export directory URL: %@. OS Temporary directory path: %@",
        systemInfoModel.destinationModel.localExportDirectoryURL,
        NSTemporaryDirectory()];
    NSString *const failureReasonString = NSLocalizedString(rawFailureReasonString, nil);
    *error = [NSError generateErrorWithDescription:description
                                     failureReason:failureReasonString
                                recoverySuggestion:nil
                                       errorDomain:kDEComponentStoreSystemPublisherErrorDomain
                                         errorCode:kDEComponentStoreSystemPublisherErrorCode];
    return nil;
  }

  NSError *parentDirectoryError = nil;
  if (![parentDirectoryURL checkResourceIsReachableAndReturnError:&parentDirectoryError]) {
    if (error) {
      *error = parentDirectoryError;
    }
    return nil;
  }

  NSString *fileName = [origamiDocumentURL lastPathComponent];
  if (fileName == nil) {
    fileName = @"Untitled.origami";
  }

  NSString *const destinationFileName =
    [[fileName stringByDeletingPathExtension] stringByAppendingPathExtension:DSystemDocumentFileExtension];
  if (!destinationFileName) {
    if (error) {
      NSString *const description = NSLocalizedString(@"Failed to export system", nil);
      NSString *const rawFailureReasonString =
        [NSString stringWithFormat:@"Could not construct destination file name from name: %@, and extension: %@",
                                   fileName,
                                   DSystemDocumentFileExtension];
      NSString *const failureReasonString = NSLocalizedString(rawFailureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonString
                                  recoverySuggestion:nil
                                         errorDomain:kDEComponentStoreSystemPublisherErrorDomain
                                           errorCode:kDEComponentStoreSystemPublisherErrorCode];
    }
    return nil;
  }

  NSURL *const origamiSystemFileDestinationURL = [parentDirectoryURL URLByAppendingPathComponent:destinationFileName];
  if (!origamiSystemFileDestinationURL) {
    if (error) {
      NSString *const description = NSLocalizedString(@"Failed to export system", nil);
      NSString *const rawFailureReasonString = [NSString
        stringWithFormat:
          @"Could not construct destination file URL with parent directory URL: %@, and destination file name: %@",
          parentDirectoryURL,
          destinationFileName];
      NSString *const failureReasonString = NSLocalizedString(rawFailureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonString
                                  recoverySuggestion:nil
                                         errorDomain:kDEComponentStoreSystemPublisherErrorDomain
                                           errorCode:kDEComponentStoreSystemPublisherErrorCode];
    }
    return nil;
  }

  return [[DEComponentLibraryDiskWriterResult alloc] initWithParentDirectoryURL:parentDirectoryURL
                                                           origamiSystemFileURL:origamiSystemFileDestinationURL];
}

- (void)start
{
  [super start];

  if (self.cancelled) {
    self.finished = YES;
    return;
  }

  self.executing = YES;

  NSError *destinationError = nil;
  _destinationResultModel = [self _createDestinationURLFromSystemInfoModel:_modelController.systemInfoModel
                                                        origamiDocumentURL:_documentURL
                                                                 withError:&destinationError];
  if (destinationError || !_destinationResultModel) {
    self.finished = YES;

    if (!destinationError) {
      // If for some reason, the destinationError was nil and the destinationResultModel was nil, construct a new error.
      NSString *const errorDescription = NSLocalizedString(@"Could not determine destination", nil);
      NSString *const unformattedFailureReason = [NSString
        stringWithFormat:
          @"Failed to construct a destination model for the .origami-system file with unknown reason. System info model: %@",
          _modelController.systemInfoModel];
      NSString *const failureReason = NSLocalizedString(unformattedFailureReason, nil);
      destinationError = [NSError generateErrorWithDescription:errorDescription
                                                 failureReason:failureReason
                                            recoverySuggestion:nil
                                                   errorDomain:kDEComponentStoreSystemPublisherErrorDomain
                                                     errorCode:0];
    }

    [self.delegate operation:self didFinishWithError:destinationError];
    return;
  }

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }
    strongSelf->_systemExporter = [[DEComponentPublishingSystemExporter alloc]
      initAndExportWithDocumentURL:strongSelf->_documentURL
                   modelController:strongSelf->_modelController
                      directoryURL:strongSelf->_destinationResultModel.parentDirectoryURL
                          delegate:nil
                        entrypoint:DEComponentSystemPublishingExportEntrypointFlowContinuation];

    [strongSelf->_systemExporter packageAndWriteToURL:self->_destinationResultModel.origamiSystemFileURL
                                       withCompletion:^(NSError *_Nullable error) {
                                         [strongSelf _handleCompletionWithError:error];
                                       }];
  });
}

- (void)_handleCompletionWithError:(nullable NSError *)error
{
  if (self.cancelled) {
    self.finished = YES;
    return;
  }

  self.finished = YES;
  [self.delegate operation:self didFinishWithError:error];
}

- (DEComponentLibraryDiskWriterResult *)readOutput
{
  DEReportMustFixIfNil(_destinationResultModel, @"Expected output to be nonnull");
  return _destinationResultModel;
}

@end
