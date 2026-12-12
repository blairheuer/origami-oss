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

#import "DESystemPublishingDestinationSheetView.h"

#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel+Mutations.h>
#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEVerticallyCenteredTextField.h>

#import "DEExternalMediaCoordinator.h"
#import "DESystemPublishingLocalDestinationView.h"
#import "DESystemPublishingStoreDestinationView.h"
#import "DESystemPublishingWizardConstants.h"

@implementation DESystemPublishingDestinationSheetView {
  DESystemPublishingDestinationModel *_destinationModel;

  void (^_onDestinationModelDidChangeBlock)(DESystemPublishingDestinationModel *);

  NSURL *_lastConfiguredLocalDestinationURL;
  DESystemPublishingStoreDestinationDetailsModel *_lastConfiguredStoreDetails;

  DESystemPublishingLocalDestinationView *_localDestinationView;
  DESystemPublishingStoreDestinationView *_storeDestinationView;
  BOOL _enableUploadToComponentStore;

  NSString *_libraryName;
}

- (instancetype)initWithDestinationModel:(DESystemPublishingDestinationModel *)destinationModel
                             libraryName:(NSString *)libraryName
                        mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
             onDestinationModelDidChange:
               (void (^)(DESystemPublishingDestinationModel *updatedModel))onDestinationModelDidChange
            enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithFrame:NSZeroRect];
  if (self == nil) {
    return nil;
  }

  _destinationModel = destinationModel;
  _enableUploadToComponentStore = enableUploadToComponentStore;
  _libraryName = libraryName;
  _onDestinationModelDidChangeBlock = onDestinationModelDidChange;
  _lastConfiguredLocalDestinationURL = destinationModel.localExportDirectoryURL;
  _lastConfiguredStoreDetails = destinationModel.storeDetailsModel;

  self.backgroundColor = [NSColor deWashLightest];
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;
  self.root.paddings = [DYEdgeInsets Same:kDESystemPublishingWizardPadding];
  self.root.verticalSpacing = [DYSpacing Fixed:16.f];

  auto __weak weakSelf = self;

#pragma mark - Publish Locally

  {
    NSString *const lastSelectedLocalExportURLPath = [destinationModel.localExportDirectoryURL path] ?: @"";
    _localDestinationView =
      [[DESystemPublishingLocalDestinationView alloc] initWithDestinationURLString:lastSelectedLocalExportURLPath
        onCheckboxChange:^(DESystemPublishingLocalDestinationView *view, BOOL isChecked) {
          [weakSelf _handleLocalDestinationView:view didToggleCheckbox:isChecked];
        }
        onDestinationButtonPressed:^(DESystemPublishingLocalDestinationView *view) {
          [weakSelf _showFinderPanelForLocalDestinationView:view];
        }
        enableUploadToComponentStore:enableUploadToComponentStore];

    DYNode *localDestinationViewNode = [DYNode newWithView:_localDestinationView];
    if (!enableUploadToComponentStore) {
      if (lastSelectedLocalExportURLPath.length == 0) {
        [self _updateLocalDestinationView:_localDestinationView
           withNewLocalExportDirectoryURL:[self _defaultDestinationURL]];
      }
    }

    [self.root addChild:localDestinationViewNode];

    [self _configureDestinationViewNode:localDestinationViewNode withView:_localDestinationView];

    if (destinationModel.localExportDirectoryURL != nil) {
      [_localDestinationView setPublishLocallyIsChecked:YES];
    }
  }

#pragma mark - Publish To Store

  {
    if (enableUploadToComponentStore) {
      _storeDestinationView =
        [[DESystemPublishingStoreDestinationView alloc] initWithStoreDetailsModel:destinationModel.storeDetailsModel
          mediaCoordinator:mediaCoordinator
          checkboxIsChecked:destinationModel.publishToStore
          onCheckboxChange:^(DESystemPublishingStoreDestinationView *view, BOOL isChecked) {
            [weakSelf _handleStoreDestinationView:view didToggleCheckbox:isChecked];
          }
          onDidUpdateStoreDetailModel:^(DESystemPublishingStoreDestinationDetailsModel *updatedDetailsModel) {
            [weakSelf _updateDestinationModelWithNewStoreDetails:updatedDetailsModel];
          }
          enableUploadToComponentStore:enableUploadToComponentStore];

      DYNode *storeDestinationNode = [DYNode newWithView:_storeDestinationView];
      [self.root addChild:storeDestinationNode];

      [self _configureDestinationViewNode:storeDestinationNode withView:_storeDestinationView];

      [self updateLibraryName:_libraryName isCreatingNewLibrary:_lastConfiguredStoreDetails.creatingNewLibrary];
    }
  }

  return self;
}

