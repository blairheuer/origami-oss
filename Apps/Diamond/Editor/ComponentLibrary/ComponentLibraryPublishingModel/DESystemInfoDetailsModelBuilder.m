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

#import "DESystemInfoDetailsModelBuilder.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemInfoDetailsModelBuilder {
  NSString *_systemID;
  NSString *_Nullable _legacySystemID;
  NSString *_name;
  NSString *_author;
  NSString *_Nullable _systemDescription;
  DESystemSemanticVersionModel *_version;
  NSString *_Nullable _releaseNotes;
  NSArray<NSString *> *_Nullable _keywords;
  NSURL *_Nullable _iconURL;
  NSURL *_Nullable _thumbnailURL;
}

+ (instancetype)systemInfoDetailsModelFromExistingSystemInfoDetailsModel:
  (DESystemInfoDetailsModel *)existingSystemInfoDetailsModel
{
  DEReportMustFixIfNil(existingSystemInfoDetailsModel, @"Expected `existingSystemInfoDetailsModel` to be non-nil");
  DESystemInfoDetailsModelBuilder *builder = [[self alloc] initWithSystemID:existingSystemInfoDetailsModel.systemID
                                                                       name:existingSystemInfoDetailsModel.name
                                                                     author:existingSystemInfoDetailsModel.author
                                                                    version:existingSystemInfoDetailsModel.version];
  builder->_legacySystemID = [existingSystemInfoDetailsModel.legacySystemID copy];
  builder->_systemDescription = [existingSystemInfoDetailsModel.systemDescription copy];
  builder->_releaseNotes = [existingSystemInfoDetailsModel.releaseNotes copy];
  builder->_keywords = [existingSystemInfoDetailsModel.keywords copy];
  builder->_iconURL = [existingSystemInfoDetailsModel.iconURL copy];
  builder->_thumbnailURL = [existingSystemInfoDetailsModel.thumbnailURL copy];
  return builder;
}

- (instancetype)initWithSystemID:(NSString *)systemID
                            name:(NSString *)name
                          author:(NSString *)author
                         version:(DESystemSemanticVersionModel *)version
{
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  DEReportMustFixIfNil(version, @"Expected `version` to be non-nil");
  self = [super init];
  if (self) {
    _systemID = [systemID copy];
    _name = [name copy];
    _author = [author copy];
    _version = [version copy];
  }
  return self;
}

- (DESystemInfoDetailsModel *)build
{
  return [[DESystemInfoDetailsModel alloc] initWithSystemID:_systemID
                                             legacySystemID:_legacySystemID
                                                       name:_name
                                                     author:_author
                                          systemDescription:_systemDescription
                                                    version:_version
                                               releaseNotes:_releaseNotes
                                                   keywords:_keywords
                                                    iconURL:_iconURL
                                               thumbnailURL:_thumbnailURL];
}

- (instancetype)withSystemID:(NSString *)systemID
{
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  _systemID = [systemID copy];
  return self;
}

- (instancetype)withLegacySystemID:(nullable NSString *)legacySystemID
{
  _legacySystemID = [legacySystemID copy];
  return self;
}

- (instancetype)withName:(NSString *)name
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  _name = [name copy];
  return self;
}

- (instancetype)withAuthor:(NSString *)author
{
  DEReportMustFixIfNil(author, @"Expected `author` to be non-nil");
  _author = [author copy];
  return self;
}

- (instancetype)withSystemDescription:(nullable NSString *)systemDescription
{
  _systemDescription = [systemDescription copy];
  return self;
}

- (instancetype)withVersion:(DESystemSemanticVersionModel *)version
{
  DEReportMustFixIfNil(version, @"Expected `version` to be non-nil");
  _version = [version copy];
  return self;
}

- (instancetype)withReleaseNotes:(nullable NSString *)releaseNotes
{
  _releaseNotes = [releaseNotes copy];
  return self;
}

- (instancetype)withKeywords:(nullable NSArray<NSString *> *)keywords
{
  _keywords = [keywords copy];
  return self;
}

- (instancetype)withIconURL:(nullable NSURL *)iconURL
{
  _iconURL = [iconURL copy];
  return self;
}

- (instancetype)withThumbnailURL:(nullable NSURL *)thumbnailURL
{
  _thumbnailURL = [thumbnailURL copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
