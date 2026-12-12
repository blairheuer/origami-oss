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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponentLibraryPublisherProgressModel;
@class DEComponentPublishingSystemInfoModel;
@class DEComponentStoreCategoryModel;
@class DEComponentStoreLibrary;
@class DEDocument;
@class DEModelController;
@class DEWizardPageController;

@protocol DEComponentPublishingSystemInfoModelObserver <NSObject>

- (void)publishingSystemInfoModelDidChangeName:(NSString *)libaryName;

@end

/**
 * @abstract ViewModel for Publishing Wizard
 *
 * @discussion ViewModel to represent the state of the Component Library Publishing Wizard.
 * Provides functions for mutating the @c DEComponentPublishingSystemInfoModel as the user
 * moves through the wizard.
 */
@interface DEComponentLibraryPublishingWizardViewModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithWizardPageController:(DEWizardPageController *)pageController
                             modelController:(DEModelController *)modelController
                                    document:(DEDocument *)document NS_DESIGNATED_INITIALIZER;

/**
 * @abstract Model to be used to publish a Component Library
 *
 * @discussion Gets the current state of the @c DEComponentPublishingSystemInfoModel
 * which represents a Component Library ready to be published. This is somewhat similar to @c DEComponentStoreLibrary
 * but with a different purpose.
 */
- (DEComponentPublishingSystemInfoModel *)publishingSystemInfoModel;

/**
 * @abstract Whether this is a new library
 *
 * @discussion Returns whether the currently-being-edited @c DEComponentPublishingSystemInfoModel
 * is for a completely new library that has never been published before (whether locally or to the store).
 * Since the @c DEComponentPublishingSystemInfoModel is saved on the @c DEModelController , the maker file
 * will always know if a library has been published before. Meaning, when the ViewModel is initialized, this property will be set.
 * However, if @c asyncGetLibraryFromStoreIfExistsWithCompletionOnMainQueue is called, this will be updated.
 */
- (BOOL)isNewSystem;

/**
 * @abstract "Synchronizes" the Component Library publishing model
 *
 * @discussion Users make edits to different parts of the @c DEComponentPublishingSystemInfoModel as they move through
 * the Publishing Wizard.
 * This updates the @c DEComponentPublishingSystemInfoModel with details from
 * the current step of the Publishing Wizard. It should be called as they move through the wizard.
 *
 * @note In order to always have the latest and correct state, this should be called when moving to a different step (whether forward or backwards) or when preparing to publishing
 */
- (void)updateModelWithContentFromCurrentStepController;

#pragma mark - Saving

/**
 * @abstract Checks for unsaved changes
 *
 * @discussion Checks if the user has changed or entered new details on any
 * of the steps throughout the wizard.
 * A comparison is made between the @c DEComponentPublishingSystemInfoModel that the ViewModel
 * is initialized with, and the current model.
 */
- (BOOL)hasUnsavedChanges;

/**
 * @abstract Saves changes
 *
 * @discussion Saves any unsaved edits by:
 * - merging the changes from the current step of the wizard onto the DEComponentPublishingSystemInfoModel.
 * - removing the auto-increment on the version
 * - finally, setting the DEComponentPublishingSystemInfoModel on the DEModelController (which persists it on disk)
 */
- (void)saveChanges;

/**
 * @abstract Saves changes
 *
 * @discussion Similar to @c saveChanges , but removes the auto-increment
 * on the version before saving.
 * This can be used when the user wants to Save Changes but canel the publishing process, or if publishing fails.
 */
- (void)saveChangesRevertingToInitialVersion;

#pragma mark - Fetching

/**
 * @abstract Gets categories from store
 *
 * @discussion Asynchronously fetches all available category models from the store.
 * Or an error, if one occurred.
 *
 * @note The completion block will be called on the main thread.
 */
- (void)asyncGetAllAvailableCategoriesFromStoreWithCompletionOnMainQueue:
  (void (^)(NSOrderedSet<DEComponentStoreCategoryModel *> *_Nonnull categories, NSError *_Nullable error))completion;

/**
 * @abstract Gets the library from the store
 *
 * @discussion Asynchronously fetches the library from the Component Store, if it has previously been published to the store.
 * Or an error, if one occurred.
 *
 * @note The completion block will be called on the main thread.
 */
- (void)asyncGetLibraryFromStoreIfExistsWithCompletionOnMainQueue:(void (^)(DEComponentStoreLibrary *_Nullable library,
                                                                            NSError *_Nullable error))completion;

#pragma mark - Publishing

/**
 * @abstract Publishes the library
 *
 * @discussion Executes a series of asynchronous operations to publish the library.
 * Some of these operations are in sequential order, and others are run concurrently.
 * See @c DEComponentLibraryPublisher for more context.
 *
 * @note Both the @c progressBlock and the @c completionBlock will be called on the main thread.
 */
- (void)publishWithProgressOnMainQueue:
          (nullable void (^)(DEComponentLibraryPublisherProgressModel *progress))progressBlock
                 completionOnMainQueue:(nullable void (^)(NSError *_Nullable error))completionBlock;

/**
 * @abstract Re-attempts to publish
 *
 * @discussion After a previous failure to publish the library, the user is given the option
 * to "Try Again" which calls this.
 * This will attempt to publish again using the same @c DEComponentPublishingSystemInfoModel
 * Nothing is changed about the model.
 */
- (void)retryPublishing;

/**
 * @abstract Cancels publishing
 *
 * @discussion Cancels the publishing process at the current moment.
 * The publishing pipeline involves over a dozen asynchronous operations.
 */
- (void)cancelPublishing;

#pragma mark - DEComponentPublishingSystemInfoModelObserver

- (void)addObserver:(id<DEComponentPublishingSystemInfoModelObserver>)observer;

- (void)removeObserver:(id<DEComponentPublishingSystemInfoModelObserver>)observer;

@end

NS_ASSUME_NONNULL_END
