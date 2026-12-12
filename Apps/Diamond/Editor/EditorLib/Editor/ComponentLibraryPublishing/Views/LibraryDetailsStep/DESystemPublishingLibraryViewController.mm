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

#import "DESystemPublishingLibraryViewController.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel+Mutations.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEComponentPublishingSystemExporter.h>
#import <EditorLib/DEExternalMediaCoordinator.h>
#import <EditorLib/DEInsertionModel+Resources.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DESystemPublishingLibraryView.h>
#import <EditorLib/DESystemPublishingWizardConstants.h>
#import <EditorLib/NSViewController+DEAnalytics.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DECommonPatches.h>

static NSString *const kDEIconDefaultImageName = @"icon_component_bordered";
static NSString *const kDEThumbnailDefaultImageName = @"welcome_window_component_placeholder";
static NSString *const kDEFilePNGExtension = @"png";

@interface DESystemPublishingLibraryViewController () <DESystemPublishingLibraryViewDelegate>
@end

@implementation DESystemPublishingLibraryViewController {
  __weak id<DEExternalMediaCoordinator> _mediaCoordinator;

  // The initial version that we are uploading. This must be initialized only once
  DESystemSemanticVersionModel *_initialVersionModel;
  DESystemInfoDetailsModel *_libraryDetailsModel;
  BOOL _isNewSystem;
  DESystemPublishingLibraryView *_libraryView;
  BOOL _enableUploadToComponentStore;
}

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardStepDelegate>)delegate
                    detailsModel:(DESystemInfoDetailsModel *)detailsModel
                     isNewSystem:(BOOL)isNewSystem
                mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
    enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithDelegate:delegate];
  if (!self) {
    return nil;
  }

  _libraryDetailsModel = detailsModel;
  _isNewSystem = isNewSystem;
  _mediaCoordinator = mediaCoordinator;
  _initialVersionModel = _libraryDetailsModel.version;
  _enableUploadToComponentStore = enableUploadToComponentStore;

  self.title = NSLocalizedString(@"Step 1", @"Library details tab title for System publishing wizard");
  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  _libraryView = [[DESystemPublishingLibraryView alloc] initWithModel:_libraryDetailsModel
                                                  andMediaCoordinator:_mediaCoordinator
                                                          andDelegate:self
                                         enableUploadToComponentStore:_enableUploadToComponentStore];
  [self.root addChild:[DYNode newWithView:_libraryView]];
}

