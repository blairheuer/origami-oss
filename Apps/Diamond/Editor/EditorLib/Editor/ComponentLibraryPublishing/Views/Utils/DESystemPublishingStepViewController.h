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
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <DYDesktop/DYViewController.h>
#import <DYLayout/DYViewProtocol.h>
#import <EditorLib/DESystemPublishingWizardController.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DESystemPublishingStepViewController;

@protocol DESystemPublishingWizardStepDelegate <NSObject>
- (void)stepViewController:(DESystemPublishingStepViewController *)controller
  wantsToToggleActionButtonState:(BOOL)isEnabled;
@end

@interface DESystemPublishingStepViewController : DYViewController

@property (nonatomic, readonly, weak) id<DESystemPublishingWizardStepDelegate> delegate;
@property (nullable, nonatomic, strong) DEComponentPublishingSystemInfoModel *systemInfoModel;
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE
- (NSString *)stepTitle;
- (NSString *)stepSubtitle;
- (NSString *)stepSubtitleCompleted;

/**
 * @abstract Unique identifier for this step
 *
 * @discussion Each Step ViewController represents a single
 * "page" in the wizard.
 * The wizard itself is an @c NSPageController which presents
 * each page using a unique identifier. Similar to how collectionViews dequeue cells
 * with an identifier.
 *
 * Return a unique identifier (string, integer) from this function for each step.
 */
- (NSPageControllerObjectIdentifier)uniqueStepIdentifier;

/**
 * @abstract Formats and combines user-entered information
 *
 * @discussion For each step of the wizard, the user enters information (name of the system, version, description, etc.)
 * This function first formats the content from this step (removing spaces, empty new lines, etc.) and combines the information from "this" step into the passed in model, then returns an updated instance of the model.
 * For each step ViewController that subclasses @c DESystemPublishingStepViewController , override this function
 * and combine all user-entered information within that step.
 *
 * @param model The model that will be used to upload the system, at the conclusion of the wizard steps.
 * @return A new @c DEComponentPublishingSystemInfoModel that contains all user-entered information from this step.
 */
- (DEComponentPublishingSystemInfoModel *)formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)model;

/**
 * @abstract Determines whether the step is valid
 *
 * @discussion In order to mark a step as "Complete", the user
 * must provide data in one or more required fields.
 * For example, the first step isn't marked complete until the user provides a name for their
 * Component Library, enters their name in the Author field, and provides a new version number.
 *
 * Override this function in each step ViewController to determine if the step can be considered complete.
 * This will inform the containing-NSPageController to update the UI appropriately.
 */
- (BOOL)hasValidContent;

/**
 * @abstract Logs analytics for this step
 *
 * @discussion When the continue button is pressed, this step ViewController
 * (or more specifically, the subclass) logs analytics using data/content that is
 * specific to this step.
 *
 * Override this function in each step ViewController to send specific events.
 * The wizard will automatically this when the Continue button is pressed.
 */
- (void)logAnalyticsOnContinue;

@end

NS_ASSUME_NONNULL_END
