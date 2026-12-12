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

#import <Utils/DDefines.h>

@class DEComponentStoreLibraryVersion;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEWelcomeWindowComponentModel : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *libraryID;
@property (nonatomic, readonly, copy) NSString *tagline;
@property (nullable, nonatomic, readonly, copy) NSURL *imageURL;
@property (nullable, nonatomic, readonly, copy) NSOrderedSet<NSString *> *tags;
@property (nonatomic, readonly, copy) NSString *npmName;
@property (nonatomic, readonly, copy) NSString *author;
@property (nonatomic, readonly) BOOL canEdit;
@property (nonatomic, readonly, copy) NSArray<DEComponentStoreLibraryVersion *> *versions;
@property (nonatomic, readonly, copy) NSString *lastUpdated;
@property (nullable, nonatomic, readonly, copy) NSString *markdown;
@property (nullable, nonatomic, readonly, copy) NSURL *bannerURL;
@property (nonatomic, readonly) BOOL isInstalled;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTitle:(NSString *)title
                    libraryID:(NSString *)libraryID
                      tagline:(NSString *)tagline
                     imageURL:(nullable NSURL *)imageURL
                         tags:(nullable NSOrderedSet<NSString *> *)tags
                      npmName:(NSString *)npmName
                       author:(NSString *)author
                      canEdit:(BOOL)canEdit
                     versions:(NSArray<DEComponentStoreLibraryVersion *> *)versions
                  lastUpdated:(NSString *)lastUpdated
                     markdown:(nullable NSString *)markdown
                    bannerURL:(nullable NSURL *)bannerURL
                  isInstalled:(BOOL)isInstalled NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
