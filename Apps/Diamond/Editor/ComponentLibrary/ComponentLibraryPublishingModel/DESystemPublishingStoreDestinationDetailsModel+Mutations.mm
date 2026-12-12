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

#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModelBuilder.h>

@implementation DESystemPublishingStoreDestinationDetailsModel (Mutations)

- (instancetype)withTagline:(NSString *)tagline
{
  return [[[DESystemPublishingStoreDestinationDetailsModelBuilder
    systemPublishingStoreDestinationDetailsModelFromExistingSystemPublishingStoreDestinationDetailsModel:self]
    withTagline:tagline] build];
}

- (instancetype)withCategory:(nullable DEComponentStoreCategoryModel *)category
{
  return [[[DESystemPublishingStoreDestinationDetailsModelBuilder
    systemPublishingStoreDestinationDetailsModelFromExistingSystemPublishingStoreDestinationDetailsModel:self]
    withCategory:category] build];
}

- (instancetype)withBannerImageURL:(nullable NSURL *)bannerImageURL
{
  return [[[DESystemPublishingStoreDestinationDetailsModelBuilder
    systemPublishingStoreDestinationDetailsModelFromExistingSystemPublishingStoreDestinationDetailsModel:self]
    withBannerImageURL:bannerImageURL] build];
}

@end
