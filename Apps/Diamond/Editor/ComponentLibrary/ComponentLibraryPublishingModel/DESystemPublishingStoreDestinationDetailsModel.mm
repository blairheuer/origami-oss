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

#import "DESystemPublishingStoreDestinationDetailsModel.h"

#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemPublishingStoreDestinationDetailsModel

- (instancetype)initWithTagline:(NSString *)tagline
                       category:(nullable DEComponentStoreCategoryModel *)category
                 bannerImageURL:(nullable NSURL *)bannerImageURL
             creatingNewLibrary:(BOOL)creatingNewLibrary
{
  DEReportMustFixIfNil(tagline, @"Expected `tagline` to be non-nil");
  self = [super init];
  if (self) {
    _tagline = [tagline copy];
    _category = [category copy];
    _bannerImageURL = [bannerImageURL copy];
    _creatingNewLibrary = creatingNewLibrary;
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
  if (![object isKindOfClass:[DESystemPublishingStoreDestinationDetailsModel class]]) {
    return NO;
  }
  DESystemPublishingStoreDestinationDetailsModel *other = object;
  return DEModelObjectsEqual(_tagline, other->_tagline) && DEModelObjectsEqual(_category, other->_category) &&
    DEModelObjectsEqual(_bannerImageURL, other->_bannerImageURL) && _creatingNewLibrary == other->_creatingNewLibrary;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _tagline.hash);
  hash = DEModelHashCombine(hash, _category.hash);
  hash = DEModelHashCombine(hash, _bannerImageURL.hash);
  return DEModelHashCombine(hash, _creatingNewLibrary);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:
                @"%@ - \n\t tagline: %@; \n\t category: %@; \n\t bannerImageURL: %@; \n\t creatingNewLibrary: %d; \n",
                [super description],
                _tagline,
                _category,
                _bannerImageURL,
                _creatingNewLibrary];
}

@end

NS_ASSUME_NONNULL_END
