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

#import "DESystemInfoDetailsModel+Mutations.h"

#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModelBuilder.h>
#import <Model/DEPatchModel.h>

@implementation DESystemInfoDetailsModel (Mutations)

- (DESystemInfoDetailsModel *)withSystemID:(NSString *)systemID
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withSystemID:systemID] build];
}

- (DESystemInfoDetailsModel *)withLegacySystemID:(nullable NSString *)legacySystemID
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withLegacySystemID:legacySystemID] build];
}

- (DESystemInfoDetailsModel *)withName:(NSString *)name
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withName:name] build];
}

- (DESystemInfoDetailsModel *)withSystemDescription:(nullable NSString *)systemDescription
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withSystemDescription:systemDescription] build];
}

- (DESystemInfoDetailsModel *)withAuthor:(NSString *)author
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withAuthor:author] build];
}

- (DESystemInfoDetailsModel *)withVersion:(DESystemSemanticVersionModel *)version
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withVersion:version] build];
}

- (DESystemInfoDetailsModel *)withReleaseNotes:(nullable NSString *)releaseNotes
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withReleaseNotes:releaseNotes] build];
}

- (DESystemInfoDetailsModel *)withKeywords:(NSArray<NSString *> *)keywords
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withKeywords:keywords] build];
}

- (DESystemInfoDetailsModel *)withIconURL:(NSURL *)iconURL
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withIconURL:iconURL] build];
}

- (DESystemInfoDetailsModel *)withThumbnailURL:(NSURL *)thumbnailURL
{
  return [[[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:self]
    withThumbnailURL:thumbnailURL] build];
}

@end
