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

#import "DEComponentPublishingSystemInfoModelBuilder.h"

#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentPublishingSystemInfoModelBuilder {
  DESystemInfoDetailsModel *_detailsModel;
  NSURL *_Nullable _textStylesURL;
  NSURL *_Nullable _colorsURL;
  NSArray<DEComponent *> *_components;
  DESystemPublishingDestinationModel *_destinationModel;
}

+ (instancetype)componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)existingComponentPublishingSystemInfoModel
{
  DEReportMustFixIfNil(existingComponentPublishingSystemInfoModel,
                       @"Expected `existingComponentPublishingSystemInfoModel` to be non-nil");
  DEComponentPublishingSystemInfoModelBuilder *builder =
    [[self alloc] initWithDetailsModel:existingComponentPublishingSystemInfoModel.detailsModel
                            components:existingComponentPublishingSystemInfoModel.components
                      destinationModel:existingComponentPublishingSystemInfoModel.destinationModel];
  builder->_textStylesURL = [existingComponentPublishingSystemInfoModel.textStylesURL copy];
  builder->_colorsURL = [existingComponentPublishingSystemInfoModel.colorsURL copy];
  return builder;
}

- (instancetype)initWithDetailsModel:(DESystemInfoDetailsModel *)detailsModel
                          components:(NSArray<DEComponent *> *)components
                    destinationModel:(DESystemPublishingDestinationModel *)destinationModel
{
  DEReportMustFixIfNil(detailsModel, @"Expected `detailsModel` to be non-nil");
  DEReportMustFixIfNil(components, @"Expected `components` to be non-nil");
  DEReportMustFixIfNil(destinationModel, @"Expected `destinationModel` to be non-nil");
  self = [super init];
  if (self) {
    _detailsModel = [detailsModel copy];
    _components = [components copy];
    _destinationModel = [destinationModel copy];
  }
  return self;
}

- (DEComponentPublishingSystemInfoModel *)build
{
  return [[DEComponentPublishingSystemInfoModel alloc] initWithDetailsModel:_detailsModel
                                                              textStylesURL:_textStylesURL
                                                                  colorsURL:_colorsURL
                                                                 components:_components
                                                           destinationModel:_destinationModel];
}

- (instancetype)withDetailsModel:(DESystemInfoDetailsModel *)detailsModel
{
  DEReportMustFixIfNil(detailsModel, @"Expected `detailsModel` to be non-nil");
  _detailsModel = [detailsModel copy];
  return self;
}

- (instancetype)withTextStylesURL:(nullable NSURL *)textStylesURL
{
  _textStylesURL = [textStylesURL copy];
  return self;
}

- (instancetype)withColorsURL:(nullable NSURL *)colorsURL
{
  _colorsURL = [colorsURL copy];
  return self;
}

- (instancetype)withComponents:(NSArray<DEComponent *> *)components
{
  DEReportMustFixIfNil(components, @"Expected `components` to be non-nil");
  _components = [components copy];
  return self;
}

- (instancetype)withDestinationModel:(DESystemPublishingDestinationModel *)destinationModel
{
  DEReportMustFixIfNil(destinationModel, @"Expected `destinationModel` to be non-nil");
  _destinationModel = [destinationModel copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
