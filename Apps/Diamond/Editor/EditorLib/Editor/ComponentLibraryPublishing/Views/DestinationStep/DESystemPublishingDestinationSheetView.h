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

#import <Cocoa/Cocoa.h>
#import <DYDesktop/DYContainerView.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEExternalMediaCoordinator;
@class DEComponentStoreCategoryModel;
@class DESystemPublishingDestinationModel;

@interface DESystemPublishingDestinationSheetView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDestinationModel:(DESystemPublishingDestinationModel *)destinationModel
                             libraryName:(NSString *)libraryName
                        mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
             onDestinationModelDidChange:
               (void (^)(DESystemPublishingDestinationModel *updatedModel))onDestinationModelDidChange
            enableUploadToComponentStore:(BOOL)enableUploadToComponentStore NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories;

- (void)updateWithDestinationModel:(DESystemPublishingDestinationModel *)destinationModel;

- (void)updateLibraryName:(NSString *)libraryName isCreatingNewLibrary:(BOOL)creatingNewLibrary;

@end

NS_ASSUME_NONNULL_END
