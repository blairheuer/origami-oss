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

static NSString *const kDESemaphorePasteboardType = @"com.facebook.semaphore";

// Macros

#define deSemaphoreKeyPath(...) [@[ __VA_ARGS__ ] componentsJoinedByString:@"."]

// Keys

static NSString *const kDESemaphoreKeyAnchorX = @"anchorX";
static NSString *const kDESemaphoreKeyAnchorY = @"anchorY";
static NSString *const kDESemaphoreKeyArtboardPlatform = @"platform";
static NSString *const kDESemaphoreKeyArtboardDensity = @"density";
static NSString *const kDESemaphoreKeyBorder = @"border";
static NSString *const kDESemaphoreKeyBorderPosition = @"position";
static NSString *const kDESemaphoreKeyBorderThickness = @"thickness";
static NSString *const kDESemaphoreKeyBorderType = @"type";
static NSString *const kDESemaphoreKeyClip = @"clip";
static NSString *const kDESemaphoreKeyColor = @"color";
static NSString *const kDESemaphoreKeyColorR = @"r";
static NSString *const kDESemaphoreKeyColorG = @"g";
static NSString *const kDESemaphoreKeyColorB = @"b";
static NSString *const kDESemaphoreKeyColorA = @"a";
static NSString *const kDESemaphoreKeyCornerRadius = @"cornerRadius";
static NSString *const kDESemaphoreKeyCornerRadii = @"cornerRadii";
static NSString *const kDESemaphoreKeyDensity = @"density";
static NSString *const kDESemaphoreKeyFill = @"fill";
static NSString *const kDESemaphoreKeyFills = @"fills";
static NSString *const kDESemaphoreKeyGradientFill = @"gradientFill";
static NSString *const kDESemaphoreKeyGradientLayerType = @"gradientLayerType";
static NSString *const kDESemaphoreKeyGradientBorder = @"gradientBorder";
static NSString *const kDESemaphoreKeyGradientBorders = @"gradientBorders";
static NSString *const kDESemaphoreKeyFillType = @"type";
static NSString *const kDESemaphoreKeyFillBehavior = @"behavior";
static NSString *const kDESemaphoreKeyFrame = @"frame";
static NSString *const kDESemaphoreKeyGlyph = @"glyph";
static NSString *const kDESemaphoreKeyGradient = @"gradient";
static NSString *const kDESemaphoreKeyGradientEndColor =
  @"endColor"; // TODO (cherieliu): deprecate once figma2origami pasting is done
static NSString *const kDESemaphoreKeyGradientEndPosition = @"endPosition";
static NSString *const kDESemaphoreKeyGradientStartColor = @"startColor";
static NSString *const kDESemaphoreKeyGradientStartPosition =
  @"startPosition"; // TODO (cherieliu): deprecate once figma2origami pasting is done
