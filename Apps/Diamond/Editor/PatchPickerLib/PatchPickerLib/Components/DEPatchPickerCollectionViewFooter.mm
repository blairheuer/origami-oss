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
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEPatchPickerCollectionViewFooter.h>
#import <OrigamiStyles/NSColor+DEColors.h>

@implementation DEPatchPickerCollectionViewFooter {
  DYView *_borderView;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.rootView.backgroundColor = [NSColor deWashLightest];

  // Configure root container
  self.root.alignment = DYAlignmentCenter;
  self.root.direction = DYContainerDirectionHorizontal;

  // Create a container for the border at the bottom
  DYContainer *borderContainer = [DYContainer newWithView:[DYView new]];
  borderContainer.direction = DYContainerDirectionVertical;
  borderContainer.alignment = DYAlignmentBottom;
  borderContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:borderContainer];

  // Create border
  _borderView = [DYView new];
  _borderView.layer.backgroundColor = [[NSColor deUIBlack15] CGColor];
  DYNode *borderNode = [DYNode newWithView:_borderView];
  borderNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerCollectionViewFooterBorderWidth]];
  [borderContainer addChild:borderNode];

  return self;
}

@end
