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

#import "DEPatchUpgradeCollectionViewFooter.h"

#import <DEView/DEView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>

@implementation DEPatchUpgradeCollectionViewFooter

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

  self.backgroundColor = [NSColor deWashLightest];
  self.root.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentCenter;
  self.root.horizontalSpacing = [DYSpacing Between];

  DYView *const border = [DYView new];
  border.backgroundColor = [NSColor deUIBlack15];
  auto *const borderNode = [DYNode newWithView:border];
  borderNode.size = [DYSize W:[DYDimension Percentage:100]
                            H:[DYDimension Fixed:kDEPatchUpgradeCollectionViewFooterBorderWidth]];
  borderNode.origin = [DYPosition X:0 Y:0 alignment:DYAlignmentBottom];
  [self.root addChild:borderNode];

  return self;
}

@end
