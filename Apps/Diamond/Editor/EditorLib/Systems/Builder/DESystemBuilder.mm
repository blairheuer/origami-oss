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

#import "DESystemBuilder.h"

#import <ComponentLibraryCommon/DESystemFileMakerConstants.h>
#import <Log/DLog.h>
#import <Utils/NSOperationQueue+DAdditions.h>

#import "DESystemBuilderCreateDirectoryOperation.h"
#import "DESystemBuilderWriteColorStyleOperation.h"
#import "DESystemBuilderWriteIconsOperation.h"
#import "DESystemBuilderWriteManifestOperation.h"
#import "DESystemBuilderWritePatchOperation.h"
#import "DESystemBuilderWriteTextStyleOperation.h"
#import "DESystemBuilderWriteThumbnailsOperation.h"
#import "DESystemMakerComponentModel.h"
#import "DESystemMakerCompositionBundle.h"
#import "DESystemMakerModel.h"

static NSString *const kDESystemBuilderErrorDomain = @"DESystemBuilderError";

typedef void (^DESystemBuilderInformationBlock)(NSString *, DESystemBuilderLogLevel);
typedef void (^DESystemBuilderCompletionBlock)(NSError *_Nullable error);

@interface DESystemBuilder () <DESystemBuilderOperationDelegate>
@end

@implementation DESystemBuilder {
  DESystemMakerModel *_model;
  NSURL *_cacheDirectory;
  NSDictionary<NSNumber *, DESystemMakerCompositionBundle *> *_patchLookup;
  NSOperationQueue *_exportQueue;

  // Blocks
  DESystemBuilderInformationBlock _infoBlock;
  DESystemBuilderCompletionBlock _completionBlock;
}

- (instancetype)initWithSystemMaker:(DESystemMakerModel *)systemMaker
                     cacheDirectory:(NSURL *)cacheDirectory
            rootPatchesByIdentifier:(NSDictionary<NSNumber *, DESystemMakerCompositionBundle *> *)patchAndValues
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _model = systemMaker;
  _patchLookup = [patchAndValues copy];
  _cacheDirectory = [cacheDirectory copy];
  _exportQueue = [NSOperationQueue new];
  _exportQueue.name = @"EditorLib.DESystemBuilder.exportQueue";
  _exportQueue.maxConcurrentOperationCount = 1; // Serial Queue

  return self;
}

- (void)cancelExport
{
  [_exportQueue cancelAllOperations];
}

