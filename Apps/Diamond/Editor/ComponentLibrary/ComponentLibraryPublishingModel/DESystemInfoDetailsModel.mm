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

#import "DESystemInfoDetailsModel.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemInfoDetailsModel

- (instancetype)initWithSystemID:(NSString *)systemID
                  legacySystemID:(nullable NSString *)legacySystemID
                            name:(NSString *)name
                          author:(NSString *)author
               systemDescription:(nullable NSString *)systemDescription
                         version:(DESystemSemanticVersionModel *)version
                    releaseNotes:(nullable NSString *)releaseNotes
                        keywords:(nullable NSArray<NSString *> *)keywords
                         iconURL:(nullable NSURL *)iconURL
                    thumbnailURL:(nullable NSURL *)thumbnailURL
{
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  DEReportMustFixIfNil(version, @"Expected `version` to be non-nil");
  self = [super init];
  if (self) {
    _systemID = [systemID copy];
    _legacySystemID = [legacySystemID copy];
    _name = [name copy];
    _author = [author copy];
    _systemDescription = [systemDescription copy];
    _version = [version copy];
    _releaseNotes = [releaseNotes copy];
    _keywords = [keywords copy];
    _iconURL = [iconURL copy];
    _thumbnailURL = [thumbnailURL copy];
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
  if (![object isKindOfClass:[DESystemInfoDetailsModel class]]) {
    return NO;
  }
  DESystemInfoDetailsModel *other = object;
  return DEModelObjectsEqual(_systemID, other->_systemID) &&
    DEModelObjectsEqual(_legacySystemID, other->_legacySystemID) && DEModelObjectsEqual(_name, other->_name) &&
    DEModelObjectsEqual(_author, other->_author) &&
    DEModelObjectsEqual(_systemDescription, other->_systemDescription) &&
    DEModelObjectsEqual(_version, other->_version) && DEModelObjectsEqual(_releaseNotes, other->_releaseNotes) &&
    DEModelObjectsEqual(_keywords, other->_keywords) && DEModelObjectsEqual(_iconURL, other->_iconURL) &&
    DEModelObjectsEqual(_thumbnailURL, other->_thumbnailURL);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _systemID.hash);
  hash = DEModelHashCombine(hash, _legacySystemID.hash);
  hash = DEModelHashCombine(hash, _name.hash);
  hash = DEModelHashCombine(hash, _author.hash);
  hash = DEModelHashCombine(hash, _systemDescription.hash);
  hash = DEModelHashCombine(hash, _version.hash);
  hash = DEModelHashCombine(hash, _releaseNotes.hash);
  hash = DEModelHashCombine(hash, _keywords.hash);
  hash = DEModelHashCombine(hash, _iconURL.hash);
  return DEModelHashCombine(hash, _thumbnailURL.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t systemID: %@; \n\t legacySystemID: %@; \n\t name: %@; \n\t author: %@; \n\t systemDescription: %@; \n\t version: %@; \n\t releaseNotes: %@; \n\t keywords: %@; \n\t iconURL: %@; \n\t thumbnailURL: %@; \n",
      [super description],
      _systemID,
      _legacySystemID,
      _name,
      _author,
      _systemDescription,
      _version,
      _releaseNotes,
      _keywords,
      _iconURL,
      _thumbnailURL];
}

@end

NS_ASSUME_NONNULL_END
