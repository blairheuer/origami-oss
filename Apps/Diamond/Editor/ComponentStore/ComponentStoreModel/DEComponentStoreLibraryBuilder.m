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

#import "DEComponentStoreLibraryBuilder.h"

#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <ComponentStoreModel/DEComponentStoreLibrary.h>
#import <ComponentStoreModel/DEComponentStoreLibraryVersion.h>
#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentStoreLibraryBuilder {
  NSString *_systemID;
  BOOL _isPublished;
  NSString *_name;
  NSString *_Nullable _descMarkdown;
  NSString *_tagline;
  NSString *_author;
  BOOL _canEdit;
  NSArray<DEComponentStoreLibraryVersion *> *_versions;
  NSOrderedSet<DEComponentStoreCategoryModel *> *_categories;
  NSURL *_Nullable _iconImageURL;
  NSURL *_Nullable _bannerImageURL;
}

+ (instancetype)componentStoreLibraryFromExistingComponentStoreLibrary:
  (DEComponentStoreLibrary *)existingComponentStoreLibrary
{
  DEReportMustFixIfNil(existingComponentStoreLibrary, @"Expected `existingComponentStoreLibrary` to be non-nil");
  DEComponentStoreLibraryBuilder *builder = [[self alloc] initWithSystemID:existingComponentStoreLibrary.systemID
                                                                      name:existingComponentStoreLibrary.name
                                                                   tagline:existingComponentStoreLibrary.tagline
                                                                    author:existingComponentStoreLibrary.author
                                                                  versions:existingComponentStoreLibrary.versions
                                                                categories:existingComponentStoreLibrary.categories];
  builder->_isPublished = existingComponentStoreLibrary.isPublished;
  builder->_descMarkdown = [existingComponentStoreLibrary.descMarkdown copy];
  builder->_canEdit = existingComponentStoreLibrary.canEdit;
  builder->_iconImageURL = [existingComponentStoreLibrary.iconImageURL copy];
  builder->_bannerImageURL = [existingComponentStoreLibrary.bannerImageURL copy];
  return builder;
}

- (instancetype)initWithSystemID:(NSString *)systemID
                            name:(NSString *)name
                         tagline:(NSString *)tagline
                          author:(NSString *)author
                        versions:(NSArray<DEComponentStoreLibraryVersion *> *)versions
                      categories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categories
{
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(tagline, @"Expected `tagline` to be non-nil");
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  DEReportMustFixIfNil(versions, @"Expected `versions` to be non-nil");
  DEReportMustFixIfNil(categories, @"Expected `categories` to be non-nil");
  self = [super init];
  if (self) {
    _systemID = [systemID copy];
    _name = [name copy];
    _tagline = [tagline copy];
    _author = [author copy];
    _versions = [versions copy];
    _categories = [categories copy];
  }
  return self;
}

- (DEComponentStoreLibrary *)build
{
  return [[DEComponentStoreLibrary alloc] initWithSystemID:_systemID
                                               isPublished:_isPublished
                                                      name:_name
                                              descMarkdown:_descMarkdown
                                                   tagline:_tagline
                                                    author:_author
                                                   canEdit:_canEdit
                                                  versions:_versions
                                                categories:_categories
                                              iconImageURL:_iconImageURL
                                            bannerImageURL:_bannerImageURL];
}

- (instancetype)withSystemID:(NSString *)systemID
{
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  _systemID = [systemID copy];
  return self;
}

- (instancetype)withIsPublished:(BOOL)isPublished
{
  _isPublished = isPublished;
  return self;
}

- (instancetype)withName:(NSString *)name
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  _name = [name copy];
  return self;
}

- (instancetype)withDescMarkdown:(nullable NSString *)descMarkdown
{
  _descMarkdown = [descMarkdown copy];
  return self;
}

- (instancetype)withTagline:(NSString *)tagline
{
  DEReportMustFixIfNil(tagline, @"Expected `tagline` to be non-nil");
  _tagline = [tagline copy];
  return self;
}

- (instancetype)withAuthor:(NSString *)author
{
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  _author = [author copy];
  return self;
}

- (instancetype)withCanEdit:(BOOL)canEdit
{
  _canEdit = canEdit;
  return self;
}

- (instancetype)withVersions:(NSArray<DEComponentStoreLibraryVersion *> *)versions
{
  DEReportMustFixIfNil(versions, @"Expected `versions` to be non-nil");
  _versions = [versions copy];
  return self;
}

- (instancetype)withCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categories
{
  DEReportMustFixIfNil(categories, @"Expected `categories` to be non-nil");
  _categories = [categories copy];
  return self;
}

- (instancetype)withIconImageURL:(nullable NSURL *)iconImageURL
{
  _iconImageURL = [iconImageURL copy];
  return self;
}

- (instancetype)withBannerImageURL:(nullable NSURL *)bannerImageURL
{
  _bannerImageURL = [bannerImageURL copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
