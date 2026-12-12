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

#import "DESystemPublishingDestinationModel.h"

#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemPublishingDestinationModel

- (instancetype)initWithLocalExportDirectoryURL:(nullable NSURL *)localExportDirectoryURL
                              storeDetailsModel:
                                (nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
                                 publishToStore:(BOOL)publishToStore
{
  self = [super init];
  if (self) {
    _localExportDirectoryURL = [localExportDirectoryURL copy];
    _storeDetailsModel = [storeDetailsModel copy];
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
  if (![object isKindOfClass:[DESystemPublishingDestinationModel class]]) {
    return NO;
  }
  DESystemPublishingDestinationModel *other = object;
  return DEModelObjectsEqual(_localExportDirectoryURL, other->_localExportDirectoryURL) &&
    DEModelObjectsEqual(_storeDetailsModel, other->_storeDetailsModel) && _publishToStore == other->_publishToStore;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _localExportDirectoryURL.hash);
  hash = DEModelHashCombine(hash, _storeDetailsModel.hash);
  return DEModelHashCombine(hash, _publishToStore);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t localExportDirectoryURL: %@; \n\t storeDetailsModel: %@; \n\t publishToStore: %d; \n",
                     [super description],
                     _localExportDirectoryURL,
                     _storeDetailsModel,
                     _publishToStore];
}

@end

NS_ASSUME_NONNULL_END
