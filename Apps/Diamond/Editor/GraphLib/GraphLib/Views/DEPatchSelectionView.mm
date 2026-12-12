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

#import "DEPatchSelectionView.h"

#import <EditorLib/DEStyle.h>
#import <Model/DEPatchModel.h>
#import <OrigamiStyles/DEOrigamiAIStyles.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>

static const CGFloat selectionCornerRadius =
  [DEStyle patchCornerRadius] + [DEStyle patchSelectionBorderWidth] + [DEStyle patchBorderPadding];

@interface DEPatchSelectionView ()

@end

@implementation DEPatchSelectionView {
  CALayer *_selectionLayer;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.clipsToBounds = NO;

  _selectionLayer = [CALayer new];
  [_selectionLayer de_disableActions];

  [self.layer addSublayer:_selectionLayer];

  _selectionLayer.cornerRadius = selectionCornerRadius;
  _selectionLayer.backgroundColor = [[NSColor clearColor] CGColor];
  _selectionLayer.borderWidth = [DEStyle patchSelectionBorderWidth];
  _selectionLayer.hidden = YES;

  return self;
}

- (NSRect)layerFrame
{
  return _selectionLayer.frame;
}

- (void)resizeAndUpdateVisibilityWithFrame:(NSRect)frame
                            andSearchStyle:(DEPatchSearchStyle)searchStyle
                                  andFocus:(BOOL)focused
                    origamiAISelectionMode:(BOOL)origamiAISelectionMode
{
  self.frame = frame;
  _selectionLayer.frame =
    CGRectInset(self.bounds, -[DEStyle patchSelectionBorderWidth], -[DEStyle patchSelectionBorderWidth]);

  [self updateSelectedWithSearchStyle:searchStyle andFocus:focused origamiAISelectionMode:origamiAISelectionMode];
}

- (void)updateSelectedWithSearchStyle:(DEPatchSearchStyle)searchStyle
                             andFocus:(BOOL)focused
               origamiAISelectionMode:(BOOL)origamiAISelectionMode
{
  const BOOL isActiveSearchResult = (searchStyle == DEPatchSearchStyleMatchedActive);
  const BOOL selected = focused || isActiveSearchResult;
  _selectionLayer.hidden = !selected;
  if (origamiAISelectionMode) {
    // Pad a little to ensure the gradient won't wrap
    _selectionLayer.borderColor = DEOrigamiAIGradientBackgroundColor(CGSizeAdd(self.bounds.size, {10, 10}), 1).CGColor;
  } else {
    _selectionLayer.borderColor =
      selectionOutlineColor(isActiveSearchResult ? DEPatchColorSearchResult : DEPatchColorNormal, YES).CGColor;
  }
}

@end
