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

#import <Model/DIdentifierMutableDictionary.h>

// Enable to avoid loading any non-native patches from all sources to reduce memory for profiling.
#define PATCH_LOADER_SKIP_ALL_NON_NATIVE_PATCHES 0

@class DEComponentAndValues;
@class DEComposition;
@class DEDeviceInfo;
@class DEFileMetadata;
@class DEPatchLibraryMain;
@class DEPatchLibrarySource;
@class DEResourceInfo;
@class DEStyledSystemInfo;
@class DESystemInfoModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEPatchLoadCompletion)(
  NSDictionary<DEPatchLibrarySource *, NSArray<DEPatchLibraryMain *> *> *mainsBySource,
  NSDictionary<DEPatchLibrarySource *, DESystemInfoModel *> *systemInfoBySource,
  NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> *mainsByURLSource,
  NSDictionary<NSURL *, DEFileMetadata *> *metadataByURLSource);

@interface DEPatchLoader : NSObject

// Patches are loaded from the sources recursively by URL
- (void)loadPatchSources:(NSArray<DEPatchLibrarySource *> *)sources
              verboseLog:(BOOL)verboseLog
          withCompletion:(nullable DEPatchLoadCompletion)completion
         finalCompletion:(void (^)(void)_Nullable)finalCompletion;

/**
 This is the canonical way of deserializing the contents of .origami or .diamond file.

 For now this is meant to be used as a read-only way of getting the contents of a file.
 if the file is stored in a older file version, this method takes care of migration the data.
 The returned file metadata includes the version of the stored file.

 If that is not the latest version this file needs to be migrated and saved. See DEDocumentUpdater.

 The completion block gets called in the global concurrent queue.

 @param compositionUrl the file URL of .origami or .diamond file to open
 */
- (void)deserializeComposition:(NSURL *)compositionUrl
                    completion:
                      (void (^)(DEFileMetadata *_Nullable fileMetadata,
                                DEComposition *_Nullable composition,
                                DEDeviceInfo *_Nullable device,
                                DIdentifierDictionary<DEValue *> *_Nullable rootValues,
                                DIdentifierDictionary<DEResourceInfo *> *_Nullable rootResources,
                                NSDictionary<NSString *, DEComponentAndValues *> *_Nullable documentComponentsAndValues,
                                NSDictionary<NSString *, DEStyledSystemInfo *> *_Nullable systemStyles,
                                NSError *error))completion;

- (void)loadSystemDocumentAtURL:(NSURL *)URL
                     completion:(void (^)(DEPatchLibrarySource *source,
                                          DESystemInfoModel *systemModel,
                                          NSArray<DEPatchLibraryMain *> *libraryMains,
                                          NSArray<NSError *> *errors))completion;

- (void)deserializeLibraryPatch:(NSURL *)libraryPatch
                     fromSource:(DEPatchLibrarySource *)librarySource
                     completion:(void (^)(NSArray<DEPatchLibraryMain *> *libraryMains,
                                          DEFileMetadata *metadata,
                                          NSError *error))completion;

+ (NSArray<NSURL *> *)findPatchURLsInDirectory:(NSURL *)directory;

@end

NS_ASSUME_NONNULL_END
