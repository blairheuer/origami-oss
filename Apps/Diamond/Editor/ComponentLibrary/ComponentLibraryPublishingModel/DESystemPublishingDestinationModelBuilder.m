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

#import "DESystemPublishingDestinationModelBuilder.h"

#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemPublishingDestinationModelBuilder {
  NSURL *_Nullable _localExportDirectoryURL;
  DESystemPublishingStoreDestinationDetailsModel *_Nullable _storeDetailsModel;
  BOOL _publishToStore;
}

+ (instancetype)systemPublishingDestinationModel
{
  return [self new];
}

+ (instancetype)systemPublishingDestinationModelFromExistingSystemPublishingDestinationModel:
  (DESystemPublishingDestinationModel *)existingSystemPublishingDestinationModel
{
  DEReportMustFixIfNil(existingSystemPublishingDestinationModel,
                       @"Expected `existingSystemPublishingDestinationModel` to be non-nil");
  DESystemPublishingDestinationModelBuilder *builder = [self new];
  builder->_localExportDirectoryURL = [existingSystemPublishingDestinationModel.localExportDirectoryURL copy];
  builder->_storeDetailsModel = [existingSystemPublishingDestinationModel.storeDetailsModel copy];
  builder->_publishToStore = existingSystemPublishingDestinationModel.publishToStore;
  return builder;
}

- (DESystemPublishingDestinationModel *)build
{
  return [[DESystemPublishingDestinationModel alloc] initWithLocalExportDirectoryURL:_localExportDirectoryURL
                                                                   storeDetailsModel:_storeDetailsModel
                                                                      publishToStore:_publishToStore];
}

- (instancetype)withLocalExportDirectoryURL:(nullable NSURL *)localExportDirectoryURL
{
  _localExportDirectoryURL = [localExportDirectoryURL copy];
  return self;
}

- (instancetype)withStoreDetailsModel:(nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
{
  _storeDetailsModel = [storeDetailsModel copy];
  return self;
}

- (instancetype)withPublishToStore:(BOOL)publishToStore
{
  _publishToStore = publishToStore;
  return self;
}

@end

NS_ASSUME_NONNULL_END
