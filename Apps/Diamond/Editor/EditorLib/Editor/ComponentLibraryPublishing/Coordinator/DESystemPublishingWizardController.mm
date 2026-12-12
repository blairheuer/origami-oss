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

#import "DESystemPublishingWizardController.h"

#import <QuartzCore/QuartzCore.h>

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryPublisherProgressModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <ComponentStoreModel/DEComponentStoreLibrary.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DEView.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEComponentLibraryPublishingWizardViewModel.h>
#import <EditorLib/DEExternalMediaCoordinator.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DESystemPublishingComponentsViewController.h>
#import <EditorLib/DESystemPublishingDestinationViewController.h>
#import <EditorLib/DESystemPublishingLibraryViewController.h>
#import <EditorLib/DESystemPublishingStepViewController.h>
#import <EditorLib/DESystemPublishingWizardConstants.h>
#import <EditorLib/DESystemPublishingWizardFooterView.h>
#import <EditorLib/DESystemPublishingWizardHeaderView.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEWizardPageController.h"

@interface DESystemPublishingWizardController () <DESystemPublishingWizardHeaderViewDelegate,
                                                  DESystemPublishingWizardFooterViewDelegate,
                                                  DESystemPublishingWizardStepDelegate,
                                                  NSPageControllerDelegate>
@end

@implementation DESystemPublishingWizardController {
  __weak id<DESystemPublishingWizardControllerDelegate> _delegate;
  __weak DEModelController *_modelController;
  DEComponentLibraryPublishingWizardViewModel *_viewModel;

  NSArray<DESystemPublishingStepViewController *> *_viewControllers;
  DESystemPublishingWizardHeaderView *_headerView;
  DESystemPublishingWizardFooterView *_footerView;
  DEWizardPageController *_contentPageController;

  DESystemPublishingComponentsViewController *_componentSelectionViewController;
  DESystemPublishingDestinationViewController *_destinationViewController;

  DEPublishingStep _currentStepIndex;
  DESystemPublishingStepViewController *_currentStepController;
}

@dynamic view;

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardControllerDelegate>)delegate
                 modelController:(DEModelController *)modelController
                        document:(DEDocument *)document
                mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
    enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _delegate = delegate;
  _modelController = modelController;

  _contentPageController = [[DEWizardPageController alloc] initWithScrollEnabled:NO];
  _contentPageController.delegate = self;
  _contentPageController.transitionStyle = NSPageControllerTransitionStyleStackHistory;

  _viewModel = [[DEComponentLibraryPublishingWizardViewModel alloc] initWithWizardPageController:_contentPageController
                                                                                 modelController:_modelController
                                                                                        document:document];
  DEComponentPublishingSystemInfoModel *const systemInfoModel = [_viewModel publishingSystemInfoModel];

  DESystemPublishingLibraryViewController *const libraryViewController =
    [[DESystemPublishingLibraryViewController alloc] initWithDelegate:self
                                                         detailsModel:systemInfoModel.detailsModel
                                                          isNewSystem:[_viewModel isNewSystem]
                                                     mediaCoordinator:mediaCoordinator
                                         enableUploadToComponentStore:enableUploadToComponentStore];

  _componentSelectionViewController =
    [[DESystemPublishingComponentsViewController alloc] initWithDelegate:self
                                                         modelController:_modelController
                                                             isNewSystem:[_viewModel isNewSystem]];

  _destinationViewController =
    [[DESystemPublishingDestinationViewController alloc] initWithDelegate:self
                                                              libraryName:systemInfoModel.detailsModel.name
                                                         destinationModel:systemInfoModel.destinationModel
                                                         mediaCoordinator:mediaCoordinator
                                             enableUploadToComponentStore:enableUploadToComponentStore];

  [_viewModel addObserver:_destinationViewController];

  _currentStepIndex = DEPublishingStepLibraryDetails;
  _currentStepController = libraryViewController;

  _viewControllers = [NSArray
    arrayWithObjects:libraryViewController, _componentSelectionViewController, _destinationViewController, nil];

  _contentPageController.arrangedObjects = _viewControllers;

  if (enableUploadToComponentStore) {
    [self _fetchStoreInformation];
  }

  return self;
}

