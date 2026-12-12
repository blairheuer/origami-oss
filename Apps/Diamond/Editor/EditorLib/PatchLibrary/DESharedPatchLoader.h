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
#import <Utils/DDefines.h>

typedef void (^DESharedPatchLoaderCompletion)(void);

typedef void (^DEFoundOutdatedPatchCompletion)(BOOL outdatedPatchesFound);

@class DESharedStyledSystems;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const DESharedPatchLoadCompleteNotification;

D_FINAL_CLASS
@interface DESharedPatchLoader : NSObject <DESharedPatchLoaderSwiftBridge>

+ (instancetype)sharedLoader;

D_INIT_AND_NEW_UNAVAILABLE;

/**
 Are we loading the .origami files in User directories or from things like Design Pack?
 */
@property (nonatomic, readonly, assign) BOOL loadingSources;

@property (nonatomic, readonly, copy) DESharedStyledSystems *sharedStyledSystems;

- (void)loadPatchesWithCompletion:(nullable DESharedPatchLoaderCompletion)completion
             foundOutdatedPatches:(nullable DEFoundOutdatedPatchCompletion)outdatedPatchesFound;

- (void)loadSystemDocumentAtURL:(NSURL *)URL completion:(void (^_Nullable)(NSArray<NSError *> *errors))completion;

@end

NS_ASSUME_NONNULL_END
