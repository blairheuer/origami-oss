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

#import "DEPatchLoader.h"

#import <Common/DDocument.h>
#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DESystemDocument.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Log/DLog.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEFileMetadata.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceInfo.h>
#import <PatchLibraryCore/DEPatchLibrarySource.h>
#import <PatchLibraryCore/DEPatchLibrarySourceType.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DLeakDetector.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>
#import <Utils/NSFileWrapper+PathDictionary.h>
#import <Utils/NSURL+TempDirectory.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchLoader {
  dispatch_group_t _loadPatchesGroup;
  dispatch_queue_t _consistencyQueue;
  dispatch_queue_t _loadQueue;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _consistencyQueue = dispatch_queue_create("com.facebook.Diamond.DEPatchLoader.consistency", DISPATCH_QUEUE_SERIAL);
  dispatch_set_target_queue(_consistencyQueue, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0));

  _loadQueue = dispatch_queue_create("com.facebook.Diamond.DEPatchLoader.load", DISPATCH_QUEUE_SERIAL);
  dispatch_set_target_queue(_loadQueue, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0));
  DEMarkQueue(_consistencyQueue);
  return self;
}

+ (NSArray<NSURL *> *)findPatchURLsInDirectory:(NSURL *)directory
{
  NSDirectoryEnumerator *dirEnumerator =
    [[NSFileManager defaultManager] enumeratorAtURL:directory
                         includingPropertiesForKeys:@[ NSURLNameKey, NSURLIsDirectoryKey ]
                                            options:NSDirectoryEnumerationSkipsHiddenFiles
                                       errorHandler:^BOOL(NSURL *url, NSError *error) {
                                         DECReportMustFix(@"%@ error: %@", NSStringFromSelector(_cmd), error);
                                         return YES;
                                       }];

  NSMutableArray<NSURL *> *patchFileURLs = [NSMutableArray array];

  for (NSURL *theURL in dirEnumerator) {
    if ([DDocument fileExtensionIsValidOrigamiStudioDocument:theURL.pathExtension]) {
      [patchFileURLs addObject:theURL];
      [dirEnumerator skipDescendants];
    }
  }
  return patchFileURLs;
}

- (void)loadPatchDirectory:(NSURL *)directory
                fromSource:(DEPatchLibrarySource *)source
                completion:(void (^)(NSArray<DEPatchLibraryMain *> *mainLibraries,
                                     NSArray<NSError *> *errors,
                                     DESystemInfoModel *systemInfo,
                                     NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsByURL,
                                     NSDictionary<NSURL *, DEFileMetadata *> *metadataByURL))completion
{
  dispatch_group_t group = dispatch_group_create();
  dispatch_semaphore_t sema = dispatch_semaphore_create(1);

  NSMutableArray<DEPatchLibraryMain *> *results = [NSMutableArray array];
  NSMutableArray<NSError *> *errors = [NSMutableArray array];
  NSMutableDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsByURL = [NSMutableDictionary dictionary];
  NSMutableDictionary<NSURL *, DEFileMetadata *> *metadataByURL = [NSMutableDictionary dictionary];

  // Check if this is a system and look information about the system for later consumption
  DESystemInfoModel *systemInfo = nil;
  if ([directory.pathExtension isEqualToString:DSystemDocumentFileExtension]) {
    systemInfo = [DESystemInfoModel systemInfoModelForSystemAtURL:directory];
  }
  NSArray<NSURL *> *patches = [DEPatchLoader findPatchURLsInDirectory:directory];
  for (NSURL *patchURL in patches) {
    dispatch_group_enter(group);
    [self deserializeLibraryPatch:patchURL
                       fromSource:source
                       completion:^(
                         NSArray<DEPatchLibraryMain *> *libraryMains, DEFileMetadata *metadata, NSError *error2) {
                         dispatch_semaphore_wait(sema, DISPATCH_TIME_FOREVER);
                         if (metadata) {
                           metadataByURL[patchURL] = metadata;
                         }
                         if (libraryMains.count) {
                           libraryMainsByURL[patchURL] = libraryMains;
                           [results addObjectsFromArray:libraryMains];
                         } else {
                           DECReportWarning(@"Error loading patch %@: %@", patchURL, error2);
                           [errors addObject:error2];
                         }

                         dispatch_semaphore_signal(sema);
                         dispatch_group_leave(group); // Done loading patch
                       }];
  }

  dispatch_group_notify(group, _consistencyQueue, ^{
    completion(results, errors, systemInfo, libraryMainsByURL, metadataByURL);
  });
}

