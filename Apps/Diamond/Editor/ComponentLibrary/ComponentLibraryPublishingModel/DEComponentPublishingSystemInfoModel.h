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

@class DEComponent;
@class DESystemInfoDetailsModel;
@class DESystemPublishingDestinationModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents a Component System
 */
D_FINAL_CLASS
@interface DEComponentPublishingSystemInfoModel : NSObject <NSCopying>

/**
 * Represents the basic user-entered details (name of the system, description, releases notes, etc.) that will be uploaded as part of the Component Library. This is configured in step 1 of the wizard.
 */
@property (nonatomic, readonly, copy) DESystemInfoDetailsModel *detailsModel;
@property (nullable, nonatomic, readonly, copy) NSURL *textStylesURL;
@property (nullable, nonatomic, readonly, copy) NSURL *colorsURL;
/**
 * Represents the selected components that will be uploaded as part of the Component Library. This is configured in step 2 of the publishing wizard.
 */
@property (nonatomic, readonly, copy) NSArray<DEComponent *> *components;
/**
 * Represents the destination(s) that the Component Library will be uploaded to. This is configured in step 3 of the publishing wizard.
 */
@property (nonatomic, readonly, copy) DESystemPublishingDestinationModel *destinationModel;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDetailsModel:(DESystemInfoDetailsModel *)detailsModel
                       textStylesURL:(nullable NSURL *)textStylesURL
                           colorsURL:(nullable NSURL *)colorsURL
                          components:(NSArray<DEComponent *> *)components
                    destinationModel:(DESystemPublishingDestinationModel *)destinationModel NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
