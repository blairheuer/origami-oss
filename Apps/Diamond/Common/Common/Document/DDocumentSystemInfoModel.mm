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

#import "DDocumentSystemInfoModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DDocumentSystemInfoModel

- (instancetype)initWithName:(NSString *)name
                    systemID:(NSString *)systemID
              legacySystemID:(nullable NSString *)legacySystemID
           systemDescription:(NSString *)systemDescription
                      author:(NSString *)author
                     version:(NSString *)version
                releaseNotes:(nullable NSString *)releaseNotes
                    keywords:(nullable NSArray<NSString *> *)keywords
                     iconURL:(nullable NSURL *)iconURL
                thumbnailURL:(nullable NSURL *)thumbnailURL
               textStylesURL:(nullable NSURL *)textStylesURL
                   colorsURL:(nullable NSURL *)colorsURL
              componentsData:(NSData *)componentsData
     localExportDirectoryURL:(nullable NSURL *)localExportDirectoryURL
                     tagline:(nullable NSString *)tagline
          categoryIdentifier:(nullable NSString *)categoryIdentifier
               categoryTitle:(nullable NSString *)categoryTitle
              bannerImageURL:(nullable NSURL *)bannerImageURL
              publishToStore:(BOOL)publishToStore
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  DEReportMustFixIfNil(systemDescription, @"Expected `systemDescription` to be non-nil");
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  DEReportMustFixIfNil(version, @"Expected `version` to be non-nil");
  DEReportMustFixIfNil(componentsData, @"Expected `componentsData` to be non-nil");

  self = [super init];
  if (self) {
    _name = [name copy];
    _systemID = [systemID copy];
    _legacySystemID = [legacySystemID copy];
    _systemDescription = [systemDescription copy];
    _author = [author copy];
    _version = [version copy];
    _releaseNotes = [releaseNotes copy];
    _keywords = [keywords copy];
    _iconURL = [iconURL copy];
    _thumbnailURL = [thumbnailURL copy];
    _textStylesURL = [textStylesURL copy];
    _colorsURL = [colorsURL copy];
    _componentsData = [componentsData copy];
    _localExportDirectoryURL = [localExportDirectoryURL copy];
    _tagline = [tagline copy];
    _categoryIdentifier = [categoryIdentifier copy];
    _categoryTitle = [categoryTitle copy];
    _bannerImageURL = [bannerImageURL copy];
    _publishToStore = publishToStore;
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
  if (![object isKindOfClass:[DDocumentSystemInfoModel class]]) {
    return NO;
  }
  DDocumentSystemInfoModel *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_systemID, other->_systemID) &&
    DEModelObjectsEqual(_legacySystemID, other->_legacySystemID) &&
    DEModelObjectsEqual(_systemDescription, other->_systemDescription) &&
    DEModelObjectsEqual(_author, other->_author) && DEModelObjectsEqual(_version, other->_version) &&
    DEModelObjectsEqual(_releaseNotes, other->_releaseNotes) && DEModelObjectsEqual(_keywords, other->_keywords) &&
    DEModelObjectsEqual(_iconURL, other->_iconURL) && DEModelObjectsEqual(_thumbnailURL, other->_thumbnailURL) &&
    DEModelObjectsEqual(_textStylesURL, other->_textStylesURL) && DEModelObjectsEqual(_colorsURL, other->_colorsURL) &&
    DEModelObjectsEqual(_componentsData, other->_componentsData) &&
    DEModelObjectsEqual(_localExportDirectoryURL, other->_localExportDirectoryURL) &&
    DEModelObjectsEqual(_tagline, other->_tagline) &&
    DEModelObjectsEqual(_categoryIdentifier, other->_categoryIdentifier) &&
    DEModelObjectsEqual(_categoryTitle, other->_categoryTitle) &&
    DEModelObjectsEqual(_bannerImageURL, other->_bannerImageURL) && _publishToStore == other->_publishToStore;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  hash = DEModelHashCombine(hash, _systemID.hash);
  hash = DEModelHashCombine(hash, _legacySystemID.hash);
  hash = DEModelHashCombine(hash, _systemDescription.hash);
  hash = DEModelHashCombine(hash, _author.hash);
  hash = DEModelHashCombine(hash, _version.hash);
  hash = DEModelHashCombine(hash, _releaseNotes.hash);
  hash = DEModelHashCombine(hash, _keywords.hash);
  hash = DEModelHashCombine(hash, _iconURL.hash);
  hash = DEModelHashCombine(hash, _thumbnailURL.hash);
  hash = DEModelHashCombine(hash, _textStylesURL.hash);
  hash = DEModelHashCombine(hash, _colorsURL.hash);
  hash = DEModelHashCombine(hash, _componentsData.hash);
  hash = DEModelHashCombine(hash, _localExportDirectoryURL.hash);
  hash = DEModelHashCombine(hash, _tagline.hash);
  hash = DEModelHashCombine(hash, _categoryIdentifier.hash);
  hash = DEModelHashCombine(hash, _categoryTitle.hash);
  hash = DEModelHashCombine(hash, _bannerImageURL.hash);
  return DEModelHashCombine(hash, (NSUInteger)_publishToStore);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t name: %@; \n\t systemID: %@; \n\t legacySystemID: %@; \n\t systemDescription: %@; \n\t author: %@; \n\t version: %@; \n\t releaseNotes: %@; \n\t keywords: %@; \n\t iconURL: %@; \n\t thumbnailURL: %@; \n\t textStylesURL: %@; \n\t colorsURL: %@; \n\t componentsData: %@; \n\t localExportDirectoryURL: %@; \n\t tagline: %@; \n\t categoryIdentifier: %@; \n\t categoryTitle: %@; \n\t bannerImageURL: %@; \n\t publishToStore: %d; \n",
      [super description],
      _name,
      _systemID,
      _legacySystemID,
      _systemDescription,
      _author,
      _version,
      _releaseNotes,
      _keywords,
      _iconURL,
      _thumbnailURL,
      _textStylesURL,
      _colorsURL,
      _componentsData,
      _localExportDirectoryURL,
      _tagline,
      _categoryIdentifier,
      _categoryTitle,
      _bannerImageURL,
      _publishToStore];
}

@end

NS_ASSUME_NONNULL_END