- (void)loadSystemDocumentAtURL:(NSURL *)URL
                     completion:(void (^)(DEPatchLibrarySource *source,
                                          DESystemInfoModel *systemModel,
                                          NSArray<DEPatchLibraryMain *> *libraryMains,
                                          NSArray<NSError *> *errors))completion
{
  NSString *const sourceName = [DESystemInfoModel nameFromSystemInfoModelForSystemAtURL:URL]
    ?: URL.path.lastPathComponent.stringByDeletingPathExtension;

  DEPatchLibrarySource *source = [DEPatchLibrarySource sourceWithName:sourceName
                                                              baseURL:URL
                                                           sourceType:DEPatchLibrarySourceTypeShared];

  auto __weak weakSelf = self;
  [self loadPatchDirectory:source.baseURL
                fromSource:source
                completion:^(NSArray<DEPatchLibraryMain *> *mainLibraries,
                             NSArray<NSError *> *errors,
                             DESystemInfoModel *systemInfo,
                             NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsByURL,
                             NSDictionary<NSURL *, DEFileMetadata *> *metadataByURL) {
                  if (auto strongSelf = weakSelf) {
                    DECReportMustFixIfNotOnMarkedQueue(strongSelf->_consistencyQueue);

                    NSMutableDictionary<NSNumber *, NSArray<NSString *> *> *patchNamesByVersion =
                      [NSMutableDictionary new];
                    for (NSURL *url in libraryMainsByURL) {
                      DEFileMetadata *metadata = [metadataByURL objectForKey:url];
                      NSArray<DEPatchLibraryMain *> *patches = [libraryMainsByURL objectForKey:url];
                      NSNumber *version = @(metadata.compatibilityVersion);
                      NSMutableArray<NSString *> *patchNames = [NSMutableArray new];
                      for (DEPatchLibraryMain *patch in patches) {
                        [patchNames addObject:patch.libraryInfo.name];
                      }

                      [patchNamesByVersion setObject:patchNames forKey:version];
                    }
                    dispatch_async(dispatch_get_main_queue(), ^() {
                      completion(source, systemInfo, mainLibraries, errors);
                    });
                  }
                }];
}

