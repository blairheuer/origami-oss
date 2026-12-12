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

#import "DESystemPublishingStoreDetailsView.h"

#import <Common/DPlatformFileTypes.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel+Mutations.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <EditorLib/DESystemPublishingDropdownFormRowView.h>
#import <EditorLib/DESystemPublishingImagePickerFormRowView.h>
#import <EditorLib/DESystemPublishingTextFieldFormRowView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEFormDropdownField.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DEImageView.h>
#import <diamond/utils/math.h>

#import "DEExternalMediaCoordinator.h"
#import "DESystemPublishingWizardConstants.h"

static const CGSize kDEBannerImageSize = {
  .width = 83,
  .height = 42,
};

static const NSUInteger kDETaglineMaximumCharacterLimit = 35;
static const CGFloat kDESystemPublishingWizardStoreRowFieldWidth = 250;

static const NSUInteger kDEBannerImageRecommendedWidthInPixels = 670;
static const NSUInteger kDEBannerImageRecommendedHeightInPixels = 320;

static const CGFloat kDEFormRowHeight = 36;
static const CGFloat kDECreateNewLibraryHintHeight = 16.;
static const CGFloat kDETaglineSpacing = 4.;

@interface DESystemPublishingStoreDetailsView () <DEImageViewDelegate>
@end

@implementation DESystemPublishingStoreDetailsView {
  void (^_onDidUpdateStoreDetailModelBlock)(DESystemPublishingStoreDestinationDetailsModel *);
  DESystemPublishingStoreDestinationDetailsModel *_storeDetailsModel;
  __weak id<DEExternalMediaCoordinator> _mediaCoordinator;

  DYLabel *_creatingNewLibraryHint;
  DESystemPublishingTextFieldFormRowView *_taglineRowView;
  DYLabel *_taglineCharacterLimitLabel;
  DESystemPublishingDropdownFormRowView *_categoryRowView;
  DESystemPublishingImagePickerFormRowView *_bannerImageRowView;

  NSOrderedSet<DEComponentStoreCategoryModel *> *_availableCategories;

  NSString *_libraryName;
}

- (instancetype)initWithStoreDetailsModel:(nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
                         mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
              onDidUpdateStoreDetailModel:(DESystemPublishingDidUpdateStoreDetailsBlock)onDidUpdateStoreDetailModelBlock
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  [self updateAvailableCategories:[self _hardcodedCategoryModels]];

  _onDidUpdateStoreDetailModelBlock = onDidUpdateStoreDetailModelBlock;
  if (storeDetailsModel) {
    _storeDetailsModel = storeDetailsModel;
  } else {
    // The user has never modified the "Upload to Store" option.
    // But we initialize this model here so that if the user makes a change, we just update it and notify the superview
    _storeDetailsModel = [[DESystemPublishingStoreDestinationDetailsModel alloc] initWithTagline:@""
                                                                                        category:nil
                                                                                  bannerImageURL:nil
                                                                              creatingNewLibrary:YES];
  }
  _mediaCoordinator = mediaCoordinator;

  CGFloat detailsViewMarginLeftToAlignWithDestinationText =
    kDESystemPublishingWizardCheckboxSize + kDESystemPublishingWizardSpacingBetweenElements;

  DYContainer *contentContainer = [DYContainer newWithView:[DYView new]];
  contentContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  contentContainer.margins = [DYEdgeInsets T:kDESystemPublishingWizardSpacingBetweenElements
                                           R:detailsViewMarginLeftToAlignWithDestinationText
                                           B:0
                                           L:detailsViewMarginLeftToAlignWithDestinationText];

  contentContainer.direction = DYContainerDirectionVertical;

  [self.root addChild:contentContainer];

  contentContainer.verticalSpacing = [DYSpacing Fixed:kDESystemPublishingWizardSpacingBetweenElements];

  auto __weak weakSelf = self;

#pragma mark - Creating new library hint
  _creatingNewLibraryHint = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];

  _creatingNewLibraryHint.backgroundColor = NSColor.clearColor;

  DYNode *createNewLibraryHintNode = [DYNode newWithView:_creatingNewLibraryHint];
  createNewLibraryHintNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDECreateNewLibraryHintHeight]];
  [contentContainer addChild:createNewLibraryHintNode];

