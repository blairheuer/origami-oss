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

#import <LibraryPreferencePane/LibraryPreferencePane-Swift.h>
#import <PatchLibraryCore/DEPatchLibrarySourceType.h>

@class DEPatchLibrarySource;
@class DESystemLookup;

/**
 The only responsability of DESharedPatchLibrary is to keep track of the patch sources.

 Some sources are well-known, others are configurable by the user in Preferences.
 */
@interface DESharedPatchLibrary : NSObject <DEPatchLibrarySwiftBridge>

+ (instancetype)sharedLibrary;

// Sources

- (NSArray<DEPatchLibrarySource *> *)currentSources;

// The source to which builtins are attributed
- (DEPatchLibrarySource *)builtinSource;
- (void)ignoreSourceFromDirectoryURL:(NSURL *)url;

- (BOOL)addLocalSourceWithBaseURL:(NSURL *)url;
- (void)removeLocalSourceWithBaseURL:(NSURL *)url;

- (void)setComponentStoreSourcesWithBaseURLs:(NSArray<NSURL *> *)urls;
- (BOOL)addComponentStoreSourceWithBaseURL:(NSURL *)url;
- (void)removeComponentStoreSourceWithBaseURL:(NSURL *)url;

- (void)checkForUserSourcesUpdatesOfType:(DEPatchLibrarySourceType)type
                            systemLookup:(DESystemLookup *)systemLookup
                              completion:(void (^)(NSUInteger newVersionsAvailable,
                                                   NSArray<NSError *> *_Nullable errors))completion;

@property (nonatomic, copy) DEPatchLibrarySource *userSource;

@end
