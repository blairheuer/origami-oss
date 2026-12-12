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

#import "DEComponentStoreLibrary.h"

#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <ComponentStoreModel/DEComponentStoreLibraryVersion.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentStoreLibrary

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
                  bannerImageURL:(nullable NSURL *)bannerImageURL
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
    _isPublished = isPublished;
    _name = [name copy];
    _descMarkdown = [descMarkdown copy];
    _tagline = [tagline copy];
    _author = [author copy];
    _canEdit = canEdit;
    _versions = [versions copy];
    _categories = [categories copy];
    _iconImageURL = [iconImageURL copy];
    _bannerImageURL = [bannerImageURL copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEComponentStoreLibrary class]]) {
    return NO;
  }
  DEComponentStoreLibrary *other = object;
  return DEModelObjectsEqual(_systemID, other->_systemID) && _isPublished == other->_isPublished &&
    DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_descMarkdown, other->_descMarkdown) &&
    DEModelObjectsEqual(_tagline, other->_tagline) && DEModelObjectsEqual(_author, other->_author) &&
    _canEdit == other->_canEdit && DEModelObjectsEqual(_versions, other->_versions) &&
    DEModelObjectsEqual(_categories, other->_categories) && DEModelObjectsEqual(_iconImageURL, other->_iconImageURL) &&
    DEModelObjectsEqual(_bannerImageURL, other->_bannerImageURL);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _systemID.hash);
  hash = DEModelHashCombine(hash, _isPublished);
  hash = DEModelHashCombine(hash, _name.hash);
  hash = DEModelHashCombine(hash, _descMarkdown.hash);
  hash = DEModelHashCombine(hash, _tagline.hash);
  hash = DEModelHashCombine(hash, _author.hash);
  hash = DEModelHashCombine(hash, _canEdit);
  hash = DEModelHashCombine(hash, _versions.hash);
  hash = DEModelHashCombine(hash, _categories.hash);
  hash = DEModelHashCombine(hash, _iconImageURL.hash);
  return DEModelHashCombine(hash, _bannerImageURL.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t systemID: %@; \n\t isPublished: %d; \n\t name: %@; \n\t descMarkdown: %@; \n\t tagline: %@; \n\t author: %@; \n\t canEdit: %d; \n\t versions: %@; \n\t categories: %@; \n\t iconImageURL: %@; \n\t bannerImageURL: %@; \n",
      [super description],
      _systemID,
      _isPublished,
      _name,
      _descMarkdown,
      _tagline,
      _author,
      _canEdit,
      _versions,
      _categories,
      _iconImageURL,
      _bannerImageURL];
}

@end

NS_ASSUME_NONNULL_END