- (void)_fetchStoreInformation
{
  auto __weak weakSelf = self;

  [_viewModel asyncGetAllAvailableCategoriesFromStoreWithCompletionOnMainQueue:^(
                NSOrderedSet<DEComponentStoreCategoryModel *> *_Nonnull categories, NSError *_Nullable error) {
    DECReportMustFixIfNotMainThread();
    if (error) {
      // @TODO: - Check if user is logged in, has internet and is possibly on VPN.
    }
    [weakSelf _updateAvailableCategories:categories];
  }];

  [_viewModel asyncGetLibraryFromStoreIfExistsWithCompletionOnMainQueue:^(DEComponentStoreLibrary *_Nullable library,
                                                                          NSError *_Nullable error) {
    DECReportMustFixIfNotMainThread();
    if (error) {
      // @TODO: - Check if user is logged in, has internet and is possibly on VPN.
    }
    [weakSelf _processGraphQLResultWithStoreInformation:library error:error];
  }];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  CGSize size = {.width = kDESystemPublishingWizardWidth, .height = kDESystemPublishingWizardHeight};

  self.preferredContentSize = size;
  self.root.size = [DYSize fromCGSize:size];
  self.root.direction = DYContainerDirectionVertical;

  // Header view.
  NSArray<DESystemPublishingWizardHeaderStepModel *> *const headerModels =
    [_viewControllers map:^DESystemPublishingWizardHeaderStepModel *_Nullable(
                        DESystemPublishingStepViewController *_Nonnull viewController) {
      return [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:viewController.stepTitle
                                                                   subtitle:viewController.stepSubtitle
                                                                 stepStatus:DEPublishingStepStatusDefault];
    }];

  DESystemPublishingWizardHeaderViewModel *const viewModel =
    [[DESystemPublishingWizardHeaderViewModel alloc] initWithModels:headerModels];

  {
    // Header View
    _headerView = [[DESystemPublishingWizardHeaderView alloc] initWithDelegate:self viewModel:viewModel];

    DYNode *headerNode = [DYNode newWithView:_headerView];
    headerNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [self.root addChild:headerNode];
  }

  {
    // Content view
    DYContainer *contentViewContainer = [DYContainer newWithView:(id<DYViewProtocol>)_contentPageController.view];
    contentViewContainer.size = [DYSize Same:DYDimension.Grow];
    [self.root addChild:contentViewContainer];
  }

  {
    // Footer view.
    _footerView = [[DESystemPublishingWizardFooterView alloc] initWithDelegate:self];
    [_footerView setActionButtonEnabled:[_viewControllers.firstObject hasValidContent]];
    DYNode *footerNode = [DYNode newWithView:_footerView];
    footerNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [self.root addChild:footerNode];
  }
}

- (void)_processGraphQLResultWithStoreInformation:(nullable DEComponentStoreLibrary *)storeLibraryInfoModel
                                            error:(nullable NSError *)error
{
  if (error) {
    // @TODO: - Check if user is logged in, has internet and is possibly on VPN.
    return;
  }

  if (storeLibraryInfoModel) {
    DEReportMustFixIf(
      storeLibraryInfoModel.categories.count > 1,
      @"As of this writing, the backend supports multiple categories per library (hence the array), but we're expecting there to only be one category per library. If this has changed, this needs to be updated");
  }

  DESystemPublishingStoreDestinationDetailsModel *const existingStoreDetailsModelOnDisk =
    [_viewModel publishingSystemInfoModel].destinationModel.storeDetailsModel;

  NSString *const tagline = storeLibraryInfoModel.tagline ?: existingStoreDetailsModelOnDisk.tagline;
  DEComponentStoreCategoryModel *const categoryModel =
    [storeLibraryInfoModel.categories firstObject] ?: existingStoreDetailsModelOnDisk.category;
  NSURL *const bannerImageURL = storeLibraryInfoModel.bannerImageURL ?: existingStoreDetailsModelOnDisk.bannerImageURL;

  DESystemPublishingStoreDestinationDetailsModel *const updatedStoreDetailsModel =
    [[DESystemPublishingStoreDestinationDetailsModel alloc] initWithTagline:tagline
                                                                   category:categoryModel
                                                             bannerImageURL:bannerImageURL
                                                         creatingNewLibrary:!storeLibraryInfoModel.isPublished];

  DESystemPublishingDestinationModel *const updatedDestinationModel =
    [[_viewModel publishingSystemInfoModel].destinationModel withStoreDetailsModel:updatedStoreDetailsModel];

  // Update the destination model itself, but don't reconfigure the UI for the store-details.
  // Just in case the user still hasn't toggled the checkbox yet, and still intends to publish locally only.
  [_destinationViewController updateWithDestinationModel:updatedDestinationModel
                                                 andName:[_viewModel publishingSystemInfoModel].detailsModel.name];
}

