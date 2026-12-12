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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

@class DEComponentStoreCategoryModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents additional details about the system that will be uploaded to the Component Store.
 */
D_FINAL_CLASS
@interface DESystemPublishingStoreDestinationDetailsModel : NSObject <NSCopying>

/**
 * Tag line appears as a single line of text beneath a library's title in the store. Maximum of 35 characters. This is required.
 */
@property (nonatomic, readonly, copy) NSString *tagline;
/**
 * Categories help with searching. This is not required.
 */
@property (nullable, nonatomic, readonly, copy) DEComponentStoreCategoryModel *category;
/**
 * Local file URL pointing to a banner image. The banner image appears as a large image in the details page, and must be of a certain size. This is not required.
 */
@property (nullable, nonatomic, readonly, copy) NSURL *bannerImageURL;
@property (nonatomic, readonly) BOOL creatingNewLibrary;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTagline:(NSString *)tagline
                       category:(nullable DEComponentStoreCategoryModel *)category
                 bannerImageURL:(nullable NSURL *)bannerImageURL
             creatingNewLibrary:(BOOL)creatingNewLibrary NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
