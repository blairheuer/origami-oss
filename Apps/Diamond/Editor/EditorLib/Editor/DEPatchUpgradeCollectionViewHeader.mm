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

#import "DEPatchUpgradeCollectionViewHeader.h"

#import <DEView/DEView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const CGFloat kDEPatchUpgradeCollectionViewHeaderMarginLeft = 8. - 2.5;
static const NSUInteger kDEPatchUpgradeCollectionViewHeaderBorderSize = 1;

@implementation DEPatchUpgradeCollectionViewHeader {
  DYLabel *_sectionField;
  DYNode *_sectionFieldNode;
}

- (instancetype)init
{
  return [self initWithFrame:NSZeroRect];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];

  if (!self) {
    return nil;
  }

  self.backgroundColor = [NSColor deUIWhite80];
  self.root.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.alignment = DYAlignmentCenter;
  self.root.horizontalSpacing = [DYSpacing Between];

  _sectionField = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:@""
                                   attributes:@{NSForegroundColorAttributeName : [NSColor deUIBlack85]}]];
  _sectionFieldNode = [DYNode newWithView:_sectionField];
  _sectionFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  _sectionFieldNode.margins = [DYEdgeInsets Left:kDEPatchUpgradeCollectionViewHeaderMarginLeft];
  [self.root addChild:_sectionFieldNode];

  DYView *const bottomBorder = [DYView new];
  bottomBorder.backgroundColor = [NSColor deUIBlack15];
  auto *const bottomBorderNode = [DYNode newWithView:bottomBorder];
  bottomBorderNode.size = [DYSize W:[DYDimension Percentage:100]
                                  H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewHeaderBorderSize]];
  bottomBorderNode.origin = [DYPosition X:0 Y:0 alignment:DYAlignmentBottom];
  [self.root addChild:bottomBorderNode];

  return self;
}

- (void)setSectionText:(NSString *)sectionText
{
  _sectionText = sectionText;
  NSMutableParagraphStyle *const paragraphStyle = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
  paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
  [_sectionField setAttributedString:[[NSAttributedString alloc]
                                       initWithString:sectionText
                                           attributes:@{
                                             NSFontAttributeName : [NSFont fbePatchPickerPopoverSidebarItemHeaderFont],
                                             NSForegroundColorAttributeName : [NSColor deUIBlack85],
                                             NSParagraphStyleAttributeName : paragraphStyle,
                                           }]];
}

@end
