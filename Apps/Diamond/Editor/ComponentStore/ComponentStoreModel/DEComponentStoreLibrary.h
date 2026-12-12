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
@class DEComponentStoreCategoryModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * A component store library.
 */
D_FINAL_CLASS
@interface DEComponentStoreLibrary : NSObject <NSCopying>

/**
 * The unique identifier of the library. (old: npm name, new: uuid)
 */
@property (nonatomic, readonly, copy) NSString *systemID;
/**
 * Boolean denoting whether the library is marked as published on the server (i.e., it is a valid library).
 */
@property (nonatomic, readonly) BOOL isPublished;
@property (nonatomic, readonly, copy) NSString *name;
/**
 * The long description of the library, using markdown.
 */
@property (nullable, nonatomic, readonly, copy) NSString *descMarkdown;
/**
 * Short description of the library. Used in the header for the details page in the Store. Maximum 30 characters.
 */
@property (nonatomic, readonly, copy) NSString *tagline;
@property (nonatomic, readonly, copy) NSString *author;
@property (nonatomic, readonly) BOOL canEdit;
/**
 * Versions of this library from newest to oldest.
 */
@property (nonatomic, readonly, copy) NSArray<DEComponentStoreLibraryVersion *> *versions;
/**
 * The categories that this Component Library is associated with. As of this writing (Q1 2023), this array will contain at most one item.
 */
@property (nonatomic, readonly, copy) NSOrderedSet<DEComponentStoreCategoryModel *> *categories;
@property (nullable, nonatomic, readonly, copy) NSURL *iconImageURL;
@property (nullable, nonatomic, readonly, copy) NSURL *bannerImageURL;

D_INIT_AND_NEW_UNAVAILABLE

/**
 * @param systemID The unique identifier of the library. (old: npm name, new: uuid)
 * @param isPublished Boolean denoting whether the library is marked as published on the server (i.e., it is a valid library).
 * @param descMarkdown The long description of the library, using markdown.
 * @param tagline Short description of the library. Used in the header for the details page in the Store. Maximum 30 characters.
 * @param versions Versions of this library from newest to oldest.
 * @param categories The categories that this Component Library is associated with. As of this writing (Q1 2023), this array will contain at most one item.
 */
- (instancetype)initWithSystemID:(NSString *)systemID
                     isPublished:(BOOL)isPublished
                            name:(NSString *)name
                    descMarkdown:(nullable NSString *)descMarkdown
                         tagline:(NSString *)tagline
                          author:(NSString *)author
                         canEdit:(BOOL)canEdit
                        versions:(NSArray<DEComponentStoreLibraryVersion *> *)versions
                      categories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categories
                    iconImageURL:(nullable NSURL *)iconImageURL
                  bannerImageURL:(nullable NSURL *)bannerImageURL NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
