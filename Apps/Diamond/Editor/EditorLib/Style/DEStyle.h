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

#import <EditorLib/DEPatchStyle.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DDefines.h>

#define deGrid 7

typedef NS_ENUM(NSUInteger, DEPreviewContext) {
  DEPreviewContextLayer = 0,
  DEPreviewContextLayerSelected,
  DEPreviewContextPatch,
  DEPreviewContextInsertLayer,
  DEPreviewContextInsertLayerSelected,
  DEPreviewContextInsertLocalComponent,
  DEPreviewContextRecentLayer,
  DEPreviewContextRecentLayerSelected,
  DEPreviewContextMenuItem,
  DEPreviewHeaderDevice,
};

// For now we always use DEConnectionSnapStyleTight but
// you can disable snapping by returning DEConnectionSnapStyleNone
// from -[DEStyle connectionSnapStyle]
typedef NS_ENUM(NSUInteger, DEConnectionSnapStyle) {
  DEConnectionSnapStyleNone = 0,
  DEConnectionSnapStyleDefault,
};

static const CGFloat DEToolbarButtonHeight = 21;
static const CGFloat DEToolbarDefaultButtonWidth = 41;
static const CGFloat DEToolbarInterButtonSpacing = 44;

static const CGFloat DENewToolbarSmallButtonWidth = 44;
static const CGFloat DENewToolbarDefaultButtonWidth = 46;
static const CGFloat DENewToolbarSegmentedButtonWidth = 117;
static const CGFloat DENewToolbarDevicePickerButtonWidth = 154;

const static CGSize DEMinimumEditorWindowSize = {900, 480};

@interface DEStyle : NSObject

+ (CGFloat)patchCornerRadius;

+ (CGFloat)patchChangePortCountDragCornerRadius;

+ (CGFloat)patchChangePortCountFieldRadius;

+ (CGFloat)patchSelectionBorderWidth;

+ (CGFloat)patchChangePortCountDragBorderWidth;

+ (CGFloat)patchBorderPadding;

+ (CGFloat)patchPreviewLayerBorderWidth;

+ (CGFloat)patchShadowRadius;

+ (CGSize)patchShadowOffset;

+ (float)patchShadowOpacity;

+ (CGFloat)fbePrimaryAlpha;

+ (CGFloat)fbeSecondaryAlpha;

+ (CGFloat)fbeTertiaryAlpha;

+ (CGFloat)connectionLineWidth;

+ (CGFloat)canvasOverlayCornerRadius;

+ (CGSize)previewSizeForContext:(DEPreviewContext)context;

+ (CGFloat)spacingBetweenPortLabelAndValue;

+ (CGFloat)spacingBetweenInputOutputPortViews;

+ (CGFloat)spacingBetweenPortDotAndEdge;

+ (CGFloat)spacingBetweenMediaAndPortDot;

+ (CGFloat)spacingBetweenAssetNameAndPortDot;

+ (CGFloat)verticalPaddingForMediaPortDot;

+ (CGFloat)mediaPatchPreviewInsetOffset;

+ (CGFloat)mediaPatchPreviewInset;

+ (CGFloat)mediaAssetFileNameVerticalInset;

+ (CGFloat)mediaAssetFileNameHorizontalInset;

+ (CGFloat)mediaAssetFileNameHeight;

+ (CGFloat)patchPortDotRadius;

+ (CGFloat)patchLoopedPortDotRadius;

+ (CGFloat)patchLoopedPortDotAlpha;

+ (CGFloat)patchLoopedAndConnectedPortDotAlpha;

+ (CGFloat)patchCommentPadding;

+ (DEConnectionSnapStyle)connectionSnapStyle;

+ (CGFloat)snapAmountForSnapStyle:(DEConnectionSnapStyle)style;

+ (CGSize)mediaPortSize;
+ (CGSize)mediaImagePortSize;

+ (CGFloat)patchGraphMinZoom;
+ (CGFloat)patchGraphMaxZoom;

/// Grid offset for spacing between patches when inserting
+ (CGFloat)patchEditorXGridOffset;
@end

D_EXTERN const CGSize DEGraphGrid;
