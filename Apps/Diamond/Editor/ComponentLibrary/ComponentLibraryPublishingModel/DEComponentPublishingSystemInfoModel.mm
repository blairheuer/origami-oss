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

#import "DEComponentPublishingSystemInfoModel.h"

#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentPublishingSystemInfoModel

- (instancetype)initWithDetailsModel:(DESystemInfoDetailsModel *)detailsModel
                       textStylesURL:(nullable NSURL *)textStylesURL
                           colorsURL:(nullable NSURL *)colorsURL
                          components:(NSArray<DEComponent *> *)components
                    destinationModel:(DESystemPublishingDestinationModel *)destinationModel
{
  DEReportMustFixIfNil(detailsModel, @"Expected `detailsModel` to be non-nil");
  DEReportMustFixIfNil(components, @"Expected `components` to be non-nil");
  DEReportMustFixIfNil(destinationModel, @"Expected `destinationModel` to be non-nil");
  self = [super init];
  if (self) {
    _detailsModel = [detailsModel copy];
    _textStylesURL = [textStylesURL copy];
    _colorsURL = [colorsURL copy];
    _components = [components copy];
    _destinationModel = [destinationModel copy];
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
  if (![object isKindOfClass:[DEComponentPublishingSystemInfoModel class]]) {
    return NO;
  }
  DEComponentPublishingSystemInfoModel *other = object;
  return DEModelObjectsEqual(_detailsModel, other->_detailsModel) &&
    DEModelObjectsEqual(_textStylesURL, other->_textStylesURL) && DEModelObjectsEqual(_colorsURL, other->_colorsURL) &&
    DEModelObjectsEqual(_components, other->_components) &&
    DEModelObjectsEqual(_destinationModel, other->_destinationModel);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _detailsModel.hash);
  hash = DEModelHashCombine(hash, _textStylesURL.hash);
  hash = DEModelHashCombine(hash, _colorsURL.hash);
  hash = DEModelHashCombine(hash, _components.hash);
  return DEModelHashCombine(hash, _destinationModel.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t detailsModel: %@; \n\t textStylesURL: %@; \n\t colorsURL: %@; \n\t components: %@; \n\t destinationModel: %@; \n",
      [super description],
      _detailsModel,
      _textStylesURL,
      _colorsURL,
      _components,
      _destinationModel];
}

@end

NS_ASSUME_NONNULL_END
