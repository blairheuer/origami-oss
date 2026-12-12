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

#import "DEWelcomeWindowComponentModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowComponentModel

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
                  isInstalled:(BOOL)isInstalled
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(libraryID, @"Expected `libraryID` to be non-nil");
  DEReportMustFixIfNil(tagline, @"Expected `tagline` to be non-nil");
  DEReportMustFixIfNil(npmName, @"Expected `npmName` to be non-nil");
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  DEReportMustFixIfNil(versions, @"Expected `versions` to be non-nil");
  DEReportMustFixIfNil(lastUpdated, @"Expected `lastUpdated` to be non-nil");
  self = [super init];
  if (self) {
    _title = [title copy];
    _libraryID = [libraryID copy];
    _tagline = [tagline copy];
    _imageURL = [imageURL copy];
    _tags = [tags copy];
    _npmName = [npmName copy];
    _author = [author copy];
    _canEdit = canEdit;
    _versions = [versions copy];
    _lastUpdated = [lastUpdated copy];
    _markdown = [markdown copy];
    _bannerURL = [bannerURL copy];
    _isInstalled = isInstalled;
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
  if (![object isKindOfClass:[DEWelcomeWindowComponentModel class]]) {
    return NO;
  }
  DEWelcomeWindowComponentModel *other = object;
  return DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_libraryID, other->_libraryID) &&
    DEModelObjectsEqual(_tagline, other->_tagline) && DEModelObjectsEqual(_imageURL, other->_imageURL) &&
    DEModelObjectsEqual(_tags, other->_tags) && DEModelObjectsEqual(_npmName, other->_npmName) &&
    DEModelObjectsEqual(_author, other->_author) && _canEdit == other->_canEdit &&
    DEModelObjectsEqual(_versions, other->_versions) && DEModelObjectsEqual(_lastUpdated, other->_lastUpdated) &&
    DEModelObjectsEqual(_markdown, other->_markdown) && DEModelObjectsEqual(_bannerURL, other->_bannerURL) &&
    _isInstalled == other->_isInstalled;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _title.hash);
  hash = DEModelHashCombine(hash, _libraryID.hash);
  hash = DEModelHashCombine(hash, _tagline.hash);
  hash = DEModelHashCombine(hash, _imageURL.hash);
  hash = DEModelHashCombine(hash, _tags.hash);
  hash = DEModelHashCombine(hash, _npmName.hash);
  hash = DEModelHashCombine(hash, _author.hash);
  hash = DEModelHashCombine(hash, _canEdit);
  hash = DEModelHashCombine(hash, _versions.hash);
  hash = DEModelHashCombine(hash, _lastUpdated.hash);
  hash = DEModelHashCombine(hash, _markdown.hash);
  hash = DEModelHashCombine(hash, _bannerURL.hash);
  return DEModelHashCombine(hash, _isInstalled);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t title: %@; \n\t libraryID: %@; \n\t tagline: %@; \n\t imageURL: %@; \n\t tags: %@; \n\t npmName: %@; \n\t author: %@; \n\t canEdit: %d; \n\t versions: %@; \n\t lastUpdated: %@; \n\t markdown: %@; \n\t bannerURL: %@; \n\t isInstalled: %d; \n",
      [super description],
      _title,
      _libraryID,
      _tagline,
      _imageURL,
      _tags,
      _npmName,
      _author,
      _canEdit,
      _versions,
      _lastUpdated,
      _markdown,
      _bannerURL,
      _isInstalled];
}

@end

NS_ASSUME_NONNULL_END