- (void)loadPatchSources:(NSArray<DEPatchLibrarySource *> *)sources
              verboseLog:(BOOL)verboseLog
          withCompletion:(nullable DEPatchLoadCompletion)completion
         finalCompletion:(void (^)(void)_Nullable)finalCompletion
{
  _loadPatchesGroup = dispatch_group_create();
#if !PATCH_LOADER_SKIP_ALL_NON_NATIVE_PATCHES

  // Results are written to this dictionary.
  // Access is protected by _consistencyQueue
  __block NSMutableDictionary<DEPatchLibrarySource *, NSArray<DEPatchLibraryMain *> *> *libraryMainsBySource =
    [NSMutableDictionary dictionary];
  __block NSMutableDictionary<DEPatchLibrarySource *, DESystemInfoModel *> *systemInfoBySource =
    [NSMutableDictionary dictionary];
  __block NSMutableDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsBySourceURL =
    [NSMutableDictionary dictionary];
  __block NSMutableDictionary<NSURL *, DEFileMetadata *> *metadataBySourceURL = [NSMutableDictionary dictionary];
  NSMutableSet<NSNumber *> *loadedPatchesIdentifiers = [NSMutableSet set];

  void (^processSourcePatches)(DEPatchLibrarySource *,
                               NSArray<DEPatchLibraryMain *> *,
                               NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *,
                               NSDictionary<NSURL *, DEFileMetadata *> *) =
    ^(DEPatchLibrarySource *source,
      NSArray<DEPatchLibraryMain *> *libraryMains,
      NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsByURL,
      NSDictionary<NSURL *, DEFileMetadata *> *metadataByURL) {
      // Filter out any patches that exist with the same identifier
      [libraryMainsBySourceURL addEntriesFromDictionary:libraryMainsByURL];
      [metadataBySourceURL addEntriesFromDictionary:metadataByURL];
      NSMutableArray<DEPatchLibraryMain *> *mutableLibraryMains = [libraryMains mutableCopy];
      for (DEPatchLibraryMain *m in libraryMains) {
        if (verboseLog) {
          DCLogDebug(@"Loaded main: %@", m.libraryInfo.prototype);
        }
        if ([loadedPatchesIdentifiers containsObject:@(m.main.identifier)]) {
          DCLogDebug(@"Duplicate patches found with same identifier: %llu (%@) - Skipping",
                     m.main.identifier,
                     m.externalComponent ? m.externalComponent.component.name : @"");
          [mutableLibraryMains removeObject:m];
        }
        [loadedPatchesIdentifiers addObject:@(m.main.identifier)];
      }

      // Append the patches to the loaded map
      NSArray<DEPatchLibraryMain *> *current = libraryMainsBySource[source] ?: @[];
      libraryMainsBySource[source] = [current arrayByAddingObjectsFromArray:mutableLibraryMains];

      // Copy everything we need in the dispatch_async so it doesn't get overwritten.
      NSDictionary<DEPatchLibrarySource *, NSArray<DEPatchLibraryMain *> *> *libraryMainsBySourceResult =
        [libraryMainsBySource copy];
      NSDictionary<DEPatchLibrarySource *, DESystemInfoModel *> *systemInfoBySourceResult = [systemInfoBySource copy];
      NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsBySourceURLsResult =
        [libraryMainsBySourceURL copy];
      NSDictionary<NSURL *, DEFileMetadata *> *metadataBySourceURLsResult = [metadataBySourceURL copy];

      // Call completion block on main.
      dispatch_async(dispatch_get_main_queue(), ^{
        if (completion) {
          if (verboseLog) {
            DCLogDebug(@"Calling completion block");
          }
          completion(libraryMainsBySourceResult,
                     systemInfoBySourceResult,
                     libraryMainsBySourceURLsResult,
                     metadataBySourceURLsResult);
        }
      });

      // Reset for the next source.
      libraryMainsBySource = [NSMutableDictionary new];
      libraryMainsBySourceURL = [NSMutableDictionary new];
      systemInfoBySource = [NSMutableDictionary new];
    };

  for (DEPatchLibrarySource *source in sources) {
    if (verboseLog) {
      DLogDebug(@"Loading patch source: %@ with baseURL: %@", source, source.baseURL);
    }
    if (source.baseURL == nil) {
      continue; // Do not load if no baseURL specified
    }

    dispatch_group_enter(_loadPatchesGroup);
    [self loadPatchDirectory:source.baseURL
                  fromSource:source
                  completion:^(NSArray<DEPatchLibraryMain *> *libraryMains,
                               NSArray<NSError *> *errors,
                               DESystemInfoModel *systemInfo,
                               NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *libraryMainsByURL,
                               NSDictionary<NSURL *, DEFileMetadata *> *metadataByURL) {
                    DECReportMustFixIfNotOnMarkedQueue(self->_consistencyQueue);

                    if (systemInfo) {
                      systemInfoBySource[source] = systemInfo;
                    }

                    processSourcePatches(source, libraryMains, libraryMainsByURL, metadataByURL);

                    dispatch_group_leave(self->_loadPatchesGroup);
                  }];
  }
#endif

  // After patches loaded
  dispatch_group_notify(_loadPatchesGroup, dispatch_get_main_queue(), ^{
    // Purposely retain self until completion
    self->_loadPatchesGroup = nil;

    if (finalCompletion) {
      if (verboseLog) {
        DCLogDebug(@"Calling final completion block");
      }
      finalCompletion();
    }
  });
}