#pragma mark - Tagline

  {
    DYContainer *taglineAndCharacterLimitContainer = [DYContainer newWithView:[DYView new]];
    taglineAndCharacterLimitContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    taglineAndCharacterLimitContainer.direction = DYContainerDirectionVertical;
    taglineAndCharacterLimitContainer.alignment = DYAlignmentTopLeft;
    taglineAndCharacterLimitContainer.verticalSpacing = [DYSpacing Fixed:kDETaglineSpacing];
    [contentContainer addChild:taglineAndCharacterLimitContainer];

    NSString *tagline = [_storeDetailsModel tagline] ?: @"";
    if (tagline.length > kDETaglineMaximumCharacterLimit) {
      tagline = [tagline substringWithRange:NSMakeRange(0, kDETaglineMaximumCharacterLimit)];
    }
    NSString *const taglineFieldPlaceholder =
      NSLocalizedString(@"(Required) Write a short description", @"Placeholder text for tagline field");
    _taglineRowView = [[DESystemPublishingTextFieldFormRowView alloc]
      initTextFieldWithLabel:NSLocalizedString(@"Tagline", @"Label for Tagline field")
                 currentText:tagline
                 placeholder:taglineFieldPlaceholder
             onDidEndEditing:nil
             onTextDidChange:^(NSString *newTagline) {
               const auto strongSelf = weakSelf;
               if (!strongSelf) {
                 return;
               }

               if (newTagline.length > kDETaglineMaximumCharacterLimit) {
                 newTagline = [newTagline substringWithRange:NSMakeRange(0, kDETaglineMaximumCharacterLimit)];
                 strongSelf->_taglineRowView.textField.stringValue = newTagline;
               }

               [strongSelf _didUpdateTaglineWithText:newTagline];
             }];

    [_taglineRowView setTextAlignment:NSTextAlignmentLeft];
    [_taglineRowView setLabelSize:CGSize {.width = kDESystemPublishingWizardStepThreeFormRowTitleLabelWidth,
                                          .height = kDYSystemPublishingFormRowTitleHeight}];

    [_taglineRowView setTextFieldSize:CGSize {.width = kDESystemPublishingWizardStoreRowFieldWidth,
                                              .height = kDESystemPublishingWizardFormRowFieldHeight}];

    [_taglineRowView setHeight:kDEFormRowHeight];
    [taglineAndCharacterLimitContainer addChild:[DYNode newWithView:_taglineRowView]];

    _taglineCharacterLimitLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
    _taglineCharacterLimitLabel.backgroundColor = [NSColor clearColor];
    [self _setTaglineCharacterLimitLabelUsingTagline:tagline];

    DYNode *taglineCharacterLimitNode = [DYNode newWithView:_taglineCharacterLimitLabel];
    const CGFloat indent = 8;
    taglineCharacterLimitNode.size = [DYSize W:[DYDimension Fixed:kDESystemPublishingWizardStoreRowFieldWidth - indent]
                                             H:DYDimension.Auto];
    taglineCharacterLimitNode.margins = [DYEdgeInsets
      Left:kDESystemPublishingWizardStepThreeFormRowTitleLabelWidth + kDESystemPublishingWizardCheckboxSize + indent];
    [taglineAndCharacterLimitContainer addChild:taglineCharacterLimitNode];
  }

#pragma mark - Category

  {
    NSArray<NSString *> *const categoryOptionTitles = [self _getCategoryTitlesFromModels:_availableCategories];

    NSString *selectedCategoryOption = _storeDetailsModel.category.name ?: [categoryOptionTitles firstObject];
    if (!selectedCategoryOption) {
      // For linter warnings about nullability
      selectedCategoryOption = @"";
      DEReportMustFix(
        @"The store destination details model: %@ had a null category, and the dropdown options array was empty: %@",
        _storeDetailsModel,
        categoryOptionTitles);
    }
    _categoryRowView = [[DESystemPublishingDropdownFormRowView alloc]
      initDropdownWithLabel:NSLocalizedString(@"Category", nil)
      currentSelectedOption:selectedCategoryOption
            dropdownOptions:categoryOptionTitles
                   onChange:^(NSString *_Nonnull category, NSUInteger index) {
                     [weakSelf _didSelectCategory:category];
                   }];

    [_categoryRowView setTextAlignment:NSTextAlignmentLeft];
    [_categoryRowView setLabelSize:CGSize {
                                     .width = kDESystemPublishingWizardStepThreeFormRowTitleLabelWidth,
                                     .height = kDYSystemPublishingFormRowTitleHeight,
                                   }];

    [_categoryRowView setDropDownSize:CGSize {
                                        .width = kDESystemPublishingWizardStoreRowFieldWidth,
                                        .height = kDESystemPublishingWizardFormRowFieldHeight,
                                      }];
    [contentContainer addChild:[DYNode newWithView:_categoryRowView]];
  }

