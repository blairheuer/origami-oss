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

@class DESystemPublishingStoreDestinationDetailsModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents the destination(s) that the Component system will be published to. It is configured in the Component Publishing Wizard's 3rd step. Users may select one or both destination options, but not zero. There must be at least one selected option.
 */
D_FINAL_CLASS
@interface DESystemPublishingDestinationModel : NSObject <NSCopying>

/**
 * Local URL of the directory that the system will be published to. Does not include the actual name of the file. If this is null, the user has deselected the "Local" destination checkbox.
 */
@property (nullable, nonatomic, readonly, copy) NSURL *localExportDirectoryURL;
/**
 * Additional details about the system that will be uploaded to the Component Store. This is separate from the library details from step 1. If this is null, the user has deselected the "Component Store" destination checkbox.
 */
@property (nullable, nonatomic, readonly, copy) DESystemPublishingStoreDestinationDetailsModel *storeDetailsModel;
/**
 * Whether publish to store is enabled.
 */
@property (nonatomic, readonly) BOOL publishToStore;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLocalExportDirectoryURL:(nullable NSURL *)localExportDirectoryURL
                              storeDetailsModel:
                                (nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
                                 publishToStore:(BOOL)publishToStore NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
