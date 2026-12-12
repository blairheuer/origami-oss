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

#import "DEPatchToImagesPerContainer.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/DEPatchToImage.h>
#import <Model/DEPatchModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchToImagesPerContainer

- (instancetype)initWithContainer:(DEPatchContainer *)container layerToImages:(NSArray<DEPatchToImage *> *)layerToImages
{
  DEReportMustFixIfNil(container, @"Expected `container` to be non-nil");
  DEReportMustFixIfNil(layerToImages, @"Expected `layerToImages` to be non-nil");
  self = [super init];
  if (self) {
    _container = [container copy];
    _layerToImages = [layerToImages copy];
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
  if (![object isKindOfClass:[DEPatchToImagesPerContainer class]]) {
    return NO;
  }
  DEPatchToImagesPerContainer *other = object;
  return DEModelObjectsEqual(_container, other->_container) &&
    DEModelObjectsEqual(_layerToImages, other->_layerToImages);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _container.hash);
  return DEModelHashCombine(hash, _layerToImages.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t container: %@; \n\t layerToImages: %@; \n",
                                    [super description],
                                    _container,
                                    _layerToImages];
}

@end

NS_ASSUME_NONNULL_END
