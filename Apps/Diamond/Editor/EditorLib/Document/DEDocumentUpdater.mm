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

#import "DEDocumentUpdater.h"

#import <Common/DDocument.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DLeakDetector.h>
#import <Utils/NSFileWrapper+PathDictionary.h>
#import <Utils/NSURL+TempDirectory.h>
#import <diamond/foundation/defs.h>

@implementation DEDocumentUpdater {
  NSDictionary *_filesToUpdateForLibrary;
}

+ (instancetype)sharedInstance
{
  static DEDocumentUpdater *sharedInstance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[DEDocumentUpdater alloc] initSharedInstance];
  });
  return sharedInstance;
}

- (instancetype)initSharedInstance
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _filesToUpdateForLibrary = @{};

  return self;
}

- (nullable NSURL *)cacheDirectory
{
  NSError *error;
  NSURL *cacheDirectory = [NSURL randomTempDirWithError:&error];
  if (error) {
    DEReportMustFix(@"Failed to create cache directory for document updater: %@", error);
  }
  return cacheDirectory;
}

- (void)recordLibraryURLForUpdate:(NSURL *)library patchURL:(NSURL *)patch
{
  NSMutableArray *const existingPatches = library.path ? [_filesToUpdateForLibrary[library.path] mutableCopy] : @[];
  if (existingPatches != nil) {
    [existingPatches addObject:patch.path];
  }

  NSMutableDictionary *const updatedLibraries = [_filesToUpdateForLibrary mutableCopy];
  updatedLibraries[library.path] = existingPatches ? [existingPatches copy] : @[ patch.path ];
  _filesToUpdateForLibrary = [updatedLibraries copy];
}

- (void)_updateFileURL:(NSURL *)fileURL
               onQueue:(dispatch_queue_t)queue
            completion:(void (^)(NSError *_Nullable))completion
{
  if (!completion) {
    return;
  }

  dispatch_async(queue, ^{
    if (DEPreferences.makeBackups) {
      DEBackupOrigamiFileOlderThan(fileURL, diamond::OrigamiFileVersionCurrent);
    }

    // Create a document object (this doesn't load the data)
    NSString *documentType = [DDocument documentTypeForFileExtension:fileURL.pathExtension];
    NSError *loadError;
    DDocument *document = [[DDocument alloc] initWithContentsOfURL:fileURL fileType:documentType error:&loadError];
    if (!document || loadError) {
      completion(loadError);
      return;
    }

    // See if we need to copy this document to a temp location for reading
    NSURL *documentURL = fileURL;
    NSURL *tempURL;
    if ([documentType isEqualToString:DOrigamiDocumentType]) {
      tempURL = [DDocument randomTempURLForWriting];
      NSError *writeError;
      if (![document writeDiamondBundleToURL:tempURL error:&writeError] || writeError) {
        completion(writeError);
        return;
      }

      documentURL = tempURL;
    }

    // Load the whole file
    NSError *e;
    NSFileWrapper *fileWrapper = [[NSFileWrapper alloc] initWithURL:documentURL
                                                            options:NSFileWrapperReadingImmediate
                                                              error:&e];
    if (![fileWrapper isDirectory]) {
      return;
    }

    NSDictionary *serialized = [fileWrapper recursiveTransformToSerializedWithBaseURL:documentURL];

    NSURL *resourcesPath = [self cacheDirectory];
    DEEngineBridge *temporaryEngine = [DEEngineBridge newForPatchLoading];
    if (resourcesPath) {
      [temporaryEngine setResourceCachePath:resourcesPath completion:NULL];
    }

    [temporaryEngine
      loadFromSerializedRepresentation:serialized
                          documentType:documentType
                           resetOnLoad:YES
          additionalForcedUpgradeBlock:nil
                        withCompletion:^(DEFileMetadata *metadata,
                                         DEComposition *loadedComposition,
                                         DEDeviceInfo *device,
                                         DIdentifierDictionary<DEValue *> *rootValues,
                                         DIdentifierDictionary<DEResourceInfo *> *rootResources,
                                         NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                                         NSDictionary<NSString *, DEStyledSystemInfo *> *systemStyles,
                                         NSDictionary<id, id> *_Nullable oldEditorData,
                                         NSArray<NSError *> *warnings,
                                         NSError *error) {
                          if (!error) {
                            [temporaryEngine requestSerializedPatchForLibrary:nil
                              localDependencies:@{}
                              externalDependencies:@{}
                              fileMetadata:metadata
                              withCompletion:^(NSDictionary<NSString *, id> *newSerialized, NSError *serializeError) {
                                if (!newSerialized || serializeError) {
                                  DECReportWarning(@"Could not serialize file %@", serializeError);
                                  completion(serializeError);
                                  return;
                                }

                                // Convert into a document
                                DDocument *const updatedDocument = [[DDocument alloc]
                                  initWithSerialized:newSerialized
                                            fileType:documentType
                                   preferredFilename:document.preferredFilename
                                        documentInfo:document.info
                                   cacheDirectoryURL:resourcesPath
                                  existingDiamondURL:([documentType isEqualToString:DDiamondBundleDocumentType]
                                                        ? fileURL
                                                        : nil)existingOrigamiURL
                                                    :([documentType isEqualToString:DOrigamiDocumentType] ? fileURL
                                                                                                          : nil)];

                                NSError *writeDocumentError = nil;
                                if (![updatedDocument writeToURL:fileURL error:&writeDocumentError]) {
                                  DECReportWarning(@"failed to write to file %@", writeDocumentError);
                                }

                                // Make sure we clean up this file if it was written to a temporary location
                                if (tempURL) {
                                  NSError *cleanupError;
                                  if (![[NSFileManager defaultManager] removeItemAtURL:tempURL error:&cleanupError] ||
                                      cleanupError) {
                                    // Don't hard fail but log so we can tell if there's a problem
                                    DECReportWarning(@"Failed to cleanup temp file at %@ : %@",
                                                     tempURL,
                                                     cleanupError.localizedDescription);
                                  }
                                }

                                completion(writeDocumentError);
                                [DLeakDetector keepAliveUntilNowAndThenMonitorRelease:temporaryEngine];
                              }];
                          } else {
                            completion(error);
                          }
                        }];
  });
}

