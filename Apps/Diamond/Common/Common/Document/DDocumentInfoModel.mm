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

#import "DDocumentInfoModel.h"

#import "DDocument.h"

static NSString *const DDocumentInfoPreviewImageSourceGeneratedValue = @"generated";
static NSString *const DDocumentInfoPreviewImageSourceUserValue = @"user";
static NSString *const DDocumentInfoPreviewImageSourceKey = @"previewImageSource";
static NSString *const DDocumentInfoPreviewVideoPathKey = @"previewVideoPath";

@implementation DDocumentInfoModel

+ (instancetype)newWithName:(NSString *)name
        detailedDescription:(NSString *)detailedDescription
                     author:(NSString *)author
                    version:(NSString *)version
               previewImage:(DImage *)previewImage
{
  return [self newWithName:name
       detailedDescription:detailedDescription
                    author:author
                   version:version
              previewImage:previewImage
        previewImageSource:previewImage ? DDocumentInfoPreviewImageSourceUser : DDocumentInfoPreviewImageSourceNone
           previewVideoURL:nil
          previewVideoPath:nil
              profileImage:nil];
}

+ (instancetype)newWithName:(NSString *)name
        detailedDescription:(NSString *)detailedDescription
                     author:(NSString *)author
                    version:(NSString *)version
               previewImage:(DImage *)previewImage
               profileImage:(DImage *)profileImage
{
  return [self newWithName:name
       detailedDescription:detailedDescription
                    author:author
                   version:version
              previewImage:previewImage
        previewImageSource:previewImage ? DDocumentInfoPreviewImageSourceUser : DDocumentInfoPreviewImageSourceNone
           previewVideoURL:nil
          previewVideoPath:nil
              profileImage:profileImage];
}

+ (instancetype)newWithName:(NSString *)name
        detailedDescription:(NSString *)detailedDescription
                     author:(NSString *)author
                    version:(NSString *)version
               previewImage:(DImage *)previewImage
         previewImageSource:(DDocumentInfoPreviewImageSource)previewImageSource
            previewVideoURL:(NSURL *)previewVideoURL
           previewVideoPath:(NSString *)previewVideoPath
               profileImage:(DImage *)profileImage
{
  DDocumentInfoModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_name = [name copy];
  model->_detailedDescription = [detailedDescription copy];
  model->_author = [author copy];
  model->_version = [version copy];
  model->_previewImage = previewImage;
  model->_previewImageSource = previewImage ? previewImageSource : DDocumentInfoPreviewImageSourceNone;
  model->_previewVideoURL = previewVideoURL;
  model->_previewVideoPath = [previewVideoPath copy];
  model->_profileImage = profileImage;

  return model;
}

static DDocumentInfoPreviewImageSource _previewImageSourceFromRepresentation(NSDictionary *representation,
                                                                             DImage *previewImage)
{
  if (!previewImage) {
    return DDocumentInfoPreviewImageSourceNone;
  }

  NSString *source = representation[DDocumentInfoPreviewImageSourceKey];
  if ([source isEqualToString:DDocumentInfoPreviewImageSourceGeneratedValue]) {
    return DDocumentInfoPreviewImageSourceGenerated;
  }

  return DDocumentInfoPreviewImageSourceUser;
}

+ (instancetype)newWithRepresentation:(NSDictionary *)representation
                         previewImage:(DImage *)previewImage
                     previewVideoPath:(NSString *)previewVideoPath
                      previewVideoURL:(NSURL *)previewVideoURL
{
  DDocumentInfoModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_name = [representation[@"name"] copy];
  model->_detailedDescription = [representation[@"description"] copy];
  model->_author = [representation[@"author"] copy];
  model->_version = [representation[@"version"] copy];
  // Try to load the preview image from the baseURL
  model->_previewImage = previewImage;
  model->_previewImageSource = _previewImageSourceFromRepresentation(representation, previewImage);
  model->_previewVideoPath = [previewVideoPath ?: representation[DDocumentInfoPreviewVideoPathKey] copy];
  model->_previewVideoURL = previewVideoURL;
  // We don't support creating a model with a profile picture from a representation
  model->_profileImage = nil;

  return model;
}

+ (instancetype)defaultInfoModel
{
  return [self newWithName:@"Untitled" detailedDescription:nil author:NSFullUserName() version:@"1.0" previewImage:nil];
}

- (NSDictionary *)dictionaryRepresentation
{
  NSMutableDictionary *dictionary = [NSMutableDictionary dictionary];
  dictionary[@"name"] = _name ?: @"";
  dictionary[@"description"] = _detailedDescription ?: @"";
  dictionary[@"author"] = _author ?: @"";
  dictionary[@"version"] = _version ?: @"";
  if (_previewImageSource == DDocumentInfoPreviewImageSourceGenerated) {
    dictionary[DDocumentInfoPreviewImageSourceKey] = DDocumentInfoPreviewImageSourceGeneratedValue;
  } else if (_previewImageSource == DDocumentInfoPreviewImageSourceUser) {
    dictionary[DDocumentInfoPreviewImageSourceKey] = DDocumentInfoPreviewImageSourceUserValue;
  }
  if (_previewVideoPath) {
    dictionary[DDocumentInfoPreviewVideoPathKey] = _previewVideoPath;
  }
  return dictionary;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p %@>", self.class, self, self.dictionaryRepresentation];
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToInfoModel:object];
}