// This creates a NEW engine bridge every single time you call it. We get a new engine bridge for
// loading each patch currently. Apparently we used to use the same one repeatedly, but it was
// slower as there must have been accumulation within the engine.
//
// We must use a different cache directory for each engine so that each patch gets its own cache
// directory, since they can contain resources with the same identifier (as a document could be
// duplicated and then saved as multiple components) and we load them into cache on multiple
// threads and will have race conditions where files are overwritten when read otherwise. If you
// fix this to not have multiple engines, you must fix the resource loading to not be thread safe.
// Create an engine bridge which will contain its own engine.
- (void)deserializeComposition:(NSURL *)libraryPatch
                    completion:
                      (void (^)(DEFileMetadata *_Nullable fileMetadata,
                                DEComposition *_Nullable composition,
                                DEDeviceInfo *_Nullable device,
                                DIdentifierDictionary<DEValue *> *_Nullable rootValues,
                                DIdentifierDictionary<DEResourceInfo *> *_Nullable rootResources,
                                NSDictionary<NSString *, DEComponentAndValues *> *_Nullable documentComponentsAndValues,
                                NSDictionary<NSString *, DEStyledSystemInfo *> *_Nullable systemStyles,
                                NSError *error))completion
{
  auto __weak weakSelf = self;
  dispatch_sync(_consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    auto otherQueue = strongSelf->_consistencyQueue;
    dispatch_async(_loadQueue, ^{
      __block DEEngineBridge *temporaryEngine = [DEEngineBridge newForPatchLoading];

      // Create a document object (this doesn't load the data)
      NSString *documentType = [DDocument documentTypeForFileExtension:libraryPatch.pathExtension];
      NSError *loadError;
      DDocument *document = [[DDocument alloc] initWithContentsOfURL:libraryPatch
                                                            fileType:documentType
                                                               error:&loadError];
      if (!document || loadError) {
        completion(nil, nil, nil, nil, nil, nil, nil, loadError);
        return;
      }

      // See if we need to copy this document to a temp location for reading
      NSURL *documentURL = libraryPatch;
      NSURL *tempURL;
      if ([documentType isEqualToString:DOrigamiDocumentType]) {
        tempURL = [DDocument randomTempURLForWriting];
        NSError *writeError;
        if (![document writeDiamondBundleToURL:tempURL error:&writeError] || writeError) {
          completion(nil, nil, nil, nil, nil, nil, nil, writeError);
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

      // Create a custom cache directory for each engine. See comment in docblock.
      NSURL *cacheDirectory = [NSURL randomTempDirWithError:nil];
      if (cacheDirectory) {
        [temporaryEngine setResourceCachePath:cacheDirectory completion:NULL];
      } else {
        DECReportMustFix(@"Failed to create cache directory for patch loader");
      }

      [temporaryEngine
        loadFromSerializedRepresentation:serialized
                            documentType:documentType
                             resetOnLoad:NO
            additionalForcedUpgradeBlock:nil
                          withCompletion:^(
                            DEFileMetadata *metadata,
                            DEComposition *composition,
                            DEDeviceInfo *device,
                            DIdentifierDictionary<DEValue *> *rootValues,
                            DIdentifierDictionary<DEResourceInfo *> *rootResources,
                            NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                            NSDictionary<NSString *, DEStyledSystemInfo *> *systemStyles,
                            NSDictionary<id, id> *_Nullable oldEditorData,
                            NSArray<NSError *> *warnings,
                            NSError *error) {
                            DECReportMustFixIfMainThread();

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

                            dispatch_async(otherQueue, ^{
                              completion(metadata,
                                         composition,
                                         device,
                                         rootValues,
                                         rootResources,
                                         documentComponentsAndValues,
                                         systemStyles,
                                         error);

                              // This just retains the temporary engine so it lives this long.
                              temporaryEngine = nil;
                            });
                          }];
    });
  });
}

- (void)deserializeLibraryPatch:(NSURL *)libraryPatch
                     fromSource:(DEPatchLibrarySource *)source
                     completion:(void (^)(NSArray<DEPatchLibraryMain *> *libraryMains,
                                          DEFileMetadata *metadata,
                                          NSError *error))completion
{
  [self deserializeComposition:libraryPatch
                    completion:^(DEFileMetadata *metadata,
                                 DEComposition *composition,
                                 DEDeviceInfo *device,
                                 DIdentifierDictionary<DEValue *> *rootValues,
                                 DIdentifierDictionary<DEResourceInfo *> *rootResources,
                                 NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                                 NSDictionary<NSString *, DEStyledSystemInfo *> *systemStyles,
                                 NSError *error) {
                      NSArray<DEPatchLibraryMain *> *components = @[];
                      if (!error) {
                        // This assumes that there is only one main component and that it is stored in root.
                        if (DEComponent *root = DESafeCastToClass(composition.root, DEComponent)) {
                          DEComponentAndValues *rootComponent =
                            [[DEComponentAndValues alloc] initWithMain:root
                                                          staticValues:rootValues
                                                             resources:rootResources];

                          DEExternalComponent *externalComponent =
                            [[DEExternalComponent alloc] initWithContainer:rootComponent
                                                         localDependencies:documentComponentsAndValues
                                                      externalDependencies:composition.legacyExternalComponents];

                          DEPatchLibraryMain *patchLibraryMain =
                            [[DEPatchLibraryMain alloc] initWithSystemComponent:externalComponent fromSource:source];
                          components = @[ patchLibraryMain ];
                        } else {
                          DECReportMustFix(@"Loaded a component with the wrong runtime type. Prototype: %@",
                                           composition.root.prototype);
                          error = [NSError invalidCompositionError];
                        }
                      }

                      completion(components, metadata, error);
                    }];
}

@end

NS_ASSUME_NONNULL_END
