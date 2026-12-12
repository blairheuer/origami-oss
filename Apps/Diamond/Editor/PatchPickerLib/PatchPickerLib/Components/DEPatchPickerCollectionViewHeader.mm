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

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEPatchPickerCollectionViewHeader.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const CGFloat kDEPatchPickerCollectionViewHeaderMarginLeft = 8. - 2.5;
static const NSUInteger kDEPatchPickerCollectionViewHeaderBorderSize = 1;

@implementation DEPatchPickerCollectionViewHeader {
  DYLabel *_sectionLabel;
  DYView *_bottomBorderView;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.rootView.backgroundColor = [NSColor deWashLight];

  // Configure root container
  self.root.alignment = DYAlignmentCenter;
  self.root.direction = DYContainerDirectionHorizontal;

  // Create section label
  _sectionLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *sectionLabelNode = [DYNode newWithView:_sectionLabel];
  sectionLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  sectionLabelNode.margins = [DYEdgeInsets Left:kDEPatchPickerCollectionViewHeaderMarginLeft];
  [self.root addChild:sectionLabelNode];

  // Create bottom border with absolute positioning
  _bottomBorderView = [DYView new];
  _bottomBorderView.layer.backgroundColor = [[NSColor deUIBlack15] CGColor];
  DYNode *bottomBorderNode = [DYNode newWithView:_bottomBorderView];
  bottomBorderNode.origin = [DYPosition X:0 Y:0 alignment:DYAlignmentBottomLeft];
  bottomBorderNode.size = [DYSize W:DYDimension.Grow
                                  H:[DYDimension Fixed:kDEPatchPickerCollectionViewHeaderBorderSize]];
  [self.root addChild:bottomBorderNode];

  return self;
}

- (void)setSectionText:(NSString *)sectionText
{
  _sectionText = sectionText;
  NSAttributedString *attributedString =
    [[NSAttributedString alloc] initWithString:sectionText
                                    attributes:@{
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverSidebarItemHeaderFont],
                                      NSForegroundColorAttributeName : [NSColor deUIBlack85]
                                    }];
  [_sectionLabel setAttributedString:attributedString];
  [self.root setNeedsLayout];
}

@end
