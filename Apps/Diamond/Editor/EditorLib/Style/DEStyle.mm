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

#import "DEStyle.h"

#import <DEReportObjC/DEReportObjC.h>
#import <OrigamiStyles/DEColor.h>

// Should round to pixel values instead of point values :(
const CGSize DEGraphGrid = (CGSize) {deGrid, deGrid * 2};

@implementation DEStyle

+ (CGFloat)patchEditorXGridOffset
{
  return 1;
}

+ (CGFloat)patchCornerRadius
{
  return 5;
}

+ (CGFloat)patchChangePortCountDragCornerRadius
{
  return 3.5;
}

+ (CGFloat)patchSelectionBorderWidth
{
  return 3;
}

+ (CGFloat)patchChangePortCountDragBorderWidth
{
  return 1;
}

+ (CGFloat)patchBorderPadding
{
  return 1;
}

+ (CGFloat)patchPreviewLayerBorderWidth
{
  return deColorEnabled() ? 0.5 : 3;
}

+ (CGFloat)patchShadowRadius
{
  return 2;
}

+ (CGSize)patchShadowOffset
{
  return CGSizeMake(0, 1);
}

+ (float)patchShadowOpacity
{
  return 1.0f;
}

+ (CGFloat)fbePrimaryAlpha
{
  return 1;
}

+ (CGFloat)fbeSecondaryAlpha
{
  return 0.3;
}

+ (CGFloat)fbeTertiaryAlpha
{
  return 0.25;
}

+ (CGFloat)connectionLineWidth
{
  return 2.0;
}

+ (CGSize)previewSizeForContext:(DEPreviewContext)context
{
  CGFloat size;
  switch (context) {
    case DEPreviewContextInsertLayer:
    case DEPreviewContextInsertLayerSelected:
    case DEPreviewContextInsertLocalComponent:
    case DEPreviewContextLayer:
    case DEPreviewContextLayerSelected:
    case DEPreviewContextMenuItem:
    case DEPreviewHeaderDevice:
      size = 16;
      break;

    case DEPreviewContextPatch:
      size = 20 + deGrid * 2;
      break;

    case DEPreviewContextRecentLayer:
    case DEPreviewContextRecentLayerSelected:
      size = 40;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPreviewContext, context);
      size = 16;
      break;
  }

  return (CGSize) {size, size};
}

+ (CGFloat)canvasOverlayCornerRadius
{
  return 4;
}

+ (CGFloat)patchChangePortCountFieldRadius
{
  return 4;
}

+ (CGFloat)spacingBetweenPortLabelAndValue
{
  return 3;
}

+ (CGFloat)spacingBetweenInputOutputPortViews
{
  return 4;
}

+ (CGFloat)spacingBetweenPortDotAndEdge
{
  return 15;
}

+ (CGFloat)spacingBetweenMediaAndPortDot
{
  return 4;
}

+ (CGFloat)verticalPaddingForMediaPortDot
{
  return 23;
}

+ (CGFloat)spacingBetweenAssetNameAndPortDot
{
  return 10;
}

+ (CGFloat)mediaPatchPreviewInsetOffset
{
  return -5;
}

+ (CGFloat)mediaPatchPreviewInset
{
  return 11;
}

+ (CGFloat)mediaAssetFileNameVerticalInset
{
  return 13;
}

+ (CGFloat)mediaAssetFileNameHorizontalInset
{
  return 15;
}

+ (CGFloat)mediaAssetFileNameHeight
{
  return 14;
}

+ (CGFloat)patchPortDotRadius
{
  return 2;
}

+ (CGFloat)patchLoopedPortDotRadius
{
  return 2.5;
}

+ (CGFloat)patchLoopedPortDotAlpha
{
  return 0.4;
}

+ (CGFloat)patchLoopedAndConnectedPortDotAlpha
{
  return 1;
}

+ (CGFloat)patchCommentPadding
{
  return 8;
}

+ (DEConnectionSnapStyle)connectionSnapStyle
{
  return DEConnectionSnapStyleDefault;
}

+ (CGFloat)snapAmountForSnapStyle:(DEConnectionSnapStyle)style
{
  if (style == DEConnectionSnapStyleDefault) {
    return 8;
  }
  return 0;
}

+ (CGSize)mediaPortSize
{
  return CGSizeMake(2 * deGrid, 2 * deGrid);
}

+ (CGSize)mediaImagePortSize
{
  return CGSizeMake(200, 200);
}

+ (CGFloat)patchGraphMinZoom
{
  return 0.25;
}

+ (CGFloat)patchGraphMaxZoom
{
  return 3.0;
}

@end
