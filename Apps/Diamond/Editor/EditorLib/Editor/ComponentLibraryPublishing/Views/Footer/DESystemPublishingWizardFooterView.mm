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

#import "DESystemPublishingWizardFooterView.h"

#import <DEView/DEView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYContainer.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DESystemPublishingWizardConstants.h"

@implementation DESystemPublishingWizardFooterView {
  __weak id<DESystemPublishingWizardFooterViewDelegate> _delegate;
  DYPushButton *_continueButton;
}

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardFooterViewDelegate>)delegate
{
  self = [super initWithFrame:NSZeroRect];
  if (self == nil) {
    return nil;
  }

  _delegate = delegate;
  self.backgroundColor = [NSColor deWashLightest];

  self.root.direction = DYContainerDirectionVertical;

  {
    //top divider
    DYView *const dividerView = [DYView new];
    dividerView.backgroundColor = [NSColor deSeparatorPrimary];
    DYNode *const dividerNode = [DYNode newWithView:dividerView];
    dividerNode.size = [DYSize W:[DYDimension Grow] H:[DYDimension Fixed:1.0f]];
    [self.root addChild:dividerNode];
  }

  // content view
  DYView *const contentView = [DYView new];
  DYContainer *const contentNode = [DYContainer newWithView:contentView];
  contentNode.direction = DYContainerDirectionHorizontal;
  contentNode.alignment = DYAlignmentRight;
  contentNode.size = [DYSize W:[DYDimension Grow] H:[DYDimension Grow]];
  contentNode.paddings = [DYEdgeInsets Horizontal:kDESystemPublishingWizardPadding];
  [self.root addChild:contentNode];

  {
    // Inside content view
    // [ .... Flexible space ..... | Cancel Button | Continue Button ]

    {
      // Flexible Space
      DYView *const leftFlexibleSpace = [DYView new];
      DYNode *const leftFlexibleSpaceNode = [DYNode newWithView:leftFlexibleSpace];
      [contentNode addChild:leftFlexibleSpaceNode];
    }

    {
      // Cancel Button
      DYPushButton *const cancelButton =
        [DYPushButton buttonWithTitle:NSLocalizedString(@"Cancel", @"Button title that cancels System publishing")
                               target:self
                               action:@selector(_pressedCancel:)];
      DYNode *const pushButtonNode = [DYNode newWithView:cancelButton];
      DYPushButtonAdjustNode(pushButtonNode);
      [contentNode addChild:pushButtonNode];
    }

    {
      // Continue button
      _continueButton = [DYPushButton
        buttonWithTitle:NSLocalizedString(@"Continue", @"Button title that advances the System publishing wizard")
                 target:self
                 action:@selector(_pressedContinue:)];
      _continueButton.enabled = NO;
      _continueButton.keyEquivalent = @"\r";
      DYNode *const continueButtonNode = [DYNode newWithView:_continueButton];
      DYPushButtonAdjustNode(continueButtonNode);
      if (@available(macOS 26.0, *)) {
        continueButtonNode.margins = [DYEdgeInsets Left:8];
      }
      [contentNode addChild:continueButtonNode];
    }
  }

  return self;
}

- (void)_pressedContinue:(id)sender
{
  [_delegate footerViewDidPressActionButton:self];
}

- (void)_pressedCancel:(id)sender
{
  [_delegate footerViewDidPressCancelButton:self];
}

- (void)setActionButtonEnabled:(BOOL)enabled
{
  _continueButton.enabled = enabled;
}

- (void)setActionButtonTitle:(NSString *)buttonTitle
{
  _continueButton.title = buttonTitle;
}

#pragma mark - DYAutoSizableView
- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return {
    .width = availableSize.width,
    .height = kDESystemPublishingWizardFooterHeight,
  };
}

@end
