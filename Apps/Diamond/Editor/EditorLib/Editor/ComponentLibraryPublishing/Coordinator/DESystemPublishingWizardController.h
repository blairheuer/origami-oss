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
#import <DYDesktop/DYViewController.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponentLibraryPublisherProgressModel;
@class DEComponentPublishingSystemInfoModel;
@class DEDocument;
@class DEModelController;

@protocol DEExternalMediaCoordinator;
@protocol DESystemPublishingWizardControllerDelegate;

@interface DESystemPublishingWizardController : DYViewController

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardControllerDelegate>)delegate
                 modelController:(DEModelController *)modelController
                        document:(DEDocument *)document
                mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
    enableUploadToComponentStore:(BOOL)enableUploadToComponentStore NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

/// Retries the previously-attempted publishing operation.
- (void)retryPublishing;

/// Cancels the current publishing operation.
- (void)cancelPublishing;

@end

@protocol DESystemPublishingWizardControllerDelegate <NSObject>

- (void)componentPublishingWizardDidRequestToClose:(DESystemPublishingWizardController *)controller;

- (void)componentPublishingWizard:(DESystemPublishingWizardController *)controller
  didBeginPublishingSystemInfoModel:(DEComponentPublishingSystemInfoModel *)publishingSystemInfoModel;

- (void)componentPublishingWizard:(DESystemPublishingWizardController *)controller
      didUpdatePublishingProgress:(DEComponentLibraryPublisherProgressModel *)progressModel;

- (void)componentPublishingWizard:(DESystemPublishingWizardController *)controller
              didFinishPublishing:(DEComponentPublishingSystemInfoModel *)publishingSystemInfoModel
                        WithError:(nullable NSError *)error;

@end

NS_ASSUME_NONNULL_END