- (void)_configureDestinationViewNode:(DYNode *)destinationNode withView:(NSView *)destinationView
{
  // Setup the standard border around the destination view
  destinationView.wantsLayer = YES;
  destinationView.layer.cornerRadius = 6.;
  destinationView.layer.borderColor = [NSColor colorWithWhite:0. alpha:0.15].CGColor;
  destinationView.layer.borderWidth = 1;

  destinationNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
}

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories
{
  if (_enableUploadToComponentStore) {
    [_storeDestinationView updateAvailableCategories:availableCategories];
  }
}

- (void)updateWithDestinationModel:(DESystemPublishingDestinationModel *)destinationModel
{
  NSURL *const localExportDirectoryURL = destinationModel.localExportDirectoryURL;
  if (NSString *const localExportDirectoryURLPath = [localExportDirectoryURL path]) {
    [_localDestinationView setDestinationURLString:localExportDirectoryURLPath];
  }
  [_localDestinationView setPublishLocallyIsChecked:localExportDirectoryURL != nil];

  if (_enableUploadToComponentStore) {
    DESystemPublishingStoreDestinationDetailsModel *const storeDetailsModel = destinationModel.storeDetailsModel;
    if (storeDetailsModel) {
      _lastConfiguredStoreDetails = storeDetailsModel;
    }
    [_storeDestinationView setUploadToStoreIsChecked:destinationModel.publishToStore];
  }
}

- (void)updateLibraryName:(NSString *)libraryName isCreatingNewLibrary:(BOOL)creatingNewLibrary
{
  _libraryName = libraryName;
  [_storeDestinationView updateLibraryName:libraryName isCreatingNewLibrary:creatingNewLibrary];
}

#pragma mark - Local Destination View

- (void)_showFinderPanelForLocalDestinationView:(DESystemPublishingLocalDestinationView *)view
{
  NSOpenPanel *const panel = [NSOpenPanel openPanel];
  panel.canCreateDirectories = YES;
  panel.canChooseDirectories = YES;
  panel.canChooseFiles = NO;
  panel.allowsOtherFileTypes = NO;
  panel.extensionHidden = YES;

  auto __weak weakSelf = self;
  [panel beginWithCompletionHandler:^(NSModalResponse result) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (result == NSModalResponseOK) {
        [weakSelf _updateLocalDestinationView:view withNewLocalExportDirectoryURL:panel.directoryURL];
      } else if (result == NSModalResponseCancel) {
        // Return to previous state
        [weakSelf _handleDidCancelFinderPanelForLocalDestinationView:view];
      }
    });
  }];
}

- (void)_updateLocalDestinationView:(DESystemPublishingLocalDestinationView *)view
     withNewLocalExportDirectoryURL:(NSURL *)selectedDestinationURL
{
  NSString *const urlString = [selectedDestinationURL path];

  [view setDestinationURLString:urlString];
  [view toggleDestinationButtonIsHidden:NO];

  [self _updateDestinationModelWithLocalExportURL:selectedDestinationURL];
}

- (void)_handleDidCancelFinderPanelForLocalDestinationView:(DESystemPublishingLocalDestinationView *)view
{
  if (NSURL *const selectedDestinationURL = _lastConfiguredLocalDestinationURL) {
    [view setPublishLocallyIsChecked:YES];
    [view toggleDestinationButtonIsHidden:NO];
    [view setDestinationURLString:[selectedDestinationURL path]];
  } else {
    [view setPublishLocallyIsChecked:NO];
    [view toggleDestinationButtonIsHidden:YES];
  }
}

- (void)_handleLocalDestinationView:(DESystemPublishingLocalDestinationView *)view didToggleCheckbox:(BOOL)isChecked
{
  if (isChecked) {
    if (NSURL *const selectedDestinationURL = _lastConfiguredLocalDestinationURL) {
      // User previously selected a destination, then toggled the checkbox off. Restore that selected destination.
      [view toggleDestinationButtonIsHidden:NO];
      [view setDestinationURLString:[selectedDestinationURL path]];
      [self _updateDestinationModelWithLocalExportURL:selectedDestinationURL];
    } else {
      [self _updateLocalDestinationView:view withNewLocalExportDirectoryURL:[self _defaultDestinationURL]];
    }
  } else {
    [view toggleDestinationButtonIsHidden:YES];
    [self _updateDestinationModelWithLocalExportURL:nil];
  }

  [self.root setNeedsLayout];
}