- (void)_updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)allAvailableCategories
{
  [_destinationViewController updateAvailableCategories:allAvailableCategories];
}

#pragma mark - NSPageControllerDelegate

- (void)pageController:(NSPageController *)pageController didTransitionToObject:(id)object
{
  DESystemPublishingStepViewController *stepController =
    DESafeCastToClass(object, DESystemPublishingStepViewController);
  if (!stepController) {
    DEReportMustFix(@"Could not cast object of type: %@ to expected type of DESystemPublishingStepViewController",
                    object);
    return;
  }

  _currentStepIndex = static_cast<DEPublishingStep>([_viewControllers indexOfObject:stepController]);
  _currentStepController = stepController;
}

- (NSPageControllerObjectIdentifier)pageController:(NSPageController *)pageController identifierForObject:(id)object
{
  DESystemPublishingStepViewController *stepController =
    DESafeCastToClass(object, DESystemPublishingStepViewController);
  if (!stepController) {
    DEReportMustFix(@"Could not cast object of type: %@ to expected type of DESystemPublishingStepViewController",
                    object);
    return nil;
  }

  return [stepController uniqueStepIdentifier];
}

- (NSViewController *)pageController:(NSPageController *)pageController
         viewControllerForIdentifier:(NSPageControllerObjectIdentifier)identifier
{
  // Find the controller that matches the identifier
  auto *controllersMatchingIdentifier =
    [_viewControllers filter:^BOOL(DESystemPublishingStepViewController *_Nonnull controller) {
      return [[controller uniqueStepIdentifier] isEqualToString:identifier];
    }];
  DEReportMustFixIf(controllersMatchingIdentifier.count != 1,
                    @"Expected only one view controller matching identifier: %@. Instead, found: %@",
                    identifier,
                    @(controllersMatchingIdentifier.count));

  return [controllersMatchingIdentifier firstObject];
}

#pragma mark - DESystemPublishingWizardHeaderViewDelegate

- (void)headerView:(DESystemPublishingWizardHeaderView *)headerView didPressStepAtIndex:(NSUInteger)index
{
  [self _goToPublishingStep:index];
}

#pragma mark - DESystemPublishingWizardFooterViewDelegate

- (void)footerViewDidPressCancelButton:(DESystemPublishingWizardFooterView *)footerView
{
  if ([_viewModel hasUnsavedChanges]) {
    [self _showAlertForUnsavedChanges];
  } else {
    [_delegate componentPublishingWizardDidRequestToClose:self];
  }

  if (_contentPageController.selectedIndex != _currentStepIndex) {
    DEReportMustFix(
      @"Enum _currentStepIndex is meant to be the same as NSPageControllers representation selectedIndex");
  }

  [[DEFalcoAnalytics sharedAnalytics] logComponentPublishingClosedAtStep:[self _stepToString:_currentStepIndex]];
}

- (NSString *)_stepToString:(NSUInteger)step
{
  switch (step) {
    case 0:
      return @"Library Details Tab";
    case 1:
      return @"Component Tab";
    case 2:
      return @"Destination Tab";
    default:
      DEReportMustFix(@"Unexpected Step");
      return @"Unexpected step";
  }
}

- (void)_showAlertForUnsavedChanges
{
  NSString *const alertTitle = NSLocalizedString(@"Save Unpublished Changes", nil);
  NSString *const alertDescription =
    NSLocalizedString(@"You have made unpublished changes to this library. Would you like to save your changes?", nil);

  NSAlert *incorrectDimensionsAlert = [NSAlert new];
  [incorrectDimensionsAlert setMessageText:alertTitle];
  [incorrectDimensionsAlert addButtonWithTitle:NSLocalizedString(@"Save changes", nil)];
  [incorrectDimensionsAlert addButtonWithTitle:NSLocalizedString(@"Discard", nil)];
  [incorrectDimensionsAlert setInformativeText:alertDescription];

  const NSModalResponse response = [incorrectDimensionsAlert runModal];

  // User pressed "Save changes"
  if (response == NSAlertFirstButtonReturn) {
    [_viewModel saveChangesRevertingToInitialVersion];
  }

  // Close the wizard, in any case
  [_delegate componentPublishingWizardDidRequestToClose:self];
}

