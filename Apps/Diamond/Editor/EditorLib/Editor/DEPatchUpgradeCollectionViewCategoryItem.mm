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

#import "DEPatchUpgradeCollectionViewCategoryItem.h"

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const NSUInteger kDEPatchUpgradeCollectionViewCategoryItemWidth = 200;
static const NSUInteger kDEPatchUpgradeCollectionViewCategoryItemHeight = 26;
static const NSUInteger kDEPatchUpgradeCollectionViewCategoryItemPadding = 6;
static const NSUInteger kDEPatchUpgradeCollectionViewCategoryItemTextNudgeBottom = 1;

@implementation DEPatchUpgradeCollectionViewCategoryItem {
  DYContainer *_root;
  DYLabel *_textField;
}

- (void)loadView
{
  self.view = [DEView new];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  auto *const rootView = [DYView new];
  _root = [DYContainer newWithView:rootView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewCategoryItemWidth]
                       H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewCategoryItemHeight]];
  _root.alignment = DYAlignmentCenter;
  _root.paddings = [DYEdgeInsets Left:kDEPatchUpgradeCollectionViewCategoryItemPadding];

  [self.view addSubview:rootView];

  _textField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  auto *const textFieldContainer = [DYContainer newWithView:_textField];
  textFieldContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  textFieldContainer.paddings = [DYEdgeInsets Bottom:kDEPatchUpgradeCollectionViewCategoryItemTextNudgeBottom];
  _textField.maxNumberOfLines = 1;
  [_root addChild:textFieldContainer];
}

- (void)setText:(NSString *)text
{
  NSMutableParagraphStyle *const paragraphStyle = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
  paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
  [_textField setAttributedString:[[NSAttributedString alloc]
                                    initWithString:text
                                        attributes:@{
                                          NSFontAttributeName : [NSFont fbePatchPickerPopoverSidebarItemCategoryFont],
                                          NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                          NSParagraphStyleAttributeName : paragraphStyle,
                                        }]];
}

@end
