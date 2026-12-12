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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class NSURL;

@interface DEDocumentUpdater : NSObject

D_INIT_AND_NEW_UNAVAILABLE
+ (instancetype)sharedInstance;

- (void)recordLibraryURLForUpdate:(NSURL *)library patchURL:(NSURL *)patch;

- (BOOL)needsUpdateWithLibraryPath:(NSURL *)url error:(NSError **)outError;

- (void)update:(NSString *)libraryPath completionHandler:(void (^)(NSError *_Nullable error))completionHandler;

@end

NS_ASSUME_NONNULL_END