- (void)packageSystemAndWriteToURL:(NSURL *)URL
                          progress:(nullable void (^)(CGFloat))progressBlock
                       information:(nullable void (^)(NSString *, DESystemBuilderLogLevel))infoBlock
                        completion:(void (^)(NSError *_Nullable))completion
{
  // Doesn't make sense without a completion block
  NSParameterAssert(completion);

  _completionBlock = [completion copy];
  _infoBlock = [infoBlock copy];

  void (^reportInfo)(NSString *, DESystemBuilderLogLevel) = ^(NSString *msg, DESystemBuilderLogLevel lvl) {
    if (!infoBlock) {
      return;
    }
    infoBlock(msg, lvl);
  };

  NSURL *tempURL =
    [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:URL.lastPathComponent]];

  void (^cleanupAndComplete)(NSError *error) = ^(NSError *error) {
    // Try and cleanup our old temp files
    NSError *cleanupError = nil;
    if (![[NSFileManager defaultManager] removeItemAtURL:tempURL error:&cleanupError] && cleanupError) {
      DCLogDebug(@"Failed to cleanup temp files with error: %@", cleanupError.localizedDescription);
    }
    completion(error);
  };

  // If our temp directory already exists then remove it first
  if ([tempURL checkResourceIsReachableAndReturnError:nil]) {
    [[NSFileManager defaultManager] removeItemAtURL:tempURL error:nil];
  }

  // Create the temp directory
  NSError *error = nil;
  if (![[NSFileManager defaultManager] createDirectoryAtURL:tempURL
                                withIntermediateDirectories:YES
                                                 attributes:nil
                                                      error:&error] &&
      error) {
    reportInfo(
      [NSString stringWithFormat:NSLocalizedString(@"Failed to create temp directory to export system: %@", nil),
                                 error.localizedDescription],
      DESystemBuilderLogLevelCriticalError);
    cleanupAndComplete(error);
    return;
  }

  NSString *const iconsPath = DESystemFolderIconsPath;
  NSString *const thumbnailsPath = DESystemFolderThumbnailsPath;
  NSString *const patchesPath = DESystemFolderPatchesPath;

  // Build the list of operations to run serially
  NSMutableArray<NSOperation *> *operations = [NSMutableArray array];
  [operations addObject:[[DESystemBuilderWriteManifestOperation alloc] initWithTempURL:tempURL makerModel:_model]];
  [operations addObject:[[DESystemBuilderCreateDirectoryOperation alloc] initWithTempURL:tempURL
                                                                           directoryName:iconsPath
                                                                              makerModel:_model]];
  [operations addObject:[[DESystemBuilderWriteIconsOperation alloc] initWithTempURL:tempURL
                                                                           iconPath:iconsPath
                                                                         makerModel:_model]];
  [operations addObject:[[DESystemBuilderCreateDirectoryOperation alloc] initWithTempURL:tempURL
                                                                           directoryName:thumbnailsPath
                                                                              makerModel:_model]];
  [operations addObject:[[DESystemBuilderWriteThumbnailsOperation alloc] initWithTempURL:tempURL
                                                                           thumbnailPath:thumbnailsPath
                                                                              makerModel:_model]];
  [operations addObject:[[DESystemBuilderCreateDirectoryOperation alloc] initWithTempURL:tempURL
                                                                           directoryName:patchesPath
                                                                              makerModel:_model]];

  if (_model.colorKit.allKeys.count) {
    [operations addObject:[[DESystemBuilderWriteColorStyleOperation alloc] initWithTempURL:tempURL makerModel:_model]];
  }

  if (_model.typeKit.allKeys.count) {
    [operations addObject:[[DESystemBuilderWriteTextStyleOperation alloc] initWithTempURL:tempURL makerModel:_model]];
  }

  for (DESystemMakerComponentModel *component in _model.components) {
    [operations
      addObject:[[DESystemBuilderWritePatchOperation alloc] initWithTempURL:tempURL
                                                                   cacheURL:_cacheDirectory
                                                                patchesPath:patchesPath
                                                                 makerModel:_model
                                                                       root:_patchLookup[@(component.identifier)]
                                                          componentToExport:component]];
  }

  // Add a completion step
  [operations addObject:[NSBlockOperation blockOperationWithBlock:^{
                // Copy our system to the final location
                NSError *copyError = nil;
                BOOL result = [[NSFileManager defaultManager] replaceItemAtURL:URL
                                                                 withItemAtURL:tempURL
                                                                backupItemName:@"systembackup"
                                                                       options:0
                                                              resultingItemURL:nil
                                                                         error:&copyError];
                // Ensure our callbacks happen on the main queue
                dispatch_async(dispatch_get_main_queue(), ^{
                  if (!result && copyError) {
                    reportInfo([NSString stringWithFormat:NSLocalizedString(@"Failed to export system: %@!", nil),
                                                          copyError.localizedDescription],
                               DESystemBuilderLogLevelCriticalError);
                    cleanupAndComplete(copyError);
                    return;
                  }

                  reportInfo(NSLocalizedString(@"Export Complete!", nil), DESystemBuilderLogLevelInfo);
                  cleanupAndComplete(nil);
                });
              }]];

  // Set the delegate on all operations before starting execution
  for (NSOperation *operation in operations) {
    if ([operation isKindOfClass:[DESystemBuilderOperation class]]) {
      [(DESystemBuilderOperation *)operation setDelegate:self];
    }
  }

  // Schedule all operations serially
  DScheduleOperations(DSerialOperations(DOperationsFromArray(operations)), {.queue = _exportQueue});
}

#pragma mark - DESystemBuilderOperationDelegate

- (void)reportInformation:(NSString *)information logLevel:(DESystemBuilderLogLevel)logLevel
{
  // Ensure main queue
  dispatch_async(dispatch_get_main_queue(), ^{
    if (self->_infoBlock) {
      self->_infoBlock(information, logLevel);
    }

    if (logLevel == DESystemBuilderLogLevelCriticalError) {
      [self cancelExport];
      // Completion block is required so don't need to check nil
      self->_completionBlock([NSError errorWithDomain:kDESystemBuilderErrorDomain
                                                 code:0
                                             userInfo:@ {NSLocalizedDescriptionKey : information}]);
    }
  });
}

@end