- (BOOL)needsUpdateWithLibraryPath:(NSURL *)url error:(NSError **)outError
{
  NSString *const libraryPath = url.path;
  return libraryPath ? [_filesToUpdateForLibrary[libraryPath] count] > 0 : false;
}

- (void)update:(NSString *)libraryPath completionHandler:(void (^)(NSError *_Nullable error))completionHandler
{
  __block NSError *err;
  if (![[NSFileManager defaultManager] fileExistsAtPath:libraryPath]) {
    NSString *fileNotFoundString = [NSString stringWithFormat:@"File not found at path: %@", libraryPath];
    auto userInfo = @{
      NSLocalizedDescriptionKey : fileNotFoundString,
    };
    err = [NSError errorWithDomain:@"com.facebook.origami.FileVersionUpdate" code:0 userInfo:userInfo];
    completionHandler(err);
    return;
  }

  NSDictionary *const patchesToUpdate = _filesToUpdateForLibrary[libraryPath];
  if (patchesToUpdate.count == 0) {
    NSString *patchesNotFoundErrorString = [NSString
      stringWithFormat:@"No outdated library files are found for library %@. Only these libraries need updating: %@",
                       libraryPath,
                       _filesToUpdateForLibrary.allKeys];
    auto userInfo = @{
      NSLocalizedDescriptionKey : patchesNotFoundErrorString,
    };
    err = [NSError errorWithDomain:@"com.facebook.origami.FileVersionUpdate" code:0 userInfo:userInfo];
    completionHandler(err);
    return;
  }

  dispatch_queue_t workQueue =
    dispatch_queue_create("com.facebook.origami.FileVersionUpdate", DISPATCH_QUEUE_CONCURRENT);
  dispatch_group_t group = dispatch_group_create();
  auto __weak weakSelf = self;
  __block BOOL success = YES;

  for (NSString *const patchPath in patchesToUpdate) {
    NSURL *const url = [NSURL fileURLWithPath:patchPath isDirectory:NO];
    dispatch_group_enter(group);
    [self _updateFileURL:url
                 onQueue:workQueue
              completion:^(NSError *_Nullable error) {
                if (error) {
                  success = NO;
                  err = error;
                }
                dispatch_group_leave(group);
              }];
  }

  dispatch_group_notify(group, dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      if (success) {
        NSMutableDictionary<NSString *, NSArray<NSString *> *> *filesToUpdateForLibraryMutable =
          [strongSelf->_filesToUpdateForLibrary mutableCopy];
        filesToUpdateForLibraryMutable[libraryPath] = nil;
        strongSelf->_filesToUpdateForLibrary = [filesToUpdateForLibraryMutable copy];
      }
    }
    completionHandler(err);
  });
}

@end
