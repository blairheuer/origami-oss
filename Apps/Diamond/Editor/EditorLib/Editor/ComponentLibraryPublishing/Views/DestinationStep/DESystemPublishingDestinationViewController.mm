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

#import "DESystemPublishingDestinationViewController.h"

#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel+Mutations.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <Utils/DSetterDefines.h>

#import "DESystemPublishingDestinationSheetView.h"

@implementation DESystemPublishingDestinationViewController {
  DESystemPublishingDestinationSheetView *_mainView;
  DESystemPublishingDestinationModel *_destinationModel;
  BOOL _enableUploadToComponentStore;
  id<DEExternalMediaCoordinator> _mediaCoordinator;
  NSString *_libraryName;
}

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate
                     libraryName:(NSString *)libraryName
                destinationModel:(DESystemPublishingDestinationModel *)destinationModel
                mediaCoordinator:(nonnull id<DEExternalMediaCoordinator>)mediaCoordinator
    enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithDelegate:delegate];
  if (!self) {
    return nil;
  }

  self.title = NSLocalizedString(@"Step 3", @"Destination tab title for System publishing wizard");

  _destinationModel = destinationModel;
  _enableUploadToComponentStore = enableUploadToComponentStore;
  _mediaCoordinator = mediaCoordinator;
  _libraryName = libraryName;
  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  auto __weak weakSelf = self;
  _mainView = [[DESystemPublishingDestinationSheetView alloc]
        initWithDestinationModel:_destinationModel
                     libraryName:_libraryName
                mediaCoordinator:_mediaCoordinator
     onDestinationModelDidChange:^(DESystemPublishingDestinationModel *_Nonnull updatedModel) {
       const auto strongSelf = weakSelf;
       if (!strongSelf) {
         return;
       }

       strongSelf->_destinationModel = updatedModel;

       [strongSelf.delegate stepViewController:strongSelf wantsToToggleActionButtonState:[strongSelf hasValidContent]];
     }
    enableUploadToComponentStore:_enableUploadToComponentStore];
  [self.root addChild:[DYNode newWithView:_mainView]];
}

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories
{
  [_mainView updateAvailableCategories:availableCategories];
}

- (void)updateWithDestinationModel:(DESystemPublishingDestinationModel *)destinationModel
                           andName:(NSString *)libraryName
{
  _destinationModel = destinationModel;
  [_mainView updateWithDestinationModel:destinationModel];
  [_mainView updateLibraryName:libraryName isCreatingNewLibrary:destinationModel.storeDetailsModel.creatingNewLibrary];
}

#pragma mark - DESystemPublishingStepViewController

- (NSString *)stepSubtitle
{
  return NSLocalizedString(@"Publish", @"Destination tab subtitle for System publishing wizard");
}

- (NSString *)stepSubtitleCompleted
{
  BOOL localPublish = _destinationModel.localExportDirectoryURL ? YES : NO;
  BOOL storePublish = _destinationModel.storeDetailsModel ? YES : NO;
  NSString *destinationSubtitle = @"Publish";
  if (localPublish && storePublish) {
    destinationSubtitle = [destinationSubtitle stringByAppendingString:@": Local & Store"];
  } else if (localPublish) {
    destinationSubtitle = [destinationSubtitle stringByAppendingString:@": Local"];
  } else if (storePublish) {
    destinationSubtitle = [destinationSubtitle stringByAppendingString:@": Store"];
  }

  // The third step never displays the completed title. Once the user presses  "Publish", the wizard is dismissed.
  // This is essentially a no-op.
  return [self hasValidContent] ? destinationSubtitle : @"Enter required fields";
}

- (DEComponentPublishingSystemInfoModel *)formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)model
{
  [self _formatContent];

  // Mutate the model with destination info, then return the new instance
  return [model withDestinationModel:_destinationModel];
}

- (void)_formatContent
{
  if (_enableUploadToComponentStore) {
    if (DESystemPublishingStoreDestinationDetailsModel *formattedfStoreDetailsModel =
          _destinationModel.storeDetailsModel) {
      NSString *const trimmedTagline = [formattedfStoreDetailsModel.tagline
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

      formattedfStoreDetailsModel = [formattedfStoreDetailsModel withTagline:trimmedTagline];

      _destinationModel = [_destinationModel withStoreDetailsModel:formattedfStoreDetailsModel];
    }
  }
}

- (BOOL)hasValidContent
{
  // No option has been selected, prevent pressing Publish button.
  if (_destinationModel.localExportDirectoryURL == nil && _destinationModel.storeDetailsModel == nil) {
    return NO;
  }

  // If we have a local export directory, we have to make sure it is still valid.
  if (NSURL *const localExportDirectoryURL = _destinationModel.localExportDirectoryURL) {
    if (![[NSFileManager defaultManager] isWritableFileAtPath:localExportDirectoryURL.path]) {
      return NO;
    }
  }

  if (_enableUploadToComponentStore) {
    // User selected the "Upload to Component Store" option.
    // Make sure they entered text for the tagline.
    if (_destinationModel.storeDetailsModel) {
      return (_destinationModel.storeDetailsModel.tagline.length > 0);
    }
  }

  // For all other cases, the step has valid content.
  return YES;
}

- (void)logAnalyticsOnContinue
{
  // Nothing to log here. The "Continue" button becomes "Publish" at this step.
  // No-op to prevent calling superclass function
}

#pragma mark DEComponentPublishingSystemInfoModelObserver

- (void)publishingSystemInfoModelDidChangeName:(NSString *)libaryName
{
  [_mainView updateLibraryName:libaryName isCreatingNewLibrary:_destinationModel.storeDetailsModel.creatingNewLibrary];
}

@end
