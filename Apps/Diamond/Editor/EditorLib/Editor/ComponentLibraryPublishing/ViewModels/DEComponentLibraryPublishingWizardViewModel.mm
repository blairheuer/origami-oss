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

#import "DEComponentLibraryPublishingWizardViewModel.h"

#import <Common/DDocument.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryPublisherProgressModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel+Mutations.h>
#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <ComponentStoreModel/DEComponentStoreLibrary.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEComponentLibraryPublisher.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DESharedPatchLibrary.h>
#import <EditorLib/DESharedPatchLoader.h>
#import <EditorLib/DESystemPublishingStepViewController.h>
#import <EditorLib/DEWizardPageController.h>
#import <Model/DEComposition.h>
#import <Utils/DESafeAccess.h>

@implementation DEComponentLibraryPublishingWizardViewModel {
  __weak DEWizardPageController *_pageController;
  __weak DEModelController *_modelController;
  __weak DEDocument *_document;

  DESystemSemanticVersionModel *_initialVersionModel;
  DEComponentPublishingSystemInfoModel *_systemInfoModel;
  BOOL _isCreatingNewSystem;

  DEComponentLibraryPublisher *_componentLibraryPublisher;

  NSHashTable<id<DEComponentPublishingSystemInfoModelObserver>> *_observers;
}

- (instancetype)initWithWizardPageController:(DEWizardPageController *)pageController
                             modelController:(DEModelController *)modelController
                                    document:(DEDocument *)document
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _pageController = pageController;
  _modelController = modelController;
  _document = document;

  _isCreatingNewSystem = NO;
  _systemInfoModel = [self _getSystemInfoModelIsNewSystem:&_isCreatingNewSystem];

  _observers = [NSHashTable weakObjectsHashTable];

  return self;
}

#pragma mark - Getters

- (DEComponentPublishingSystemInfoModel *)publishingSystemInfoModel
{
  return _systemInfoModel;
}

- (BOOL)isNewSystem
{
  return _isCreatingNewSystem;
}

- (void)updateModelWithContentFromCurrentStepController
{
  auto *previousSystemInfoModel = _systemInfoModel;

  _systemInfoModel = [self _getMergedDetailsFromCurrentStepViewController];

  {
    NSString *const previousName = previousSystemInfoModel.detailsModel.name;
    NSString *const updatedName = _systemInfoModel.detailsModel.name;
    if (previousName != updatedName || ![previousName isEqualToString:updatedName]) {
      for (id<DEComponentPublishingSystemInfoModelObserver> obs in _observers) {
        [obs publishingSystemInfoModelDidChangeName:updatedName];
      }
    }
  }
}

- (DEComponentPublishingSystemInfoModel *)_getMergedDetailsFromCurrentStepViewController
{
  DESystemPublishingStepViewController *const currentStepViewController =
    DESafeCastToClass(_pageController.selectedViewController, DESystemPublishingStepViewController);
  if (!currentStepViewController) {
    DEReportMustFix(
      @"Could not cast selected view controller: %@, to expected type DESystemPublishingStepViewController",
      _pageController.selectedViewController);
    return _systemInfoModel;
  }

  DEComponentPublishingSystemInfoModel *const unsavedSystemInfoModel =
    [currentStepViewController formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:_systemInfoModel];

  return unsavedSystemInfoModel;
}

#pragma mark - Saving