static NSString *const kDESemaphoreKeyGradientStops = @"stops";
static NSString *const kDESemaphoreKeyGradientStopPosition = @"position";
static NSString *const kDESemaphoreKeyGradientStopColor = @"color";
static NSString *const kDESemaphoreKeyGradientType = @"type";
static NSString *const kDESemaphoreKeyIdentifier = @"id";
static NSString *const kDESemaphoreKeyImage = @"image";
static NSString *const kDESemaphoreKeyImageData = @"data";
static NSString *const kDESemaphoreKeyImages = @"images";
static NSString *const kDESemaphoreKeyLayers = @"layers";
static NSString *const kDESemaphoreKeyLayout = @"layout";
static NSString *const kDESemaphoreKeyLayoutAlignItems = @"alignItems";
static NSString *const kDESemaphoreKeyLayoutAlignSelf = @"alignSelf";
static NSString *const kDESemaphoreKeyLayoutDirection = @"flexDirection";
static NSString *const kDESemaphoreKeyLayoutEnabled = @"isEnabled";
static NSString *const kDESemaphoreKeyLayoutJustifyContent = @"justifyContent";
static NSString *const kDESemaphoreKeyLayoutMarginTop = @"marginTop";
static NSString *const kDESemaphoreKeyLayoutMarginRight = @"marginRight";
static NSString *const kDESemaphoreKeyLayoutMarginBottom = @"marginBottom";
static NSString *const kDESemaphoreKeyLayoutMarginLeft = @"marginLeft";
static NSString *const kDESemaphoreKeyLayoutMetadataDirection = @"direction";
static NSString *const kDESemaphoreKeyLayoutMetadataMargin = @"margin";
static NSString *const kDESemaphoreKeyLayoutMetadataPadding = @"padding";
static NSString *const kDESemaphoreKeyLayoutMetadataSpacingX = @"spacingX";
static NSString *const kDESemaphoreKeyLayoutMetadataSpacingY = @"spacingY";
static NSString *const kDESemaphoreKeyLayoutMetadataAlignmentX = @"alignmentX";
static NSString *const kDESemaphoreKeyLayoutMetadataAlignmentY = @"alignmentY";
static NSString *const kDESemaphoreKeyLayoutMetadataSpacingBetweenX = @"spaceBetweenX";
static NSString *const kDESemaphoreKeyLayoutMetadataSpacingBetweenY = @"spaceBetweenY";
static NSString *const kDESemaphoreKeyLayoutPaddingTop = @"paddingTop";
static NSString *const kDESemaphoreKeyLayoutPaddingRight = @"paddingRight";
static NSString *const kDESemaphoreKeyLayoutPaddingBottom = @"paddingBottom";
static NSString *const kDESemaphoreKeyLayoutPaddingLeft = @"paddingLeft";
static NSString *const kDESemaphoreKeyLayoutPosition = @"position";
static NSString *const kDESemaphoreKeyLayoutWrap = @"flexWrap";
static NSString *const kDESemaphoreKeyMaskStart = @"mask";
static NSString *const kDESemaphoreKeyMaskEnd = @"ignoreUnderlyingMask";
static NSString *const kDESemaphoreKeyMetadata = @"metadata";
static NSString *const kDESemaphoreKeyName = @"name";
static NSString *const kDESemaphoreKeyOpacity = @"opacity";
static NSString *const kDESemaphoreKeyPath = @"path";
static NSString *const kDESemaphoreKeyPositionBottom = @"bottom";
static NSString *const kDESemaphoreKeyPositionLeft = @"left";
static NSString *const kDESemaphoreKeyPositionRight = @"right";
static NSString *const kDESemaphoreKeyPositionTop = @"top";
static NSString *const kDESemaphoreKeyPointX = @"x";
static NSString *const kDESemaphoreKeyPointY = @"y";
static NSString *const kDESemaphoreKeyShadows = @"shadows";
static NSString *const kDESemaphoreKeyShadowBlur = @"blur";
static NSString *const kDESemaphoreKeyShadowColor = @"color";
static NSString *const kDESemaphoreKeyShadowOffset = @"offset";
static NSString *const kDESemaphoreKeySizeWidth = @"width";
static NSString *const kDESemaphoreKeySizeHeight = @"height";
static NSString *const kDESemaphoreKeySource = @"pasteSource";
static NSString *const kDESemaphoreKeyTextAlignment = @"textAlignment";
static NSString *const kDESemaphoreKeyTextColor = @"textColor";
static NSString *const kDESemaphoreKeyTextCharacterSpacing = @"characterSpacing";
static NSString *const kDESemaphoreKeyTextFontName = @"fontPostscriptName";
static NSString *const kDESemaphoreKeyTextFontSize = @"fontSize";
static NSString *const kDESemaphoreKeyTextFontWeight = @"fontWeight";
static NSString *const kDESemaphoreKeyTextFontFamily = @"fontFamily";
static NSString *const kDESemaphoreKeyTextLineSpacing = @"lineSpacing";
static NSString *const kDESemaphoreKeyTextParagraphSpacing = @"paragraphSpacing";
static NSString *const kDESemaphoreKeyTextValue = @"value";
static NSString *const kDESemaphoreKeyType = @"type";
static NSString *const kDESemaphoreKeyVersion = @"version";

// Layer Types

static NSString *const kDESemaphoreLayerTypeArtboard = @"artboard";
static NSString *const kDESemaphoreLayerTypeEllipse = @"ellipse";
static NSString *const kDESemaphoreLayerTypeGroup = @"group";
static NSString *const kDESemaphoreLayerTypeRectangle = @"rectangle";
static NSString *const kDESemaphoreLayerTypeShape = @"shape";
static NSString *const kDESemaphoreLayerTypeText = @"text";

// Border Types

static NSString *const kDESemaphoreBorderTypeColor = @"color";
static NSString *const kDESemaphoreBorderPositionInside = @"inside";
static NSString *const kDESemaphoreBorderPositionCenter = @"center";
static NSString *const kDESemaphoreBorderPositionOutside = @"outside";

// Fill Types

static NSString *const kDESemaphoreFillTypeColor = @"color";
static NSString *const kDESemaphoreFillTypeGradient = @"gradient";
static NSString *const kDESemaphoreFillTypeImage = @"image";

// Gradient Types

static NSString *const kDESemaphoreGradientTypeLinear = @"linear";
static NSString *const kDESemaphoreGradientTypeRadial = @"radial";

