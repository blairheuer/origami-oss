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

#import "DESystemPublishingLocalDestinationView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYPushButton.h>
#import <EditorLib/DESystemPublishingCheckboxDetailsView.h>
#import <EditorLib/DESystemPublishingWizardConstants.h>
#import <Utils/DESafeAccess.h>

@implementation DESystemPublishingLocalDestinationView {
  DESystemPublishingCheckboxDetailsView *_checkboxDetailsView;

  DYContainer *_destinationContainer;
  DYNode *_destinationWarningImageNode;
  DYPushButton *_destinationButton;

  void (^_onCheckboxChangedBlock)(DESystemPublishingLocalDestinationView *, BOOL);
  void (^_onDestinationButtonPressedBlock)(DESystemPublishingLocalDestinationView *);
}

- (instancetype)
  initWithDestinationURLString:(NSString *)destinationURLString
              onCheckboxChange:(void (^)(DESystemPublishingLocalDestinationView *view, BOOL isChecked))onCheckboxChange
    onDestinationButtonPressed:(void (^)(DESystemPublishingLocalDestinationView *))onDestinationButtonPressed
  enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _onCheckboxChangedBlock = onCheckboxChange;
  _onDestinationButtonPressedBlock = onDestinationButtonPressed;
  const BOOL userPreviouslySelectedADestination = (destinationURLString.length > 0);

  self.root.direction = DYContainerDirectionHorizontal;
  self.root.horizontalSpacing = [DYSpacing Between];
  self.root.paddings = [DYEdgeInsets Same:kDESystemPublishingWizardSpacingBetweenElements];
  self.root.alignment = DYAlignmentLeft;

  auto __weak weakSelf = self;

#pragma mark - Checkbox

  {
    _checkboxDetailsView = [[DESystemPublishingCheckboxDetailsView alloc]
                     initWithTitle:NSLocalizedString(@"Publish Locally", nil)
                          subtitle:NSLocalizedString(@"Publish your components to your computer", nil)
                  onCheckboxChange:^(BOOL isChecked) {
                    [weakSelf _handleCheckboxIsChecked:isChecked];
                  }
      enableUploadToComponentStore:enableUploadToComponentStore];

    DYNode *checkBoxNode = [DYNode newWithView:_checkboxDetailsView];
    [self setPublishLocallyIsChecked:userPreviouslySelectedADestination];
    [self.root addChild:checkBoxNode];
  }

#pragma mark - Destination button

  {
    // Stack to have these close together
    _destinationContainer = [DYContainer newWithView:[DYView new]];
    _destinationContainer.direction = DYContainerDirectionHorizontal;
    _destinationContainer.alignment = DYAlignmentLeft;
    _destinationContainer.size = [DYSize Same:DYDimension.Auto];

    [self.root addChild:_destinationContainer];

    // Warning Icon
    NSString *const warning = NSLocalizedString(
      @"The local publishing destination cannot be found. Please choose another location to publish your library.",
      nil);
    DYImageView *destinationWarningImage = [DYImageView new];
    NSImage *warningImg = [NSImage imageWithSystemSymbolName:@"exclamationmark.triangle.fill"
                                    accessibilityDescription:warning];
    auto *const config = [[NSImageSymbolConfiguration configurationWithPointSize:22.
                                                                          weight:NSFontWeightRegular
                                                                           scale:NSImageSymbolScaleSmall]
      configurationByApplyingConfiguration:[NSImageSymbolConfiguration
                                             configurationWithHierarchicalColor:[NSColor redColor]]];
    destinationWarningImage.image = [warningImg imageWithSymbolConfiguration:config];
    destinationWarningImage.toolTip = warning;

    _destinationWarningImageNode = [DYNode newWithView:destinationWarningImage];
    [_destinationContainer addChild:_destinationWarningImageNode];

    // Button
    _destinationButton = [DYPushButton buttonWithTitle:destinationURLString
                                                target:self
                                                action:@selector(_didPressDestinationButton:)];
    _destinationButton.cell.lineBreakMode = NSLineBreakByTruncatingMiddle;
    _destinationButton.bezelStyle = NSBezelStyleRounded;

    DYNode *destinationButtonNode = [DYNode newWithView:_destinationButton];
    DYPushButtonAdjustNode(destinationButtonNode);
    DYDimension *width = [[DYDimension.Auto withMinValue:kDESystemPublishingWizardLocalDestinationButtonMinWidth]
      withMaxValue:kDESystemPublishingWizardLocalDestinationButtonMaxWidth];
    destinationButtonNode.size = [DYSize W:width H:DYDimension.Auto];
    [_destinationContainer addChild:destinationButtonNode];

    [self toggleDestinationButtonIsHidden:!userPreviouslySelectedADestination];
  }

  return self;
}

- (void)setPublishLocallyIsChecked:(BOOL)isChecked
{
  [_checkboxDetailsView toggleCheckbox:isChecked];
}

- (void)setDestinationURLString:(NSString *)urlString
{
  [_destinationButton setTitle:urlString];

  [self _updateDestinationWarningVisibility];
}

- (void)toggleDestinationButtonIsHidden:(BOOL)isHidden
{
  _destinationContainer.enable = !isHidden;

  [self _updateDestinationWarningVisibility];
}

- (void)_updateDestinationWarningVisibility
{
  // Show if destination showing and destination is not writable.
  _destinationWarningImageNode.enable = ![[NSFileManager defaultManager] isWritableFileAtPath:_destinationButton.title];
}

- (BOOL)publishLocallyIsChecked
{
  return [_checkboxDetailsView checkBoxIsChecked];
}

- (void)_handleCheckboxIsChecked:(BOOL)isChecked
{
  DESafeCallBlock(_onCheckboxChangedBlock, self, isChecked);
  [self.root setNeedsLayout];
}

- (void)_didPressDestinationButton:(id)sender
{
  DESafeCallBlock(_onDestinationButtonPressedBlock, self);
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