- (void)_updateDestinationModelWithLocalExportURL:(nullable NSURL *)newLocalExportDestinationURL
{
  _destinationModel = [_destinationModel withLocalExportDirectoryURL:newLocalExportDestinationURL];

  DESafeCallBlock(_onDestinationModelDidChangeBlock, _destinationModel);

  // Keep track of the last nonnull local-export-URL the user selected.
  // If they toggle the checkbox off then on again, we can restore the URL they selected.
  if (newLocalExportDestinationURL != nil) {
    _lastConfiguredLocalDestinationURL = newLocalExportDestinationURL;
  }
}

- (NSURL *)_defaultDestinationURL
{
  return NSDocumentController.sharedDocumentController.currentDocument.fileURL.URLByDeletingLastPathComponent;
}

#pragma mark - Store Destination View

- (void)_handleStoreDestinationView:(DESystemPublishingStoreDestinationView *)view didToggleCheckbox:(BOOL)isChecked
{
  [self _updateDestinationModelWithPublishToStore:isChecked];

  if (isChecked) {
    if ([DEComponentStoreManager sharedInstance].componentStoreUserIsLoggedIn) {
      DESystemPublishingStoreDestinationDetailsModel *const newStoreDetailsModel =
        [self _getNewStoreDetailsModelIfCheckboxIsChecked];
      [self _updateDestinationModelWithNewStoreDetails:newStoreDetailsModel];
    } else {
      // User was not logged in, prompt them for log in, then continue

      [view setUploadToStoreIsChecked:NO];

      auto __weak weakSelf = self;

      [[DEComponentStoreManager sharedInstance] componentStoreLogInWithCompletion:^(BOOL loggedIn) {
        const auto strongSelf = weakSelf;
        if (!strongSelf) {
          return;
        }
        if (loggedIn) {
          [view setUploadToStoreIsChecked:YES];
          DESystemPublishingStoreDestinationDetailsModel *const newStoreDetailsModel =
            [strongSelf _getNewStoreDetailsModelIfCheckboxIsChecked];
          [strongSelf _updateDestinationModelWithNewStoreDetails:newStoreDetailsModel];
        } else {
          // Login failed
        }
      }];
    }
  }

  [self.root setNeedsLayout];
}

- (DESystemPublishingStoreDestinationDetailsModel *)_getNewStoreDetailsModelIfCheckboxIsChecked
{
  DESystemPublishingStoreDestinationDetailsModel *newStoreDetailsModel = nil;

  if (DESystemPublishingStoreDestinationDetailsModel *const lastConfiguredStoreDetails = _lastConfiguredStoreDetails) {
    newStoreDetailsModel = lastConfiguredStoreDetails;
  } else {
    // First time pressing the checkbox. Create a new blank details model.
    // This is invalid though. The tagline is nonnull and must be nonempty string.
    // The Continue button will be disabled until the user enters a string
    newStoreDetailsModel = [[DESystemPublishingStoreDestinationDetailsModel alloc] initWithTagline:@""
                                                                                          category:nil
                                                                                    bannerImageURL:nil
                                                                                creatingNewLibrary:YES];
  }

  return newStoreDetailsModel;
}

- (void)_updateDestinationModelWithNewStoreDetails:
  (nullable DESystemPublishingStoreDestinationDetailsModel *)newStoreDetailsModel
{
  _destinationModel = [_destinationModel withStoreDetailsModel:newStoreDetailsModel];

  DESafeCallBlock(_onDestinationModelDidChangeBlock, _destinationModel);

  // Keep track of the last nonnull store-details the user entered.
  // If they toggle the checkbox off then on again, we can restore the info they entered.
  if (newStoreDetailsModel != nil) {
    _lastConfiguredStoreDetails = newStoreDetailsModel;

    [_storeDestinationView setStoreDetails:_lastConfiguredStoreDetails];
    [_storeDestinationView updateLibraryName:_libraryName isCreatingNewLibrary:newStoreDetailsModel.creatingNewLibrary];
  }
}

- (void)_updateDestinationModelWithPublishToStore:(BOOL)publishToStore
{
  _destinationModel = [_destinationModel withPublishToStore:publishToStore];

  DESafeCallBlock(_onDestinationModelDidChangeBlock, _destinationModel);
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return availableSize;
}

@end