// Text Alignment

static NSString *const kDESemaphoreTextAlignmentLeft = @"left";
static NSString *const kDESemaphoreTextAlignmentCenter = @"center";
static NSString *const kDESemaphoreTextAlignmentRight = @"right";
static NSString *const kDESemaphoreTextAlignmentJustified = @"justified";

// Shape Path Element Types

static NSString *const kDESemaphoreShapePathCommandTypeMoveTo = @"moveTo";
static NSString *const kDESemaphoreShapePathCommandTypeLineTo = @"lineTo";
static NSString *const kDESemaphoreShapePathCommandTypeCurveTo = @"curveTo";
static NSString *const kDESemaphoreShapePathCommandTypeClosePath = @"closePath";

// Artboard Platform Types

static NSString *const kDESemaphoreArtboardPlatformiOS = @"iOS";
static NSString *const kDESemaphoreArtboardPlatformMaterial = @"Material";
static NSString *const kDESemaphoreArtboardPlatformMaterialLite = @"Material Lite";
static NSString *const kDESemaphoreArtboardPlatformMBasic = @"MBasic";
static NSString *const kDESemaphoreArtboardPlatformMTouch = @"MTouch";
static NSString *const kDESemaphoreArtboardPlatformWindows = @"Windows";
static NSString *const kDESemaphoreArtboardPlatformWWW = @"WWW";

// Layout Align Self

static NSString *const kDESemaphoreLayoutAlignSelfAuto = @"auto";
static NSString *const kDESemaphoreLayoutAlignSelfCenter = @"center";
static NSString *const kDESemaphoreLayoutAlignSelfFlexEnd = @"flex-end";
static NSString *const kDESemaphoreLayoutAlignSelfFlexStart = @"flex-start";
static NSString *const kDESemaphoreLayoutAlignSelfStretch = @"stretch";

// Layout Align Items

static NSString *const kDESemaphoreLayoutAlignItemsCenter = @"center";
static NSString *const kDESemaphoreLayoutAlignItemsFlexEnd = @"flex-end";
static NSString *const kDESemaphoreLayoutAlignItemsFlexStart = @"flex-start";

// Layout Anchor

static NSString *const kDESemaphoreLayoutAnchorFlexStart = @"flex-start";
static NSString *const kDESemaphoreLayoutAnchorCenter = @"center";
static NSString *const kDESemaphoreLayoutAnchorFlexEnd = @"flex-end";

// Layout Direction

static NSString *const kDESemaphoreLayoutDirectionColumn = @"column";
static NSString *const kDESemaphoreLayoutDirectionRow = @"row";
static NSString *const kDESemaphoreLayoutDirectionGrid = @"grid";

// Layout Justify Content

static NSString *const kDESemaphoreLayoutJustifyContentFlexStart = @"flex-start";
static NSString *const kDESemaphoreLayoutJustifyContentCenter = @"center";
static NSString *const kDESemaphoreLayoutJustifyContentFlexEnd = @"flex-end";
static NSString *const kDESemaphoreLayoutJustifyContentSpaceBetween = @"space-between";
static NSString *const kDESemaphoreLayoutJustifyContentSpaceAround = @"space-around";

// Layout Position

static NSString *const kDESemaphoreLayoutPositionRelative = @"relative";
static NSString *const kDESemaphoreLayoutPositionAbsolute = @"absolute";

// Layout Size

static NSString *const kDESemaphoreLayoutSizeAuto = @"auto";
static NSString *const kDESemaphoreLayoutSizeFixed = @"fixed";
static NSString *const kDESemaphoreLayoutSizeGrow = @"grow";

// Layout Wrap

static NSString *const kDESemaphoreLayoutWrapOn = @"wrap";
static NSString *const kDESemaphoreLayoutWrapOff = @"nowrap";

// Fill Behavior

static NSString *const kDESemaphoreFillBehaviorFill = @"fill";
static NSString *const kDESemaphoreFillBehaviorFit = @"fit";
static NSString *const kDESemaphoreFillBehaviorStretch = @"stretch";
static NSString *const kDESemaphoreFillBehaviorTile = @"tile";
static NSString *const kDESemaphoreFillBehaviorCrop = @"crop";

// Sublayer Stacking

static NSString *const kDESemaphoreLayoutStackFirstOnTop = @"firstOnTop";
static NSString *const kDESemaphoreLayoutStackLastOnTop = @"lastOnTop";

// Source

static NSString *const kDESemaphoreSourceOrigami = @"origami";
static NSString *const kDESemaphoreSourceSketch = @"sketch";
static NSString *const kDESemaphoreSourceFigma = @"figma";