- (void)_goToPublishingStep:(NSUInteger)nextSelectedIndex
{
  const NSUInteger currentSelectedIndex = _currentStepIndex;

  // Update the model
  [_viewModel updateModelWithContentFromCurrentStepController];

  if (nextSelectedIndex <= DEPublishingStepDestination) {
    DEPublishingStepStatus currentStepStatus =
      _currentStepController.hasValidContent ? DEPublishingStepStatusComplete : DEPublishingStepStatusIncomplete;
    // Mark current header as completed/incomplete.
    DESystemPublishingWizardHeaderStepModel *const updatedModel =
      [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:_currentStepController.stepTitle
                                                            subtitle:_currentStepController.stepSubtitleCompleted
                                                          stepStatus:currentStepStatus];
    [_headerView updateModelAtIndex:currentSelectedIndex withModel:updatedModel];

    // could be skipping a step, so mark skipped header as completed/incomplete.
    for (NSUInteger i = currentSelectedIndex; i < nextSelectedIndex; i++) {
      DESystemPublishingStepViewController *const stepViewControllerAtIndex = [_viewControllers objectAtIndex:i];
      DEPublishingStepStatus status =
        stepViewControllerAtIndex.hasValidContent ? DEPublishingStepStatusComplete : DEPublishingStepStatusIncomplete;
      DESystemPublishingWizardHeaderStepModel *const updatedMiddleModel =
        [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:stepViewControllerAtIndex.stepTitle
                                                              subtitle:stepViewControllerAtIndex.stepSubtitleCompleted
                                                            stepStatus:status];

      [_headerView updateModelAtIndex:i withModel:updatedMiddleModel];
    }

    // Advance to next step.
    [self _moveToStepAtIndex:nextSelectedIndex];

    // if on last step, update header immediately
    if (nextSelectedIndex == DEPublishingStepDestination) {
      DESystemPublishingStepViewController *const stepViewControllerAtIndex =
        [_viewControllers objectAtIndex:nextSelectedIndex];
      DEPublishingStepStatus status =
        stepViewControllerAtIndex.hasValidContent ? DEPublishingStepStatusComplete : DEPublishingStepStatusIncomplete;
      DESystemPublishingWizardHeaderStepModel *const updatedLastModel =
        [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:stepViewControllerAtIndex.stepTitle
                                                              subtitle:stepViewControllerAtIndex.stepSubtitleCompleted
                                                            stepStatus:status];
      [_headerView updateModelAtIndex:nextSelectedIndex withModel:updatedLastModel];
    }
  } else {
    // Finished steps, so publish.
    DESystemPublishingDestinationModel *const publishingDestinationModel =
      [[_viewModel publishingSystemInfoModel] destinationModel];
    if (publishingDestinationModel.localExportDirectoryURL && publishingDestinationModel.storeDetailsModel == nil) {
      // Don't require VPN/internet when only publishing locally.
      [self _publishSystem];
    } else {
      [self _publishSystemWithInternetConnection];
    }
  }
}

- (void)footerViewDidPressActionButton:(DESystemPublishingWizardFooterView *)footerView
{
  if (_contentPageController.selectedIndex != _currentStepIndex) {
    DEReportMustFix(
      @"Enum _currentStepIndex is meant to be the same as NSPageControllers representation selectedIndex");
  }

  const NSUInteger currentSelectedIndex = _currentStepIndex;
  const NSUInteger nextSelectedIndex = (currentSelectedIndex + 1);

  [self _goToPublishingStep:nextSelectedIndex];

  [_currentStepController logAnalyticsOnContinue];
}

- (void)_processPublishingAccess:(DEComponentStorePublishingAccess)access
{
  switch (access) {
    case DEComponentStorePublishingAccessGranted: {
      [self _publishSystem];
      break;
    }
    case DEComponentStorePublishingAccessNoConnection: {
      [self _showAlertWithTitle:NSLocalizedString(@"Connect to the Internet", nil)
                        message:NSLocalizedString(@"Please connect to the Internet to publish to the Component Store.",
                                                  nil)];
      break;
    }
    case DEComponentStorePublishingAccessFailed: {
      [self
        _showAlertWithTitle:NSLocalizedString(@"Unable to publish to the Component Store", nil)
                    message:
                      NSLocalizedString(
                        @"An error occurred while publishing to the Component Store. Check your internet connection and try again. If the issue continues, please contact the Origami Team.",
                        nil)];
      break;
    }
    case DEComponentStorePublishingAccessDenied:
    default:
      break;
  }
}

- (void)_publishSystemWithInternetConnection
{
  auto __weak weakSelf = self;
  [[DEComponentStoreManager sharedInstance]
    componentStoreCheckPublishingAccess:^(DEComponentStorePublishingAccess access) {
      [weakSelf _processPublishingAccess:access];
    }];
}