#pragma mark - DESystemPublishingLibraryViewDelegate

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
             didUpdatePreferredContentSize:(CGSize)size
{
  self.preferredContentSize = size;
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                       didChangeSystemName:(NSString *)systemName
{
  _libraryDetailsModel = [_libraryDetailsModel withName:systemName];

  const BOOL allFieldsAreValid = [self hasValidContent];
  [self.delegate stepViewController:self wantsToToggleActionButtonState:allFieldsAreValid];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                 didChangeSystemAuthorName:(NSString *)authorName
{
  _libraryDetailsModel = [_libraryDetailsModel withAuthor:authorName];

  const BOOL allFieldsAreValid = [self hasValidContent];
  [self.delegate stepViewController:self wantsToToggleActionButtonState:allFieldsAreValid];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                didChangeSystemDescription:(NSString *)systemDescription
{
  _libraryDetailsModel = [_libraryDetailsModel withSystemDescription:systemDescription];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
          didEndEditingSystemVersionString:(NSString *)newSystemVersion
{
  NSString *userFacingErrorMessage = nil;
  DESystemSemanticVersionModel *const versionToCompareWith = _isNewSystem ? nil : _initialVersionModel;

  DESystemSemanticVersionModel *const newVersionModel =
    [DESystemSemanticVersionModel newVersionFromString:newSystemVersion
                         mustBeGreaterOrEqualToVersion:versionToCompareWith
                       localizedUserFacingErrorMessage:&userFacingErrorMessage];

  // Valid, so would update correctly on did change method below, just return.
  if (!userFacingErrorMessage && newVersionModel) {
    return;
  }

  // Invalid, so clear warning message and reset to previously-valid string.
  [_libraryView setVersionText:[_initialVersionModel toString]];
  _libraryDetailsModel = [_libraryDetailsModel withVersion:_initialVersionModel];
  [_libraryView toggleVersionWarningWithText:nil];

  const BOOL allFieldsAreValid = [self hasValidContent];
  [self.delegate stepViewController:self wantsToToggleActionButtonState:allFieldsAreValid];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
              didChangeSystemVersionString:(NSString *)newSystemVersion
{
  NSString *userFacingErrorMessage = nil;
  DESystemSemanticVersionModel *const versionToCompareWith = _isNewSystem ? nil : _initialVersionModel;

  DESystemSemanticVersionModel *const newVersionModel =
    [DESystemSemanticVersionModel newVersionFromString:newSystemVersion
                         mustBeGreaterOrEqualToVersion:versionToCompareWith
                       localizedUserFacingErrorMessage:&userFacingErrorMessage];

  // Invalid, show warning message and disable continue button.
  if (userFacingErrorMessage || !newVersionModel) {
    [_libraryView toggleVersionWarningWithText:userFacingErrorMessage];
    [self.delegate stepViewController:self wantsToToggleActionButtonState:NO];
    return;
  }

  // Valid, so store, clear warning message, and validate the entire form.
  _libraryDetailsModel = [_libraryDetailsModel withVersion:newVersionModel];
  [_libraryView toggleVersionWarningWithText:nil];

  const BOOL allFieldsAreValid = [self hasValidContent];
  [self.delegate stepViewController:self wantsToToggleActionButtonState:allFieldsAreValid];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
               didChangeSystemReleaseNotes:(NSString *)systemReleaseNotes
{
  _libraryDetailsModel = [_libraryDetailsModel withReleaseNotes:systemReleaseNotes];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
                   didChangeSystemKeywords:(NSArray<NSString *> *)systemKeywords
{
  _libraryDetailsModel = [_libraryDetailsModel withKeywords:systemKeywords];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
               didChangeSystemIconImageURL:(nullable NSURL *)iconImageURL
{
  if (!iconImageURL) {
    // User deleted the image. All libraries must have a nonnull icon image/URL. Fallback to the default image/URL
    NSURL *const defaultIconImageURL = [self.class componentSystemDefaultIconImageURL];
    NSImage *const defaultIconImage = [self.class componentSystemDefaultIconImage];

    if (!defaultIconImageURL || !defaultIconImage) {
      DEReportMustFix(
        @"The icon image and URL must be nonnull. Expected default bundled image URL: %@ and image: %@ to be nonnull",
        defaultIconImageURL,
        defaultIconImage);
      return;
    }

    _libraryDetailsModel = [_libraryDetailsModel withIconURL:defaultIconImageURL];

    [_libraryView setIconImage:defaultIconImage];

    return;
  }

  _libraryDetailsModel = [_libraryDetailsModel withIconURL:iconImageURL];
}

- (void)systemPublishingLibraryDetailsView:(DESystemPublishingLibraryView *)view
          didChangeSystemThumbnailImageURL:(nullable NSURL *)thumbnailImageURL
{
  if (!thumbnailImageURL) {
    // User deleted the image. All libraries must have a nonnull thumbnail image/URL. Fallback to the default image/URL

    NSURL *const defaultThumbnailImageURL = [self.class componentSystemDefaultThumbnailImageURL];
    NSImage *const defaultThumbnailImage = [self.class componentSystemDefaultThumbnailImage];

    if (!defaultThumbnailImageURL || !defaultThumbnailImage) {
      DEReportMustFix(
        @"The thumbnail image and URL must be nonnull. Expected default bundled image URL: %@ and image: %@ to be nonnull",
        defaultThumbnailImageURL,
        defaultThumbnailImage);
      return;
    }

    _libraryDetailsModel = [_libraryDetailsModel withThumbnailURL:defaultThumbnailImageURL];

    [_libraryView setThumbnailImage:defaultThumbnailImage];

    return;
  }

  _libraryDetailsModel = [_libraryDetailsModel withThumbnailURL:thumbnailImageURL];
}

#pragma mark - Form validation

static BOOL _stringIsEmpty(NSString *string)
{
  const BOOL stringIsEmpty = string.length == 0;
  const BOOL stringContainsOnlyWhiteSpace =
    [string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].length == 0;

  return (stringIsEmpty || stringContainsOnlyWhiteSpace);
}

#pragma mark - DESystemPublishingStepViewController

- (NSString *)stepSubtitle
{
  return NSLocalizedString(@"Library", @"Library Details tab subtitle for System publishing wizard");
}

- (NSString *)stepSubtitleCompleted
{
  NSString *libString = [NSString stringWithFormat:@"Library: %@", _libraryDetailsModel.name];
  return [self hasValidContent] ? libString : @"Fill required fields";
}

- (DEComponentPublishingSystemInfoModel *)formatContentAndMergeDetailsFromThisStepIntoSystemInfoModel:
  (DEComponentPublishingSystemInfoModel *)model
{
  [self _formatContent];

  // Mutate the model with library details, then return a new instance
  return [model withDetails:_libraryDetailsModel];
}

- (void)_formatContent
{
  NSString *const trimmedSystemName =
    [_libraryDetailsModel.name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

  NSString *const trimmedAuthorName =
    [_libraryDetailsModel.author stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

  NSString *const trimmedDescription = [_libraryDetailsModel.systemDescription
    stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

  NSString *const trimmedReleaseNotes =
    [_libraryDetailsModel.releaseNotes stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

  _libraryDetailsModel = [_libraryDetailsModel withName:trimmedSystemName];
  _libraryDetailsModel = [_libraryDetailsModel withAuthor:trimmedAuthorName];
  _libraryDetailsModel = [_libraryDetailsModel withSystemDescription:trimmedDescription];
  _libraryDetailsModel = [_libraryDetailsModel withReleaseNotes:trimmedReleaseNotes];

  [_libraryView updateWithDetails:_libraryDetailsModel];
}

- (BOOL)hasValidContent
{
  const BOOL systemNameIsValid = !_stringIsEmpty(_libraryDetailsModel.name);
  const BOOL systemAuthorNameIsValid = !_stringIsEmpty(_libraryDetailsModel.author);

  const NSComparisonResult systemVersionComparison = [_libraryDetailsModel.version compare:_initialVersionModel];
  const BOOL systemVersionIsValid = systemVersionComparison != NSOrderedAscending;

  return (systemNameIsValid && systemAuthorNameIsValid && systemVersionIsValid);
}

#pragma mark - Analytics

- (void)logAnalyticsOnContinue
{
  // Since Component Store V2, users cannot enter a custom ID. Default to YES or remove this
  const BOOL userDidEnterCustomIdentifier = YES;
  const BOOL userDidChangeVersion = (_initialVersionModel != _libraryDetailsModel.version);
  // Since Component Store V2, this cannot be null.
  const BOOL userDidIncludeIconImage = YES;

  // Since Component Store V2, these properties are not configured in the wizard.
  const BOOL textStylesIncluded = NO;
  const BOOL colorsIncluded = NO;
  const BOOL dataIncluded = NO;

  [self trackComponentSystemPublishingMetadataEntry:DEComponentSystemPublishingInteractionResultPressedContinue
                                 descriptionEntered:![_libraryDetailsModel.systemDescription isEqualToString:@""]
                      customSystemIdentifierEntered:userDidEnterCustomIdentifier
                               customVersionEntered:userDidChangeVersion
                                       iconIncluded:userDidIncludeIconImage
                                 textStylesIncluded:textStylesIncluded
                                     colorsIncluded:colorsIncluded
                                       dataIncluded:dataIncluded
                                        isNewSystem:_isNewSystem];
}

#pragma mark Utils

+ (nullable NSURL *)componentSystemDefaultIconImageURL
{
  return [[NSBundle bundleForClass:self.class] URLForResource:kDEIconDefaultImageName
                                                withExtension:kDEFilePNGExtension];
}

+ (nullable NSURL *)componentSystemDefaultThumbnailImageURL
{
  return [[NSBundle bundleForClass:self.class] URLForResource:kDEThumbnailDefaultImageName
                                                withExtension:kDEFilePNGExtension];
}

+ (nullable NSImage *)componentSystemDefaultIconImage
{
  return [self.class bundleImageNamed:kDEIconDefaultImageName];
}

+ (nullable NSImage *)componentSystemDefaultThumbnailImage
{
  return [self.class bundleImageNamed:kDEThumbnailDefaultImageName];
}

@end
