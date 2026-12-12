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

#import "DESystemPublishingCheckboxDetailsView.h"

#import <DYDesktop/DYCheckboxButton.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>

#import "DESystemPublishingWizardConstants.h"

@implementation DESystemPublishingCheckboxDetailsView {
  void (^_onCheckboxDidChangeHandler)(BOOL isChecked);
  DYCheckboxButton *_checkbox;
}

- (instancetype)initWithTitle:(NSString *)title
                      subtitle:(NSString *)subtitle
              onCheckboxChange:(void (^)(BOOL isChecked))onCheckboxChange
  enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _onCheckboxDidChangeHandler = onCheckboxChange;

  self.root.horizontalSpacing = [DYSpacing Fixed:kDESystemPublishingWizardSpacingBetweenElements];
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.alignment = DYAlignmentLeft;

#pragma mark - Checkbox
  if (enableUploadToComponentStore) {
    _checkbox = [DYCheckboxButton checkboxWithTitle:@"" target:self action:@selector(_checkboxWasClicked:)];
    DYNode *checkboxNode = [DYNode newWithView:_checkbox];
    checkboxNode.size = [DYSize Same:[DYDimension Fixed:kDESystemPublishingWizardCheckboxSize]];
    [self.root addChild:checkboxNode];
  }

  DYContainer *textContainer = [DYContainer newWithView:[DYView new]];
  textContainer.verticalSpacing = [DYSpacing Fixed:8.];
  textContainer.size = [DYSize Same:DYDimension.Auto];
  textContainer.direction = DYContainerDirectionVertical;
  [self.root addChild:textContainer];

  {
#pragma mark - Title label
    NSAttributedString *titleString =
      [[NSAttributedString alloc] initWithString:title
                                      attributes:@ {
                                        NSFontAttributeName : [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold],
                                        NSForegroundColorAttributeName : [NSColor deUIBlack85],
                                      }];

    DYLabel *titleLabel = [[DYLabel alloc] initWithAttributedString:titleString];
    titleLabel.maxNumberOfLines = 1;
    DYNode *titleNode = [DYNode newWithView:titleLabel];
    titleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [textContainer addChild:titleNode];
  }

  {
#pragma mark - Subtitle label
    NSAttributedString *subtitleString =
      [[NSAttributedString alloc] initWithString:subtitle
                                      attributes:@ {
                                        NSFontAttributeName : [NSFont systemFontOfSize:11 weight:NSFontWeightRegular],
                                        NSForegroundColorAttributeName : [NSColor deUIBlack60],
                                      }];

    DYLabel *subtitleLabel = [[DYLabel alloc] initWithAttributedString:subtitleString];
    subtitleLabel.maxNumberOfLines = 1;
    DYNode *subtitleNode = [DYNode newWithView:subtitleLabel];
    subtitleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [textContainer addChild:subtitleNode];
  }

  return self;
}

- (void)toggleCheckbox:(BOOL)isChecked
{
  _checkbox.state = isChecked ? NSControlStateValueOn : NSControlStateValueOff;
}

- (BOOL)checkBoxIsChecked
{
  return _checkbox.state == NSControlStateValueOn;
}

- (void)_checkboxWasClicked:(id)sender
{
  const BOOL isChecked = _checkbox.state == NSControlStateValueOn;
  DESafeCallBlock(_onCheckboxDidChangeHandler, isChecked);
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  self.root.size = [DYSize W:DYDimension.Auto
                           H:[DYDimension Fixed:kDESystemPublishingWizardStepThreeCheckboxDetailsViewHeight]];
  return [self.root rootSizeComputingIfNecessary];
}

@end
