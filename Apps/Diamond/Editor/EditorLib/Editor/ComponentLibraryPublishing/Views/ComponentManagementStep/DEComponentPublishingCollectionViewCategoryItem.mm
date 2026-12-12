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

#import "DEComponentPublishingCollectionViewCategoryItem.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const NSUInteger kDEPatchUpgradeCollectionViewItemWidth = 239;
static const NSUInteger kDEPatchUpgradeCollectionViewItemPadding = 8;

@implementation DEComponentPublishingCollectionViewCategoryItem {
  DYLabel *_titleLabel;
  DYNode *_titleLabelNode;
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

  // Configure root container (provided by DYContainerView)
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.alignment = DYAlignmentCenter;
  self.root.size = [DYSize W:[DYDimension Fixed:kDEPatchUpgradeCollectionViewItemWidth] H:DYDimension.Grow];
  self.root.paddings = [DYEdgeInsets Left:kDEPatchUpgradeCollectionViewItemPadding];
  self.backgroundColor = [NSColor deWashLight];

  // title label
  _titleLabel = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""]];
  _titleLabel.maxNumberOfLines = 1;
  _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
  _titleLabel.enableTruncation = YES;
  _titleLabelNode = [DYNode newWithView:_titleLabel];
  _titleLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [self.root addChild:_titleLabelNode];

  return self;
}

- (void)setTitleText:(NSString *)titleText
{
  _titleLabel.attributedString =
    [[NSAttributedString alloc] initWithString:titleText
                                    attributes:@{
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverSidebarItemCategoryFont],
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                    }];
}

- (void)setIsSection:(BOOL)isSection
{
  self.backgroundColor = isSection ? [NSColor deWash] : [NSColor deWashLight];
  NSColor *textColor = isSection ? [NSColor deTextPrimary] : [NSColor deTextSecondary];

  if (_titleLabel.attributedString.length > 0) {
    NSMutableAttributedString *newString =
      [[NSMutableAttributedString alloc] initWithAttributedString:_titleLabel.attributedString];
    [newString addAttribute:NSForegroundColorAttributeName value:textColor range:NSMakeRange(0, newString.length)];
    _titleLabel.attributedString = newString;
  }
}

@end
