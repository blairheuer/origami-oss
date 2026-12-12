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

#import "DEAssetOperationsCoordinator.h"

#import <Cocoa/Cocoa.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>

@implementation DEAssetOperationsCoordinator {
  DEAssetOperationsToastBlock _toastBlock;
}

- (instancetype)initWithToastBlock:(DEAssetOperationsToastBlock)toastBlock
{
  self = [super init];
  if (self) {
    _toastBlock = [toastBlock copy];
  }
  return self;
}

#pragma mark - Export Operations

- (void)exportAssets:(NSArray<DEResourceInfo *> *)assets fromWindow:(NSWindow *)window
{
  if (assets.count == 0) {
    return;
  }

  if (assets.count == 1) {
    [self _exportSingleAsset:assets.firstObject fromWindow:window];
  } else {
    [self _exportMultipleAssets:assets fromWindow:window];
  }
}

- (void)_exportSingleAsset:(DEResourceInfo *)asset fromWindow:(NSWindow *)window
{
  NSURL *sourceURL = asset.urlsForType[@(DEResourceInfoURLTypeFile)];
  if (!sourceURL) {
    [self _showExportError:NSLocalizedString(@"Source file not found.", @"Asset Manager - Export error no source")
                  inWindow:window];
    return;
  }

  NSSavePanel *savePanel = [NSSavePanel savePanel];
  savePanel.nameFieldStringValue =
    sourceURL.lastPathComponent ?: NSLocalizedString(@"Untitled", @"Asset Manager - Default filename for export");
  savePanel.title = NSLocalizedString(@"Export Asset", @"Asset Manager - Export single asset panel title");
  savePanel.prompt = NSLocalizedString(@"Export", @"Asset Manager - Export button label");
  savePanel.canCreateDirectories = YES;

  auto __weak weakSelf = self;
  [savePanel beginSheetModalForWindow:window
                    completionHandler:^(NSModalResponse result) {
                      if (result != NSModalResponseOK) {
                        return;
                      }

                      NSURL *destinationURL = savePanel.URL;
                      if (!destinationURL) {
                        return;
                      }

                      NSError *error = nil;
                      NSFileManager *fileManager = [NSFileManager defaultManager];

                      NSString *destinationPath = destinationURL.path;
                      if (destinationPath && [fileManager fileExistsAtPath:destinationPath]) {
                        [fileManager removeItemAtURL:destinationURL error:nil];
                      }

                      BOOL success = [fileManager copyItemAtURL:sourceURL toURL:destinationURL error:&error];
                      if (success) {
                        [weakSelf _showExportSuccess:1];
                      } else {
                        NSString *errorMessage =
                          [NSString stringWithFormat:NSLocalizedString(@"Failed to export asset: %@",
                                                                       @"Asset Manager - Export error with details"),
                                                     error.localizedDescription];
                        [weakSelf _showExportError:errorMessage inWindow:window];
                      }
                    }];
}

