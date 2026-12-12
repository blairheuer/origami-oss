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

#import <AppKit/AppKit.h>
#import <DYDesktop/DYContainerView.h>
#import <DYLayout/DYViewProtocol.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEExternalMediaCoordinator;
@class DEComponentStoreCategoryModel;
@class DESystemPublishingStoreDestinationDetailsModel;

typedef void (^DESystemPublishingDidUpdateStoreDetailsBlock)(
  DESystemPublishingStoreDestinationDetailsModel *updatedDetailsModel);

/**
 * @abstract View to manage details for Store destination
 *
 * @discussion Displays fields for configuring details for a Component Library
 * that will be uploaded to the Store:
 * - Tagline
 * - Category
 * - Banner image
 * By default, the tagline is required and must be nonnull/non-empty. It has a maximum character limit
 * The Category and the Banner image are optional.
 *
 * Use the @c onDidUpdateStoreDetailModel block to listen for changes to the fields.
 *
 * See design spec:
 * https://www.figma.com/file/ul0AGi0u8sNPjdvlp8wsvu/Component-Store?node-id=4097%3A57642&t=NXWN3eqOGfd6bJZt-0
 */
@interface DESystemPublishingStoreDetailsView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithStoreDetailsModel:(nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
                         mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
              onDidUpdateStoreDetailModel:(DESystemPublishingDidUpdateStoreDetailsBlock)onDidUpdateStoreDetailModelBlock
  NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories;

- (void)setStoreDetails:(DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel;

- (void)setLibraryName:(NSString *)libraryName isCreatingNewLibrary:(BOOL)creatingNewLibrary;

@end

NS_ASSUME_NONNULL_END