- (BOOL)hasUnsavedChanges
{
  // First, merge the user-entered information from the current step into the systemInfoModel.
  // We want to compare this with the original state from when the wizard opened.
  DEComponentPublishingSystemInfoModel *unsavedSystemInfoModelAfterChanges =
    [self _getMergedDetailsFromCurrentStepViewController];

  DEComponentPublishingSystemInfoModel *const systemInfoModelBeforeChanges = _modelController.systemInfoModel;

  if (systemInfoModelBeforeChanges == nil) {
    // If the user is about to create a new system, there wouldn't be a previous model to compare to.
    // systemInfoModelBeforeChanges will be nil, and _isCreatingNewSystem will be YES.
    // Instead, check if they've begun entering information into any of the fields.
    DEReportMustFixIfNot(
      _isCreatingNewSystem,
      @"The systemInfoModel on the modelController was nil, but isCreatinNewSystem is set to NO. This is conflicting.");

    NSString *const identifierFromUnsavedSystemInfoModel = unsavedSystemInfoModelAfterChanges.detailsModel.systemID;
    DEComponentPublishingSystemInfoModel *const blankSystemInfoModel =
      [DEComponentPublishingSystemInfoModel newWithIdentifier:identifierFromUnsavedSystemInfoModel];

    return (![unsavedSystemInfoModelAfterChanges isEqual:blankSystemInfoModel]);
  }

  // Otherwise, compare the previously-configured systemInfoModel with
  // the systemInfoModel the user is currently editing.
  // But since the version is auto-incremented, we want to ignore this and compare everything else.
  DESystemInfoDetailsModel *newDetails = unsavedSystemInfoModelAfterChanges.detailsModel;
  newDetails = [newDetails withVersion:systemInfoModelBeforeChanges.detailsModel.version];
  unsavedSystemInfoModelAfterChanges = [unsavedSystemInfoModelAfterChanges withDetails:newDetails];

  return (![systemInfoModelBeforeChanges isEqual:unsavedSystemInfoModelAfterChanges]);
}

- (void)saveChanges
{
  [self _saveChangesWithInitialVersion:NO];
}

- (void)saveChangesRevertingToInitialVersion
{
  [self _saveChangesWithInitialVersion:YES];
}

- (void)_saveChangesWithInitialVersion:(BOOL)shouldRevertToInitialVersion
{
  _systemInfoModel = [self _getMergedDetailsFromCurrentStepViewController];

  if (shouldRevertToInitialVersion && _initialVersionModel != nil) {
    // Reset the version to the initial version
    DESystemInfoDetailsModel *const detailsModelWithInitialVersion =
      [_systemInfoModel.detailsModel withVersion:_initialVersionModel];
    _systemInfoModel = [_systemInfoModel withDetails:detailsModelWithInitialVersion];
  }

  // Update the ModelController with the new systemInfoModel. This persists the info on disk.
  _modelController.systemInfoModel = _systemInfoModel;
}

- (void)_resetReleaseNotesToDefault
{
  DESystemInfoDetailsModel *const detailsModelWithoutReleaseNotes =
    [_systemInfoModel.detailsModel withReleaseNotes:nil];
  _systemInfoModel = [_systemInfoModel withDetails:detailsModelWithoutReleaseNotes];
  // Update the ModelController with the new systemInfoModel. This persists the info on disk.
  _modelController.systemInfoModel = _systemInfoModel;
}

#pragma mark - Fetching

- (void)asyncGetAllAvailableCategoriesFromStoreWithCompletionOnMainQueue:
  (void (^)(NSOrderedSet<DEComponentStoreCategoryModel *> *_Nonnull categories, NSError *_Nullable error))completion
{
  [[DEComponentStoreManager sharedInstance]
    componentStoreGetAllAvailableCategories:^(NSOrderedSet<DEComponentStoreCategoryModel *> *_Nonnull categories,
                                              NSError *_Nullable error) {
      dispatch_async(dispatch_get_main_queue(), ^{
        completion(categories, error);
      });
    }];
}

- (void)asyncGetLibraryFromStoreIfExistsWithCompletionOnMainQueue:(void (^)(DEComponentStoreLibrary *_Nullable library,
                                                                            NSError *_Nullable error))completion
{
  // Checks if the library exists in the store, and reconfigures the wizard if it does.
  NSString *const systemIdentifier = [self publishingSystemInfoModel].detailsModel.systemID;
  [[DEComponentStoreManager sharedInstance]
    componentStoreGetLibraryWithIdentifier:systemIdentifier
                                  callback:^(DEComponentStoreLibrary *_Nullable library, NSError *_Nullable error) {
                                    dispatch_async(dispatch_get_main_queue(), ^{
                                      completion(library, error);
                                    });
                                  }];
}

