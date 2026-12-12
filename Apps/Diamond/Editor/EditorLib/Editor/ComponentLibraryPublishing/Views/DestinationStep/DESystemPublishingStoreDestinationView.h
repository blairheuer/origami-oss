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
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <DYDesktop/DYContainerView.h>
#import <DYLayout/DYViewProtocol.h>
#import <EditorLib/DESystemPublishingStoreDetailsView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEExternalMediaCoordinator;
@class DEComponentStoreCategoryModel;

/**
 * @abstract View for configuring details for uploading to Component Store
 *
 * @discussion Displays a checkbox denoting whether the Component Library
 * will be uploaded to the Store, and some fields for the user to enter details into.
 * This is meant for the third step of the Component Publishing Wizard.
 * When the checkbox is toggled to NO, the details view is automatically hidden, and the height of this view
 * auto resizes to fit the content.
 * When the checkbox is toggled to YES, the opposite happens.
 *
 * Use the @c onCheckboxChange block to listen for changes to the checkbox.
 * Use the @c onDidUpdateStoreDetailModel block to listen for changes to the content entered into the forms.
 *
 * See design spec:
 * https://www.figma.com/file/ul0AGi0u8sNPjdvlp8wsvu/Component-Store?node-id=4097%3A57642&t=NXWN3eqOGfd6bJZt-0
 */
@interface DESystemPublishingStoreDestinationView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithStoreDetailsModel:(nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
                         mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                        checkboxIsChecked:(BOOL)checkboxIsChecked
                         onCheckboxChange:(void (^)(DESystemPublishingStoreDestinationView *view,
                                                    BOOL isChecked))onCheckboxChange
              onDidUpdateStoreDetailModel:(DESystemPublishingDidUpdateStoreDetailsBlock)onDidUpdateStoreDetailModelBlock
             enableUploadToComponentStore:(BOOL)enableUploadToComponentStore NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories;

/**
 * @abstract Manually toggle the checkbox
 *
 * @discussion Manually toggling this will tell yoga that it needs to update
 * to account for hidden/unhidden state of the destination button.
 * The completion blocks from the initializer are not called, when this is manually called.
 */
- (void)setUploadToStoreIsChecked:(BOOL)isChecked;

- (BOOL)uploadToStoreIsChecked;

- (void)setStoreDetails:(DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel;

- (void)updateLibraryName:(NSString *)libraryName isCreatingNewLibrary:(BOOL)creatingNewLibrary;

@end

NS_ASSUME_NONNULL_END
