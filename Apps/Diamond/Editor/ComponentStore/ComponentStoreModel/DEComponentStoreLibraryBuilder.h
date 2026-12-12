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

@class DEComponentStoreLibrary;
@class DEComponentStoreLibraryVersion;
@class DEComponentStoreCategoryModel;

NS_ASSUME_NONNULL_BEGIN

@interface DEComponentStoreLibraryBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)componentStoreLibraryFromExistingComponentStoreLibrary:
  (DEComponentStoreLibrary *)existingComponentStoreLibrary;

- (instancetype)initWithSystemID:(NSString *)systemID
                            name:(NSString *)name
                         tagline:(NSString *)tagline
                          author:(NSString *)author
                        versions:(NSArray<DEComponentStoreLibraryVersion *> *)versions
                      categories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categories;

- (DEComponentStoreLibrary *)build;

- (instancetype)withSystemID:(NSString *)systemID;

- (instancetype)withIsPublished:(BOOL)isPublished;

- (instancetype)withName:(NSString *)name;

- (instancetype)withDescMarkdown:(nullable NSString *)descMarkdown;

- (instancetype)withTagline:(NSString *)tagline;

- (instancetype)withAuthor:(NSString *)author;

- (instancetype)withCanEdit:(BOOL)canEdit;

- (instancetype)withVersions:(NSArray<DEComponentStoreLibraryVersion *> *)versions;

- (instancetype)withCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categories;

- (instancetype)withIconImageURL:(nullable NSURL *)iconImageURL;

- (instancetype)withBannerImageURL:(nullable NSURL *)bannerImageURL;

@end

NS_ASSUME_NONNULL_END
