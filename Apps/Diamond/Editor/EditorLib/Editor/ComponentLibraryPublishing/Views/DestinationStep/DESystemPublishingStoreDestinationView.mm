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

#import "DESystemPublishingStoreDestinationView.h"

#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <Utils/DESafeAccess.h>

#import "DEExternalMediaCoordinator.h"
#import "DESystemPublishingCheckboxDetailsView.h"
#import "DESystemPublishingStoreDetailsView.h"
#import "DESystemPublishingWizardConstants.h"

@implementation DESystemPublishingStoreDestinationView {
  DESystemPublishingCheckboxDetailsView *_checkboxDetailsView;
  DESystemPublishingStoreDetailsView *_storeDetailsView;
  DYNode *_storeDetailsNode;

  void (^_onCheckboxChangeBlock)(DESystemPublishingStoreDestinationView *, BOOL);
}

- (instancetype)initWithStoreDetailsModel:(nullable DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
                         mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                        checkboxIsChecked:(BOOL)checkboxIsChecked
                         onCheckboxChange:(void (^)(DESystemPublishingStoreDestinationView *view,
                                                    BOOL isChecked))onCheckboxChange
              onDidUpdateStoreDetailModel:(DESystemPublishingDidUpdateStoreDetailsBlock)onDidUpdateStoreDetailModelBlock
             enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _onCheckboxChangeBlock = onCheckboxChange;

  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;
  self.root.paddings = [DYEdgeInsets Same:kDESystemPublishingWizardSpacingBetweenElements];

  auto __weak weakSelf = self;

#pragma mark - Checkbox view

  {
    _checkboxDetailsView = [[DESystemPublishingCheckboxDetailsView alloc]
                     initWithTitle:NSLocalizedString(@"Upload to Component Store", nil)
                          subtitle:NSLocalizedString(@"Share your components with the community", nil)
                  onCheckboxChange:^(BOOL isChecked) {
                    [weakSelf _handleCheckboxIsChecked:isChecked];
                  }
      enableUploadToComponentStore:enableUploadToComponentStore];
    [_checkboxDetailsView toggleCheckbox:checkboxIsChecked];
    [self.root addChild:[DYNode newWithView:_checkboxDetailsView]];
  }

#pragma mark - Store Details View

  {
    _storeDetailsView =
      [[DESystemPublishingStoreDetailsView alloc] initWithStoreDetailsModel:storeDetailsModel
                                                           mediaCoordinator:mediaCoordinator
                                                onDidUpdateStoreDetailModel:onDidUpdateStoreDetailModelBlock];

    _storeDetailsNode = [DYNode newWithView:_storeDetailsView];
    [self.root addChild:_storeDetailsNode];
    // Details are shown only when checked.
    _storeDetailsNode.enable = checkboxIsChecked;
  }

  return self;
}

- (void)updateAvailableCategories:(NSOrderedSet<DEComponentStoreCategoryModel *> *)availableCategories
{
  [_storeDetailsView updateAvailableCategories:availableCategories];
}

- (void)setUploadToStoreIsChecked:(BOOL)isChecked
{
  [_checkboxDetailsView toggleCheckbox:isChecked];
  [self _handleCheckboxIsChecked:isChecked];
}

- (BOOL)uploadToStoreIsChecked
{
  return [_checkboxDetailsView checkBoxIsChecked];
}

- (void)setStoreDetails:(DESystemPublishingStoreDestinationDetailsModel *)storeDetailsModel
{
  [_storeDetailsView setStoreDetails:storeDetailsModel];
}

- (void)updateLibraryName:(NSString *)libraryName isCreatingNewLibrary:(BOOL)creatingNewLibrary
{
  [_storeDetailsView setLibraryName:libraryName isCreatingNewLibrary:creatingNewLibrary];
}

- (void)_handleCheckboxIsChecked:(BOOL)isChecked
{
  _storeDetailsNode.enable = isChecked;

  [self.root setNeedsLayout];

  DESafeCallBlock(_onCheckboxChangeBlock, self, isChecked);
}

- (CGSize)autoSize:(CGSize)availableSize
{
  self.root.size = [DYSize W:[DYDimension Fixed:availableSize.width] H:DYDimension.Auto];

  return [self.root rootSizeComputingIfNecessary];
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