#pragma mark - Banner Image

  {
    NSImage *bannerImage = nil;
    if (NSURL *const bannerImageURL = _storeDetailsModel.bannerImageURL) {
      bannerImage = [[NSImage alloc] initWithContentsOfURL:bannerImageURL];
      bannerImage.size = kDEBannerImageSize;
    }

    NSString *const recommendedSizeText = [NSString stringWithFormat:@"Upload %@x%@",
                                                                     @(kDEBannerImageRecommendedWidthInPixels),
                                                                     @(kDEBannerImageRecommendedHeightInPixels)];
    _bannerImageRowView = [[DESystemPublishingImagePickerFormRowView alloc]
      initImagePickerWithLabel:NSLocalizedString(@"Banner", @"Label for Banner image picker")
                  currentImage:bannerImage
                     imageSize:kDEBannerImageSize
               recommendedSize:NSLocalizedString(recommendedSizeText, @"Banner Upload instructions")
                 imageDelegate:self
                        target:self
                        action:@selector(_pressedBannerImageButton)];

    [_bannerImageRowView setLabelSize:CGSize {
                                        .width = kDESystemPublishingWizardStepThreeFormRowTitleLabelWidth,
                                        .height = kDYSystemPublishingFormRowTitleHeight,
                                      }];
    [_bannerImageRowView setTextAlignment:NSTextAlignmentLeft];

    [contentContainer addChild:[DYNode newWithView:_bannerImageRowView]];
  }

  return self;
}

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories
{
  // Add the "None" default option at the top of the list.
  NSMutableOrderedSet<DEComponentStoreCategoryModel *> *const updatedCategories =
    [NSMutableOrderedSet orderedSetWithCapacity:availableCategories.count + 1];
  [updatedCategories addObject:[self _defaultNoneCategoryModel]];
  [updatedCategories addObjectsFromArray:[availableCategories array]];

  _availableCategories = [updatedCategories copy];

  [self _setCategoryDropdownViewWithSelectedCategory:_storeDetailsModel.category
                                 availableCategories:_availableCategories];
}

- (void)_setCategoryDropdownViewWithSelectedCategory:(DEComponentStoreCategoryModel *)selectedCategory
                                 availableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categories
{
  NSArray<NSString *> *const categoryOptionTitles = [self _getCategoryTitlesFromModels:categories];

  [_categoryRowView.dropdownField removeAllItems];
  [_categoryRowView.dropdownField addItemsWithTitles:categoryOptionTitles];

  if (NSString *const previouslySelectedCategoryTitle = selectedCategory.name) {
    const NSUInteger indexOfSelectedTitle = [categoryOptionTitles indexOfObject:previouslySelectedCategoryTitle];
    if (indexOfSelectedTitle == NSNotFound) {
      return;
    }
    [_categoryRowView.dropdownField selectItemAtIndex:indexOfSelectedTitle];
  }
}

- (void)setStoreDetails:(DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
{
  _storeDetailsModel = storeDetailsModel;

  [_taglineRowView.textField setStringValue:_storeDetailsModel.tagline];

  [self _setCategoryDropdownViewWithSelectedCategory:_storeDetailsModel.category
                                 availableCategories:_availableCategories];

  if (NSURL *const bannerImageURL = storeDetailsModel.bannerImageURL) {
    NSImage *const bannerImage = [[NSImage alloc] initWithContentsOfURL:bannerImageURL];
    bannerImage.size = kDEBannerImageSize;
    [_bannerImageRowView.imageView setImage:bannerImage];
  }
}

- (void)setLibraryName:(NSString *)libraryName isCreatingNewLibrary:(BOOL)creatingNewLibrary
{
  _libraryName = libraryName;
  NSString *createOrUpdateHint = creatingNewLibrary ? @"Creating a new library: " : @"Updating existing library: ";
  NSString *text = [createOrUpdateHint stringByAppendingFormat:@"\"%@\"", libraryName];
  [_creatingNewLibraryHint
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:text
                              attributes:@{NSForegroundColorAttributeName : [NSColor deTextPrimary]}]];
}

