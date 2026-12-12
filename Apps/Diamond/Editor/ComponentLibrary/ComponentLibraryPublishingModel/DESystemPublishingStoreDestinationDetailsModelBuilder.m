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

#import "DESystemPublishingStoreDestinationDetailsModelBuilder.h"

#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemPublishingStoreDestinationDetailsModelBuilder {
  NSString *_tagline;
  DEComponentStoreCategoryModel *_Nullable _category;
  NSURL *_Nullable _bannerImageURL;
  BOOL _creatingNewLibrary;
}

+ (instancetype)systemPublishingStoreDestinationDetailsModelFromExistingSystemPublishingStoreDestinationDetailsModel:
  (DESystemPublishingStoreDestinationDetailsModel *)existingSystemPublishingStoreDestinationDetailsModel
{
  DEReportMustFixIfNil(existingSystemPublishingStoreDestinationDetailsModel,
                       @"Expected `existingSystemPublishingStoreDestinationDetailsModel` to be non-nil");
  DESystemPublishingStoreDestinationDetailsModelBuilder *builder =
    [[self alloc] initWithTagline:existingSystemPublishingStoreDestinationDetailsModel.tagline];
  builder->_category = [existingSystemPublishingStoreDestinationDetailsModel.category copy];
  builder->_bannerImageURL = [existingSystemPublishingStoreDestinationDetailsModel.bannerImageURL copy];
  builder->_creatingNewLibrary = existingSystemPublishingStoreDestinationDetailsModel.creatingNewLibrary;
  return builder;
}

- (instancetype)initWithTagline:(NSString *)tagline
{
  DEReportMustFixIfNil(tagline, @"Expected `tagline` to be non-nil");
  self = [super init];
  if (self) {
    _tagline = [tagline copy];
  }
  return self;
}

- (DESystemPublishingStoreDestinationDetailsModel *)build
{
  return [[DESystemPublishingStoreDestinationDetailsModel alloc] initWithTagline:_tagline
                                                                        category:_category
                                                                  bannerImageURL:_bannerImageURL
                                                              creatingNewLibrary:_creatingNewLibrary];
}

- (instancetype)withTagline:(NSString *)tagline
{
  DEReportMustFixIfNil(tagline, @"Expected `tagline` to be non-nil");
  _tagline = [tagline copy];
  return self;
}

- (instancetype)withCategory:(nullable DEComponentStoreCategoryModel *)category
{
  _category = [category copy];
  return self;
}

- (instancetype)withBannerImageURL:(nullable NSURL *)bannerImageURL
{
  _bannerImageURL = [bannerImageURL copy];
  return self;
}

- (instancetype)withCreatingNewLibrary:(BOOL)creatingNewLibrary
{
  _creatingNewLibrary = creatingNewLibrary;
  return self;
}

@end

NS_ASSUME_NONNULL_END
