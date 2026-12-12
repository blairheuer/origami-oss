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
@class DEComponentPublishingSystemInfoModel;
@class DESystemInfoDetailsModel;
@class DESystemPublishingDestinationModel;

NS_ASSUME_NONNULL_BEGIN

@interface DEComponentPublishingSystemInfoModelBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)existingComponentPublishingSystemInfoModel;

- (instancetype)initWithDetailsModel:(DESystemInfoDetailsModel *)detailsModel
                          components:(NSArray<DEComponent *> *)components
                    destinationModel:(DESystemPublishingDestinationModel *)destinationModel;

- (DEComponentPublishingSystemInfoModel *)build;
- (instancetype)withDetailsModel:(DESystemInfoDetailsModel *)detailsModel;
- (instancetype)withTextStylesURL:(nullable NSURL *)textStylesURL;
- (instancetype)withColorsURL:(nullable NSURL *)colorsURL;
- (instancetype)withComponents:(NSArray<DEComponent *> *)components;
- (instancetype)withDestinationModel:(DESystemPublishingDestinationModel *)destinationModel;

@end

NS_ASSUME_NONNULL_END