#pragma mark - Row view actions

- (void)_didUpdateTaglineWithText:(NSString *)tagline
{
  _storeDetailsModel = [_storeDetailsModel withTagline:tagline];

  DESafeCallBlock(_onDidUpdateStoreDetailModelBlock, _storeDetailsModel);

  [self _setTaglineCharacterLimitLabelUsingTagline:tagline];
}

- (void)_setTaglineCharacterLimitLabelUsingTagline:(NSString *)tagline
{
  NSUInteger remainingAvailableCharacterCount = (kDETaglineMaximumCharacterLimit - tagline.length);
  if (tagline.length > kDETaglineMaximumCharacterLimit) {
    // If the subtraction results in a negative number, NSUInteger will default Int.Max
    // So just set to 0.
    remainingAvailableCharacterCount = 0;
  }

  NSString *const updatedLimitText =
    [NSString stringWithFormat:@"Characters remaining: %@", @(remainingAvailableCharacterCount)];
  [_taglineCharacterLimitLabel
    setAttributedString:
      [[NSAttributedString alloc]
        initWithString:NSLocalizedString(
                         updatedLimitText,
                         @"Label denoting how many remaining characters that the user can type for the tagline")
            attributes:@{NSForegroundColorAttributeName : [NSColor deTextSecondary]}]];
}

- (void)_didSelectCategory:(NSString *)categoryTitle
{
  DEComponentStoreCategoryModel *const selectedCategoryModel = [self _categoryModelForTitle:categoryTitle];
  if (!selectedCategoryModel) {
    DEReportMustFix(@"Apparently there is no such category model with matching title: %@", categoryTitle);
    return;
  }

  if (selectedCategoryModel == [self _defaultNoneCategoryModel]) {
    // User selected the "None" category. Remove category from the detailsModel.
    _storeDetailsModel = [_storeDetailsModel withCategory:nil];
  } else {
    _storeDetailsModel = [_storeDetailsModel withCategory:selectedCategoryModel];
  }

  DESafeCallBlock(_onDidUpdateStoreDetailModelBlock, _storeDetailsModel);
}

- (void)_pressedBannerImageButton
{
  auto __weak weakSelf = self;
  [_mediaCoordinator showMediaPickerForType:DEResourceTypeImage
                                     window:self.window
                                 completion:^(NSURL *url) {
                                   if (url) {
                                     [weakSelf _updateBannerImageWithURL:url];
                                   }
                                 }];
}

- (void)_updateBannerImageWithURL:(nullable NSURL *)url
{
  if (url) {
    NSImage *const image = [[NSImage alloc] initWithContentsOfURL:url];

    // Unlike the icon/thumbnail images from step 1, the banner image
    // must have the required dimensions. Otherwise, we show an alert
    if (NSImageRep *const imageRep = [[image representations] firstObject]) {
      // Some images report a zero pixel size here; this should be fixed whenever it happens.
      DEReportMustFixIf(imageRep.pixelsWide == 0, @"Unexpectedly found 0 when trying to get pixelWidth from the image");
      DEReportMustFixIf(imageRep.pixelsHigh == 0,
                        @"Unexpectedly found 0 when trying to get pixelHeight from the image");

      // Valid if 1x or 2x the desired size.
      const BOOL valid1x = imageRep.pixelsWide == kDEBannerImageRecommendedWidthInPixels ||
        imageRep.pixelsHigh == kDEBannerImageRecommendedHeightInPixels;
      const BOOL valid2x = diamond::math::FloatsEqual(imageRep.size.width, kDEBannerImageRecommendedWidthInPixels) ||
        diamond::math::FloatsEqual(imageRep.size.height, kDEBannerImageRecommendedHeightInPixels);

      if (!valid1x && !valid2x) {
        auto __weak weakSelf = self;

        NSString *const alertTitle = NSLocalizedString(@"Upload error", nil);
        NSString *const alertDescription = [NSString stringWithFormat:@"Please upload an image that is %@x%@.",
                                                                      @(kDEBannerImageRecommendedWidthInPixels),
                                                                      @(kDEBannerImageRecommendedHeightInPixels)];
        NSString *const localizedAlertDescription = NSLocalizedString(alertDescription, nil);

        NSAlert *incorrectDimensionsAlert = [NSAlert alertWithMessageText:alertTitle
                                                            defaultButton:NSLocalizedString(@"Try Again", nil)
                                                          alternateButton:NSLocalizedString(@"Cancel", nil)
                                                              otherButton:nil
                                                informativeTextWithFormat:@"%@", localizedAlertDescription];
        [incorrectDimensionsAlert setAlertStyle:NSAlertStyleCritical];
        [incorrectDimensionsAlert beginSheetModalForWindow:self.window
                                         completionHandler:^(NSModalResponse returnCode) {
                                           if (returnCode == NSModalResponseOK) {
                                             [weakSelf _pressedBannerImageButton];
                                           }
                                         }];
        return;
      }
    }

    [_bannerImageRowView.imageView setImage:image];
    DEReportMustFixIfNil(image, @"Could not construct a valid image from URL: %@", url);
  } else {
    [_bannerImageRowView.imageView setImage:nil];
  }

  _storeDetailsModel = [_storeDetailsModel withBannerImageURL:url];

  DESafeCallBlock(_onDidUpdateStoreDetailModelBlock, _storeDetailsModel);
}

