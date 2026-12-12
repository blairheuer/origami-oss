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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

@class DEModelController;

@protocol DEComponentPublishingSystemExporterDelegate;

typedef NS_ENUM(NSUInteger, DEComponentSystemPublishingExportInteractionResult) {
  DEComponentSystemPublishingExportInteractionResultPressedSave,
  DEComponentSystemPublishingExportInteractionResultPressedCancel,
};

typedef NS_ENUM(NSUInteger, DEComponentSystemPublishingExportEntrypoint) {
  DEComponentSystemPublishingExportEntrypointFlowContinuation,
};

// Controller for exporting systems via DESystemBuilder
@interface DEComponentPublishingSystemExporter : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initAndExportWithDocumentURL:(NSURL *)systemURL
                             modelController:(DEModelController *)modelController
                                directoryURL:(NSURL *)directoryURL
                                    delegate:(id<DEComponentPublishingSystemExporterDelegate>)delegate
                                  entrypoint:(DEComponentSystemPublishingExportEntrypoint)entrypoint
  NS_DESIGNATED_INITIALIZER;

- (void)packageAndWriteToURL:(NSURL *)url withCompletion:(nullable void (^)(NSError *_Nullable error))completion;

+ (void)trackComponentSystemPublishingExport:(DEComponentSystemPublishingExportInteractionResult)interactionResult
                                  entryPoint:(DEComponentSystemPublishingExportEntrypoint)entrypoint
                                   succeeded:(BOOL)succeeded;
+ (nullable NSURL *)lastExportDirectoryURLForSystemIdentifier:(NSString *)systemIdentifier;

@end

@protocol DEComponentPublishingSystemExporterDelegate <NSObject>

- (void)showProgressSheet;
- (void)setProgress:(double)progress;
- (void)closeProgressSheet;
- (void)showErrorMessage:(NSString *)errorMessage;

@end