- (void)_exportMultipleAssets:(NSArray<DEResourceInfo *> *)assets fromWindow:(NSWindow *)window
{
  NSOpenPanel *openPanel = [NSOpenPanel openPanel];
  openPanel.canChooseFiles = NO;
  openPanel.canChooseDirectories = YES;
  openPanel.canCreateDirectories = YES;
  openPanel.allowsMultipleSelection = NO;
  openPanel.title = NSLocalizedString(@"Export Assets", @"Asset Manager - Export folder panel title");
  openPanel.message = [NSString stringWithFormat:NSLocalizedString(@"Choose a folder to export %lu assets.",
                                                                   @"Asset Manager - Export folder panel message"),
                                                 (unsigned long)assets.count];
  openPanel.prompt = NSLocalizedString(@"Export", @"Asset Manager - Export button label");

  auto __weak weakSelf = self;
  [openPanel
    beginSheetModalForWindow:window
           completionHandler:^(NSModalResponse result) {
             if (result != NSModalResponseOK) {
               return;
             }

             NSURL *destinationDirectory = openPanel.URL;
             if (!destinationDirectory) {
               return;
             }

             NSFileManager *fileManager = [NSFileManager defaultManager];
             NSUInteger successCount = 0;
             NSMutableArray<NSString *> *errors = [NSMutableArray new];

             for (DEResourceInfo *asset in assets) {
               NSURL *sourceURL = asset.urlsForType[@(DEResourceInfoURLTypeFile)];
               if (!sourceURL) {
                 [errors addObject:[NSString stringWithFormat:@"%@: Source file not found", asset.name ?: @"Unknown"]];
                 continue;
               }

               NSString *filename = sourceURL.lastPathComponent ?: @"Untitled";
               NSURL *destinationURL = [destinationDirectory URLByAppendingPathComponent:filename];

               NSUInteger counter = 1;
               NSString *destinationPath = destinationURL.path;
               while (destinationPath && [fileManager fileExistsAtPath:destinationPath]) {
                 NSString *baseName = [filename stringByDeletingPathExtension];
                 NSString *extension = [filename pathExtension];
                 NSString *newFilename = extension.length > 0
                   ? [NSString stringWithFormat:@"%@ %lu.%@", baseName, (unsigned long)counter, extension]
                   : [NSString stringWithFormat:@"%@ %lu", baseName, (unsigned long)counter];
                 destinationURL = [destinationDirectory URLByAppendingPathComponent:newFilename];
                 destinationPath = destinationURL.path;
                 counter++;
               }

               NSError *error = nil;
               if ([fileManager copyItemAtURL:sourceURL toURL:destinationURL error:&error]) {
                 successCount++;
               } else {
                 [errors addObject:[NSString
                                     stringWithFormat:@"%@: %@", asset.name ?: @"Unknown", error.localizedDescription]];
               }
             }

             if (errors.count == 0) {
               [weakSelf _showExportSuccess:successCount];
             } else if (successCount == 0) {
               NSString *errorMessage =
                 [NSString stringWithFormat:NSLocalizedString(@"Failed to export assets:\n%@",
                                                              @"Asset Manager - Multiple export errors"),
                                            [errors componentsJoinedByString:@"\n"]];
               [weakSelf _showExportError:errorMessage inWindow:window];
             } else {
               [weakSelf _showPartialExportSuccess:successCount failures:errors.count inWindow:window];
             }
           }];
}

- (void)_showExportSuccess:(NSUInteger)count
{
  NSString *message;
  if (count == 1) {
    message = NSLocalizedString(@"Exported 1 asset", @"Asset Manager - Export success singular");
  } else {
    message =
      [NSString stringWithFormat:NSLocalizedString(@"Exported %lu assets", @"Asset Manager - Export success plural"),
                                 (unsigned long)count];
  }
  if (_toastBlock) {
    _toastBlock(message, YES);
  }
}

- (void)_showPartialExportSuccess:(NSUInteger)successCount failures:(NSUInteger)failureCount inWindow:(NSWindow *)window
{
  NSString *message = [NSString stringWithFormat:NSLocalizedString(@"Exported %1$lu of %2$lu assets (%3$lu failed)",
                                                                   @"Asset Manager - Partial export success"),
                                                 (unsigned long)successCount,
                                                 (unsigned long)(successCount + failureCount),
                                                 (unsigned long)failureCount];
  if (_toastBlock) {
    _toastBlock(message, NO);
  }
}

- (void)_showExportError:(NSString *)message inWindow:(NSWindow *)window
{
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = NSLocalizedString(@"Export Failed", @"Asset Manager - Export error alert title");
  alert.informativeText = message;
  alert.alertStyle = NSAlertStyleWarning;
  [alert addButtonWithTitle:NSLocalizedString(@"OK", @"OK button")];
  [alert beginSheetModalForWindow:window completionHandler:nil];
}

@end