#pragma mark - DEImageViewDelegate

- (NSArray *)allowedFileExtensionsForImageView:(nonnull DEImageView *)imageView
{
  return [DPlatformFileTypes imageTypes];
}

- (NSArray *)allowedPastedDataContentTypesForImageView:(nonnull DEImageView *)imageView
{
  return @[];
}

- (void)imageView:(nonnull DEImageView *)imageView
  updatedResourceWithURL:(nonnull NSURL *)url
      sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
  [self _updateBannerImageWithURL:url];
}

- (void)imageViewDidDeleteResource:(nonnull DEImageView *)imageView
{
  [self _updateBannerImageWithURL:nil];
}

- (void)imageView:(nonnull DEImageView *)imageView
  updatedResourceWithData:(nonnull NSData *)data
                   ofType:(nonnull NSString *)type
       sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
}

#pragma mark - Utils

- (nullable DEComponentStoreCategoryModel *)_categoryModelForTitle:(NSString *)title
{
  return [[_availableCategories array]
    de_firstObjectPassingTest:^BOOL(
      DEComponentStoreCategoryModel *_Nonnull categoryModel, NSUInteger idx, BOOL *_Nonnull stop) {
      return [categoryModel.name isEqualToString:title];
    }];
}

- (NSArray<NSString *> *)_getCategoryTitlesFromModels:(NSOrderedSet<DEComponentStoreCategoryModel *> *)categoryModels
{
  NSMutableArray<NSString *> *titles = [NSMutableArray arrayWithCapacity:categoryModels.count];

  for (DEComponentStoreCategoryModel *const categoryModel in categoryModels) {
    [titles addObject:categoryModel.name];
  }

  return titles;
}

- (DEComponentStoreCategoryModel *)_defaultNoneCategoryModel
{
  static dispatch_once_t onceToken;
  static DEComponentStoreCategoryModel *noneCategoryOption = nil;
  dispatch_once(&onceToken, ^{
    noneCategoryOption = [[DEComponentStoreCategoryModel alloc] initWithName:NSLocalizedString(@"None", nil)
                                                                  identifier:@""];
  });
  return noneCategoryOption;
}

- (NSOrderedSet<DEComponentStoreCategoryModel *> *)_hardcodedCategoryModels
{
  static dispatch_once_t onceToken;
  static NSMutableOrderedSet<DEComponentStoreCategoryModel *> *categoryModels = nil;
  dispatch_once(&onceToken, ^{
    categoryModels = [NSMutableOrderedSet orderedSetWithArray:@[
      [[DEComponentStoreCategoryModel alloc] initWithName:NSLocalizedString(@"Views", nil)
                                               identifier:@"1871774646501920"],
      [[DEComponentStoreCategoryModel alloc] initWithName:NSLocalizedString(@"Utilities", nil)
                                               identifier:@"633626535189582"],
      [[DEComponentStoreCategoryModel alloc] initWithName:NSLocalizedString(@"Data", nil)
                                               identifier:@"477335627765647"],
      [[DEComponentStoreCategoryModel alloc] initWithName:NSLocalizedString(@"Design Systems", nil)
                                               identifier:@"873530950595432"]
    ]];
  });

  return [categoryModels copy];
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  self.root.size = [DYSize W:[DYDimension Fixed:availableSize.width] H:DYDimension.Auto];

  return [self.root rootSizeComputingIfNecessary];
}

@end