#pragma mark - Publishing

- (void)publishWithProgressOnMainQueue:
          (nullable void (^)(DEComponentLibraryPublisherProgressModel *progress))progressBlock
                 completionOnMainQueue:(nullable void (^)(NSError *_Nullable error))completionBlock
{
  [self saveChanges];

  _componentLibraryPublisher = [[DEComponentLibraryPublisher alloc] initWithDocument:_document
                                                                     modelController:_modelController];

  auto __weak weakSelf = self;

  [_componentLibraryPublisher publishWithProgressOnMainQueue:progressBlock
                                       completionOnMainQueue:^(NSError *_Nullable error) {
                                         [weakSelf _handlePublishingCompletedWithError:error
                                                                 completionOnMainQueue:completionBlock];
                                       }];
}

- (void)retryPublishing
{
  [_componentLibraryPublisher retry];
}

- (void)cancelPublishing
{
  [_componentLibraryPublisher cancel];
}

- (void)_handlePublishingCompletedWithError:(nullable NSError *)error
                      completionOnMainQueue:(nullable void (^)(NSError *_Nullable error))completion
{
  DECReportMustFixIfNotMainThread();
  if (error) {
    // Publish failed. Reset to previous model before
    [self saveChangesRevertingToInitialVersion];
  } else {
    // If uploaded to store, trigger a resync of available libraries so that the store will include this update.
    if (auto *const destintationModel = [self publishingSystemInfoModel].destinationModel;
        destintationModel.publishToStore && destintationModel.storeDetailsModel != nil) {
      auto *const store = [DEComponentStoreManager sharedInstance];
      [store componentStoreSyncAllAvailableLibraries];
    }
    // if publishing locally, install the libraries and update the preference panel
    if (NSURL *localExportDirectoryURL = [self publishingSystemInfoModel].destinationModel.localExportDirectoryURL) {
      NSString *const systemFileName = [[[_document.fileURL lastPathComponent] stringByDeletingPathExtension]
        stringByAppendingPathExtension:DSystemDocumentFileExtension];

      NSURL *const systemURL = [localExportDirectoryURL URLByAppendingPathComponent:systemFileName];
      [[DESharedPatchLibrary sharedLibrary] addLocalSourceWithBaseURL:systemURL];
      [[DESharedPatchLoader sharedLoader]
        loadSystemDocumentAtURL:systemURL
                     completion:^(NSArray<NSError *> *_Nonnull errors) {
                       // update Settings > Components > Local Components list
                       [[NSNotificationCenter defaultCenter]
                         postNotificationName:NSNotification.DESystemUpdatedNotification
                                       object:nil];
                     }];
    }

    // Clear release notes for next publishing attempt
    [self _resetReleaseNotesToDefault];
  }

  completion(error);
}

- (void)addObserver:(id<DEComponentPublishingSystemInfoModelObserver>)observer
{
  [_observers addObject:observer];
}

- (void)removeObserver:(id<DEComponentPublishingSystemInfoModelObserver>)observer
{
  [_observers removeObject:observer];
}

#pragma mark - Utils

