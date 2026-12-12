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

#import "DESystemPublishingWizardStepTitleViewItem.h"

#import <Common/DRCursor.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DESystemPublishingStepTitleCellView.h"
#import "DESystemPublishingWizardConstants.h"

@implementation DESystemPublishingWizardStepTitleViewItem {
  DESystemPublishingWizardHeaderStepModel *_model;
  DESystemPublishingStepTitleCellView *_cellView;
}

- (void)loadView
{
  // We need to move the DYLayout logic into a separate view, because
  // NSCollectionItem do not have setFrame function, since it's not an actual view
  // And we need the setFrame method to properly size our DYLayout view
  // when we are adding a DYLayout view as as subview with a view that is not DYLayout
  // enabled
  _cellView = [DESystemPublishingStepTitleCellView new];
  _cellView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  self.view = _cellView;
}

- (void)configureWithModel:(DESystemPublishingWizardHeaderStepModel *)model
{
  [_cellView configureWithModel:model];
}

@end