- (BOOL)isEqualToInfoModel:(DDocumentInfoModel *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_name == other->_name || [_name isEqualToString:other->_name]) &&
    (_detailedDescription == other->_detailedDescription ||
     [_detailedDescription isEqualToString:other->_detailedDescription]) &&
    (_author == other->_author || [_author isEqualToString:other->_author]) &&
    (_version == other->_version || [_version isEqualToString:other->_version]) &&
    (_previewImage == other->_previewImage) && (_previewImageSource == other->_previewImageSource) &&
    (_previewVideoURL == other->_previewVideoURL || [_previewVideoURL isEqual:other->_previewVideoURL]) &&
    (_previewVideoPath == other->_previewVideoPath || [_previewVideoPath isEqualToString:other->_previewVideoPath]) &&
    (_profileImage == other->_profileImage);
}

#pragma mark - Mutations

- (instancetype)modelWithName:(NSString *)name
{
  return [self.class newWithName:name
             detailedDescription:_detailedDescription
                          author:_author
                         version:_version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:_previewVideoURL
                previewVideoPath:_previewVideoPath
                    profileImage:_profileImage];
}

- (instancetype)modelWithAuthor:(NSString *)author
{
  return [self.class newWithName:_name
             detailedDescription:_detailedDescription
                          author:author
                         version:_version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:_previewVideoURL
                previewVideoPath:_previewVideoPath
                    profileImage:_profileImage];
}

- (instancetype)modelWithVersion:(NSString *)version
{
  return [self.class newWithName:_name
             detailedDescription:_detailedDescription
                          author:_author
                         version:version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:_previewVideoURL
                previewVideoPath:_previewVideoPath
                    profileImage:_profileImage];
}

- (instancetype)modelWithDetailedDescription:(NSString *)description
{
  return [self.class newWithName:_name
             detailedDescription:description
                          author:_author
                         version:_version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:_previewVideoURL
                previewVideoPath:_previewVideoPath
                    profileImage:_profileImage];
}

- (instancetype)modelWithPreviewImage:(DImage *)previewImage
{
  return
    [self.class newWithName:_name
        detailedDescription:_detailedDescription
                     author:_author
                    version:_version
               previewImage:previewImage
         previewImageSource:previewImage ? DDocumentInfoPreviewImageSourceUser : DDocumentInfoPreviewImageSourceNone
            previewVideoURL:_previewVideoURL
           previewVideoPath:_previewVideoPath
               profileImage:_profileImage];
}

- (instancetype)modelWithGeneratedPreviewImage:(DImage *)previewImage
{
  return [self.class newWithName:_name
             detailedDescription:_detailedDescription
                          author:_author
                         version:_version
                    previewImage:previewImage
              previewImageSource:previewImage ? DDocumentInfoPreviewImageSourceGenerated
                                              : DDocumentInfoPreviewImageSourceNone
                 previewVideoURL:_previewVideoURL
                previewVideoPath:_previewVideoPath
                    profileImage:_profileImage];
}

static NSString *_previewVideoPathForURL(NSURL *previewVideoURL)
{
  NSString *pathExtension = previewVideoURL.pathExtension;
  if (pathExtension.length == 0) {
    return DDocumentInfoPreviewVideoFallbackPath;
  }

  return [DDocumentInfoPreviewVideoPathPrefix stringByAppendingPathExtension:pathExtension];
}

- (instancetype)modelWithPreviewVideoURL:(NSURL *)previewVideoURL
{
  return [self.class newWithName:_name
             detailedDescription:_detailedDescription
                          author:_author
                         version:_version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:previewVideoURL
                previewVideoPath:previewVideoURL ? _previewVideoPathForURL(previewVideoURL) : nil
                    profileImage:_profileImage];
}

- (instancetype)modelByClearingPreviewVideo
{
  return [self.class newWithName:_name
             detailedDescription:_detailedDescription
                          author:_author
                         version:_version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:nil
                previewVideoPath:nil
                    profileImage:_profileImage];
}

- (instancetype)modelWithProfileImage:(DImage *)profileImage
{
  return [self.class newWithName:_name
             detailedDescription:_detailedDescription
                          author:_author
                         version:_version
                    previewImage:_previewImage
              previewImageSource:_previewImageSource
                 previewVideoURL:_previewVideoURL
                previewVideoPath:_previewVideoPath
                    profileImage:profileImage];
}

@end