- (void)_showAlertWithTitle:(NSString *)title message:(NSString *)message
{
  NSAlert *incorrectConnectionAlert = [NSAlert new];
  incorrectConnectionAlert.alertStyle = NSAlertStyleCritical;
  [incorrectConnectionAlert setMessageText:title];
  [incorrectConnectionAlert addButtonWithTitle:NSLocalizedString(@"Try Again", nil)];
  [incorrectConnectionAlert addButtonWithTitle:NSLocalizedString(@"Cancel", nil)];
  [incorrectConnectionAlert setInformativeText:message];

  const NSModalResponse response = [incorrectConnectionAlert runModal];

  // User pressed "Try Again"
  if (response == NSAlertFirstButtonReturn) {
    [self _publishSystemWithInternetConnection];
  }
}

- (void)_moveToStepAtIndex:(const NSUInteger)newIndex
{
  if (newIndex >= _viewControllers.count) {
    DEReportMustFix(
      @"Invalid index. Index: %@ was negative or larger than the total number of view controller steps: %@",
      @(newIndex),
      @(_viewControllers.count));
    return;
  }

  [[self.view window] makeFirstResponder:nil];

  if (newIndex == DEPublishingStepDestination) {
    // The next step is the final step in the form. Set title to "Publish"
    [_footerView
      setActionButtonTitle:NSLocalizedString(@"Publish", @"Publish button title for System publishing wizard")];
  } else {
    // Otherwise, set to "Continue"
    [_footerView
      setActionButtonTitle:NSLocalizedString(@"Continue", @"Button title that advances the System publishing wizard")];
  }

  [_contentPageController setSelectedIndex:newIndex];

  [_headerView setSelectedStep:newIndex];

  BOOL enabled = [_currentStepController hasValidContent];
  // next step is last step, validate all steps before allowing to publish
  if (enabled && newIndex == DEPublishingStepDestination) {
    enabled = [self _allStepsHaveValidContent];
  }

  [_footerView setActionButtonEnabled:enabled];
}

- (BOOL)_allStepsHaveValidContent
{
  for (DESystemPublishingStepViewController *const stepViewController in _viewControllers) {
    if (!stepViewController.hasValidContent) {
      return NO;
    }
  }
  return YES;
}

- (void)stepViewController:(DESystemPublishingStepViewController *)controller
  wantsToToggleActionButtonState:(BOOL)isEnabled
{
  if (_contentPageController.selectedIndex != _currentStepIndex) {
    DEReportMustFix(
      @"Enum _currentStepIndex is meant to be the same as NSPageControllers representation selectedIndex");
  }

  // if last controller, validate all steps before allowing to publish
  if (isEnabled && _currentStepIndex == DEPublishingStepDestination) {
    isEnabled = [self _allStepsHaveValidContent];
  }

  [_footerView setActionButtonEnabled:isEnabled];

  if (_currentStepController) {
    DEPublishingStepStatus currentStepStatus =
      _currentStepController.hasValidContent ? DEPublishingStepStatusComplete : DEPublishingStepStatusIncomplete;
    // Mark current header as completed/incomplete.
    DESystemPublishingWizardHeaderStepModel *const updatedModel =
      [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:_currentStepController.stepTitle
                                                            subtitle:_currentStepController.stepSubtitleCompleted
                                                          stepStatus:currentStepStatus];
    [_headerView updateModelAtIndex:_currentStepIndex withModel:updatedModel];
  }
}

#pragma mark - Publish

- (void)_publishSystem
{
  DEComponentPublishingSystemInfoModel *const publishingSystemInfoModel = [_viewModel publishingSystemInfoModel];

  [_delegate componentPublishingWizard:self didBeginPublishingSystemInfoModel:publishingSystemInfoModel];

  auto __weak weakSelf = self;

  [_viewModel
    publishWithProgressOnMainQueue:^(DEComponentLibraryPublisherProgressModel *_Nonnull progress) {
      if (auto strongSelf = weakSelf) {
        [strongSelf->_delegate componentPublishingWizard:strongSelf didUpdatePublishingProgress:progress];
      }
    }
    completionOnMainQueue:^(NSError *_Nullable error) {
      if (auto strongSelf = weakSelf) {
        [strongSelf->_delegate componentPublishingWizard:strongSelf
                                     didFinishPublishing:publishingSystemInfoModel
                                               WithError:error];
      }
    }];
}

- (void)retryPublishing
{
  [_viewModel retryPublishing];
}

- (void)cancelPublishing
{
  [_viewModel cancelPublishing];
}

@end
