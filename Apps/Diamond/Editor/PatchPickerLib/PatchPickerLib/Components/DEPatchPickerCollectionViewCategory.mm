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
#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const CGFloat kDEPatchPickerCollectionViewCategoryPaddingHorizontal = 8. - 2.5;
static const NSUInteger kDEPatchPickerCollectionViewCategoryPaddingBottom = 5;

@implementation DEPatchPickerCollectionViewCategory {
  DYLabel *_categoryLabel;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.rootView.backgroundColor = [NSColor deWashLightest];

  // Configure root container
  self.root.alignment = DYAlignmentBottomRight;
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.paddings = [DYEdgeInsets T:0
                                     R:kDEPatchPickerCollectionViewCategoryPaddingHorizontal
                                     B:kDEPatchPickerCollectionViewCategoryPaddingBottom
                                     L:kDEPatchPickerCollectionViewCategoryPaddingHorizontal];

  // Create category label
  _categoryLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *categoryLabelNode = [DYNode newWithView:_categoryLabel];
  categoryLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [self.root addChild:categoryLabelNode];

  return self;
}

- (void)setCategoryText:(NSString *)categoryText
{
  _categoryText = categoryText;
  NSAttributedString *attributedString =
    [[NSAttributedString alloc] initWithString:categoryText
                                    attributes:@{
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverSidebarItemCategoryFont],
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary]
                                    }];
  [_categoryLabel setAttributedString:attributedString];
  [self.root setNeedsLayout];
}

- (NSView *)hitTest:(NSPoint)point
{
  return nil;
}

@end