- (NSString *)systemIDForNewSystem:(nullable DESystemInfoDetailsModel *)detailsModel
{
  // If we have a details model, then we want to check if there is a manual migration defined
  // for this system already and use that system identifier.
  if (detailsModel) {
    if (NSString *const manualMigrationSystemID = [[DEComponentStoreManager sharedInstance]
          componentStoreMigratedSystemIDForLegacySystemID:detailsModel.systemID
                                               systemName:detailsModel.name];
        manualMigrationSystemID.length) {
      return manualMigrationSystemID;
    }
  }

  // Use the componentSourceUUID for the document if it exists to keep these in sync.
  if (NSString *const componentSourceUUID = _modelController.composition.componentSourceUUID.UUID;
      componentSourceUUID.length) {
    return componentSourceUUID;
  }

  // If nothing to use, then just generate one.

  // Note: We used to allow users to specify their system identifier prior to January 2023, so you
  // would see identifiers like "com.meta.ComponentSystem", but in order to avoid conflicts in the
  // component store, we moved to a randomly generated identifier. You may see both formats in use.
  return [NSUUID UUID].UUIDString;
}

- (DEComponentPublishingSystemInfoModel *)_getSystemInfoModelIsNewSystem:(BOOL *_Nullable)isNewSystem
{
  NSURL *const defaultIconURL = [DEComponentPublishingSystemInfoModel componentSystemDefaultIconImageURL];
  NSURL *const defaultThumbnailURL = [DEComponentPublishingSystemInfoModel componentSystemDefaultThumbnailImageURL];
  if (!defaultIconURL || !defaultThumbnailURL) {
    DEReportMustFix(
      @"Unexpectedly found null for either the default Icon or Thumbnail image URLs, which must are bundled images and shoud be nonnull");
    return nil;
  }

  DEComponentPublishingSystemInfoModel *systemInfoModel;
  if (_modelController.systemInfoModel) {
    systemInfoModel = _modelController.systemInfoModel;

    // If were editing an existing system library, we must always increment the version.
    // (e.g. If previous version was 1.0.5, the new version must be 1.0.6 or higher)
    _initialVersionModel = systemInfoModel.detailsModel.version;
    const NSUInteger autoIncrementedRevisionNumber = _initialVersionModel.revision + 1;
    DESystemSemanticVersionModel *const autoIncrementedRevisionModel =
      [systemInfoModel.detailsModel.version withVersionRevision:autoIncrementedRevisionNumber];

    DESystemInfoDetailsModel *detailsModel = systemInfoModel.detailsModel;
    detailsModel = [detailsModel withVersion:autoIncrementedRevisionModel];
    detailsModel = [detailsModel withReleaseNotes:systemInfoModel.detailsModel.releaseNotes];

    // It's unlikely these will be nill, but possible if switching between old/new publishing wizard
    if (systemInfoModel.detailsModel.iconURL == nil) {
      detailsModel = [detailsModel withIconURL:defaultIconURL];
    }
    if (systemInfoModel.detailsModel.thumbnailURL == nil) {
      detailsModel = [detailsModel withThumbnailURL:defaultThumbnailURL];
    }

    // If the system does not have a UUID-based systemID, then give it one and copy the current systemID to the legacySystemID.
    // Note: -[NSUUID initWithUUIDString:] returns nil when the string is not a UUID string, so this does validation for us!
    if ([[NSUUID alloc] initWithUUIDString:detailsModel.systemID] == nil) {
      if (detailsModel.legacySystemID.length) {
        DEReportMustFix(@"System systemID (%@) is not a UUID, but legacySystemID (%@) is not null. Leaving as is.",
                        detailsModel.systemID,
                        detailsModel.legacySystemID);
      } else {
        // Copy current systemID to legacySystemID to persist it.
        detailsModel = [detailsModel withLegacySystemID:detailsModel.systemID];
        // Replace current systemID with a UUID-based one.
        detailsModel = [detailsModel withSystemID:[self systemIDForNewSystem:detailsModel]];
      }
    }

    systemInfoModel = [systemInfoModel withDetails:detailsModel];

    if (isNewSystem) {
      *isNewSystem = NO;
    }
  } else {
    if (isNewSystem) {
      *isNewSystem = YES;
    }

    systemInfoModel = [DEComponentPublishingSystemInfoModel newWithIdentifier:[self systemIDForNewSystem:nil]];
  }

  return systemInfoModel;
}

@end
