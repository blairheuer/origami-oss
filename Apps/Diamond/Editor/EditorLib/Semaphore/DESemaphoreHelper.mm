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

#import "DESemaphoreHelper.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreEnums.h>
#import <EditorLib/DESemaphoreReaderState.h>
#import <EditorLib/DESemaphoreSource.h>
#import <EditorLib/NSError+DESemaphoreError.h>
#import <EditorLib/NSError+DESemaphoreWarning.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/textAttributesFromJSON.h>
#import <Log/DLog.h>
#import <Model/DECommonPorts.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPathModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue+WireDefs.h>
#import <Model/DEValueType.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Semaphore/Semaphore-Swift.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/layer_defaults.h>
#import <diamond/foundation/path_builder.h>
#import <diamond/foundation/render_layer.h>
#import <diamond/foundation/text_attributes.h>
#import <diamond/foundation/types.h>

#define PORT_VALUE_BLOCK_ARGS                                                                                          \
  DESemaphoreLayer *layer, DESemaphoreSetPortContext context, id extra, BOOL required, const DESemaphoreSource source, \
    DESemaphoreReaderState *state, NSError *_Nullable *_Nonnull outError

#define deDefinePortValueBlockFunction(func) static DESemaphorePortValueBlock func = ^DEValue *(PORT_VALUE_BLOCK_ARGS)

typedef DEValue * (^DESemaphorePortValueBlock)(PORT_VALUE_BLOCK_ARGS);

#pragma mark - Simple Helpers

BOOL deSemaphoreLayerLayoutEnabled(DESemaphoreLayer *const layer)
{
  return layer.layout != nil && [layer.layout.isEnabled.val boolValue];
}

CGFloat deSemaphoreBlurRadiusFromFigmaRadius(CGFloat radius)
{
  return radius * 3.0 / 7.0;
}

diamond::engine::SublayerStacking deSemaphoreLayerSublayerStacking(DESemaphoreLayer *const layer,
                                                                   const DESemaphoreSource source,
                                                                   NSError *_Nullable *_Nullable outError)
{
  NSString *const keyPath = @"metadata.layout.stack";
  NSString *const stack = layer.metadata.layout.stack;

  // Default is first on top if not in layout.
  diamond::engine::SublayerStacking stacking = diamond::engine::SublayerStacking::FirstOnTop;

  if (source == DESemaphoreSourceFigma) {
    if (stack != nil) {
      if (deSemaphoreLayoutStackValid(stack)) {
        stacking = deSemaphoreLayoutStackRead(stack);
      } else if (outError) {
        *outError = [NSError semaphoreErrorInvalidValue:stack forLayerKeyPath:keyPath];
      }
    } else if (deSemaphoreLayerLayoutEnabled(layer)) {
      // The default in Figma layout is last on top. Outside layout, Origami's
      // first-on-top default still applies when no explicit stack was recorded.
      stacking = diamond::engine::SublayerStacking::LastOnTop;
    }
  }

  return stacking;
}

#pragma mark - Text Helpers

static NSLayoutManager *deSemaphoreLayoutManager()
{
  static NSLayoutManager *manager;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    manager = [NSLayoutManager new];
  });
  return manager;
}

static NSInteger deSemaphoreAppKitFontWeight(NSNumber *fontWeight)
{
  NSInteger weight = fontWeight.integerValue;
  if (weight <= 100) {
    return 2;
  } else if (weight <= 200) {
    return 3;
  } else if (weight <= 300) {
    return 4;
  } else if (weight <= 400) {
    return 5;
  } else if (weight <= 500) {
    return 6;
  } else if (weight <= 600) {
    return 8;
  } else if (weight <= 700) {
    return 9;
  } else if (weight <= 800) {
    return 10;
  }
  return 11;
}

static NSFont *deSemaphoreFont(NSString *postscriptName, NSString *family, NSNumber *fontWeight, CGFloat fontSize)
{
  if (postscriptName.length) {
    if (NSFont *const font = [NSFont fontWithName:postscriptName size:fontSize]) {
      return font;
    }
  }

  if (!family.length) {
    return nil;
  }

  NSFontManager *const fontManager = [NSFontManager sharedFontManager];
  NSString *installedFamily = nil;
  for (NSString *const candidate in fontManager.availableFontFamilies) {
    if ([candidate.lowercaseString isEqualToString:family.lowercaseString]) {
      installedFamily = candidate;
      break;
    }
  }
  if (!installedFamily) {
    return nil;
  }

  NSInteger weight = fontWeight != nil ? deSemaphoreAppKitFontWeight(fontWeight) : 5;
  return [fontManager fontWithFamily:installedFamily traits:0 weight:weight size:fontSize];
}

static NSFont *deSemaphoreFontFromTextLayer(DESemaphoreTextLayer *layer)
{
  return deSemaphoreFont(
    layer.fontPostscriptName, layer.fontFamily, layer.fontWeight.val, [layer.fontSize.val floatValue]);
}

static CGFloat deSemaphoreDefaultBaselineOffsetFromTextLayer(DESemaphoreTextLayer *layer)
{
  NSFont *font = deSemaphoreFontFromTextLayer(layer);
  return [deSemaphoreLayoutManager() defaultBaselineOffsetForFont:font];
}

// This is the default line spacing for the font name/size on macOS.
static CGFloat deSemaphoreNaturalLineHeightFromTextLayer(DESemaphoreTextLayer *layer)
{
  if (NSFont *const font = deSemaphoreFontFromTextLayer(layer)) {
    return [deSemaphoreLayoutManager() defaultLineHeightForFont:font];
  }
  return 0;
}

// Specified line spacing or the default if none specified.
static CGFloat deSemaphoreLineHeightFromTextLayer(DESemaphoreTextLayer *layer)
{
  if (NSNumber *const lineSpacing = layer.lineSpacing.val; lineSpacing != nil) {
    return [lineSpacing floatValue];
  }
  return deSemaphoreNaturalLineHeightFromTextLayer(layer);
}

static BOOL deSemaphoreCapHeightLeadingTrimFromTextLayer(DESemaphoreTextLayer *layer)
{
  return layer.leadingTrim == DESemaphoreLeadingTrimCapHeight;
}

static NSUInteger deSemaphoreSublayerCount(DESemaphoreLayer *layer)
{
  // All layers that can have sublayers extend the DESemaphoreLayersLayer class.
  if (auto *const layersLayer = DESafeCastToClass(layer, DESemaphoreLayersLayer)) {
    return layersLayer.layers.count;
  }
  return 0;
}

#pragma mark - Patch

// Helper that calls the specified valueBlock to get the value from semaphore data and then
// sets that value on the port with the given portTag.
static void deSemaphoreSetPortValue(DEIdentifier portTag,
                                    DESemaphorePortValueBlock valueBlock,
                                    BOOL required,
                                    const DESemaphoreSource source,
                                    DESemaphoreLayer *semaphoreLayer,
                                    DESemaphoreSetPortContext context,
                                    id extra,
                                    DEPatchInstance *layer,
                                    DESemaphoreReaderState *state,
                                    NSError *_Nullable *_Nonnull outError)
{
  NSError *valueError = nil;
  DEValue *value = valueBlock(semaphoreLayer, context, extra, required, source, state, &valueError);
  if (valueError) {
    if (outError) {
      *outError = valueError;
    }
    return;
  }

  DEPortModel *port = [layer findInputPortWithTag:portTag];
  if (port) {
    state.values[@(port.identifier)] = value;
  } else if (outError) {
    *outError = [NSError semaphoreErrorNoPortWithTag:portTag onPatchWithPrototype:layer.prototype];
  }
}

#pragma mark - Common Ports

deDefinePortValueBlockFunction(deSemaphoreEnableValueBlock)
{
  DEValue *value = nil;
  if (extra != nil) {
    BOOL enable = [(NSNumber *)extra boolValue];
    value = [DEValue valueWithBool:enable];
  } else if (layer.visible) {
    value = [DEValue valueWithBool:[layer.visible.val boolValue]];
  } else if (!required) {
    value = [DEValue valueWithBool:YES]; // Defaults to visible/enable
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"visible"];
  }
  return value;
};

static DEValue *deSemaphoreTextAnchorFromLayerData(DESemaphoreTextLayer *layer,
                                                   const DESemaphoreSource source,
                                                   NSError *_Nullable *_Nonnull outError)
{
  // For Figma semaphores, we always treat text layers as if the anchor is top-left.
  if (source == DESemaphoreSourceFigma) {
    return [DEValue valueWithFloatVec2: {0., 0.}];
  }

  DESemaphoreTextAlignmentHorizontal horizontalAlignment = layer.textAlignmentHorizontal;
  DESemaphoreTextAlignmentVertical verticalAlignment = layer.textAlignmentVertical;
  CGFloat xAnchor = 0;
  CGFloat yAnchor = 0;
  switch (horizontalAlignment) {
    case DESemaphoreTextAlignmentHorizontalCenter:
      xAnchor = 0.5;
      break;
    case DESemaphoreTextAlignmentHorizontalRight:
      xAnchor = 1;
      break;

    case DESemaphoreTextAlignmentHorizontalLeft:
    case DESemaphoreTextAlignmentHorizontalJustified:
    case DESemaphoreTextAlignmentHorizontalNatural:
    default:
      break;
  }

  switch (verticalAlignment) {
    case DESemaphoreTextAlignmentVerticalCenter:
      yAnchor = 0.5;
      break;
    case DESemaphoreTextAlignmentVerticalBottom:
      yAnchor = 1;
      break;

    case DESemaphoreTextAlignmentVerticalTop:
    default:
      break;
  }

  return [DEValue valueWithFloatVec2: {xAnchor, yAnchor}];
}

static BOOL deSemaphoreInLayoutWithAbsolutePosition(DESemaphoreLayer *layer, DESemaphoreReaderState *state)
{
  BOOL result = NO;

  if (state.inLayout) {
    result = deSemaphoreLayoutPositionRead(layer.layout.position);
  }

  return result;
}

static DEValue *deSemaphoreLayoutAnchorFromLayerData(DESemaphoreLayer *layer,
                                                     BOOL required,
                                                     DESemaphoreReaderState *state,
                                                     NSError *_Nullable *_Nonnull outError)
{
  NSString *anchorX = layer.metadata.layout.anchorX;
  NSString *anchorY = layer.metadata.layout.anchorY;

  // Set an error if required and missing or invalid.
  if (required && outError) {
    NSString *anchorXKeyPath = @"metadata.layout.anchorX";
    NSString *anchorYKeyPath = @"metadata.layout.anchorY";
    if (anchorX == nil) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:anchorXKeyPath];
    } else if (anchorY == nil) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:anchorYKeyPath];
    } else if (deSemaphoreLayoutAnchorValid(anchorX)) {
      *outError = [NSError semaphoreErrorInvalidValue:anchorX forLayerKeyPath:anchorXKeyPath];
    } else if (deSemaphoreLayoutAnchorValid(anchorY)) {
      *outError = [NSError semaphoreErrorInvalidValue:anchorY forLayerKeyPath:anchorYKeyPath];
    }
  }

  // Regardless of whether x or y is missing or invalid, the read will return a usable default,
  // so we will just always return what it says.
  CGFloat x = deSemaphoreLayoutAnchorRead(anchorX);
  CGFloat y = deSemaphoreLayoutAnchorRead(anchorY);
  return [DEValue valueWithFloatVec2: {x, y}];
}

deDefinePortValueBlockFunction(deSemaphoreAnchorValueBlock)
{
  // Not specified, but assumed to be top-left, so we must set it as we default to middle-middle.
  DEValue *value = [DEValue valueWithFloatVec2: {0, 0}];

  if (deSemaphoreInLayoutWithAbsolutePosition(layer, state)) {
    value = deSemaphoreLayoutAnchorFromLayerData(layer, required, state, outError);
  }

  // TODO: What about text layers that are absolutely positioned??

  // Text layers in Studio use anchor to specify alignment, so use that.
  if (context == DESemaphoreSetPortContextText) {
    value = deSemaphoreTextAnchorFromLayerData(DESafeCastToClass(layer, DESemaphoreTextLayer), source, outError);
  }

  return value;
};

deDefinePortValueBlockFunction(deSemaphoreRotationValueBlock)
{
  // Use rotation to support vertical and horizontal flipping.
  CGFloat xRotation = [layer.isFlippedVertical.val boolValue] ? 180 : 0;
  CGFloat yRotation = [layer.isFlippedHorizontal.val boolValue] ? 180 : 0;

  DEValue *value = nil;
  if (layer.rotation) {
    CGFloat zRotation = [layer.rotation.val floatValue];
    value = [DEValue valueWithFloatVec3: {xRotation, yRotation, zRotation}];
  } else if (!required) {
    value = [DEValue valueWithFloatVec3: {xRotation, yRotation, 0}];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"rotation"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreOpacityValueBlock)
{
  DEValue *value = nil;
  DESemaphoreFill *const activeFill = layer.gradientFill ?: layer.fill;
  NullableFloat *const paintOpacity = activeFill.opacity;
  if (layer.opacity || paintOpacity) {
    CGFloat opacity = layer.opacity ? [layer.opacity.val floatValue] : 1;
    if (paintOpacity) {
      opacity *= [paintOpacity.val floatValue];
    }
    value = [DEValue valueWithFloat:opacity];
  } else if (!required) {
    value = [DEValue valueWithFloat:1];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"opacity"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreBlendModeValueBlock)
{
  const diamond::engine::BlendMode blendMode = deSemaphoreBlendModeRead(layer.blendMode);
  return [DEValue valueWithInteger:static_cast<DEInteger>(blendMode)];
};

deDefinePortValueBlockFunction(deSemaphorePositionValueBlock)
{
  NSError *frameError = nil;
  CGRect frame = [layer.frame toCGRect];

  const BOOL inLayoutAndAbsolutePosition = deSemaphoreInLayoutWithAbsolutePosition(layer, state);
  if (state.inLayout && !inLayoutAndAbsolutePosition) {
    // If we are inside layout and relatively positioned, then drop the position data, since we use
    // that as an offset and want to be positioned by layout instead. Avoid text adjustments below.
    frame.origin = CGPointZero;
  } else if ([layer isKindOfClass:DESemaphoreTextLayer.class]) {
    DESemaphoreTextLayer *textLayer = (DESemaphoreTextLayer *)layer;
    // In text layers, we use anchor for alignment but the position assumes anchored top-left, so we have to adjust
    // the positioning to be correct.
    if (CGFloat parentWidth = state.parentWidth.asScalar()) {
      // NOTE: Do not get errors/warnings for text anchor here, will get it when setting anchor itself.
      NSError *textAnchorError = nil;
      DEFloatVec2 textAnchor = [deSemaphoreTextAnchorFromLayerData(textLayer, source, &textAnchorError) floatVec2Value];
      frame.origin.x = frame.origin.x - (parentWidth - frame.size.width) * textAnchor.x;
    }
    if (textLayer.baseline.val != nil) {
      CGFloat lineHeight = deSemaphoreLineHeightFromTextLayer(textLayer);
      CGFloat naturalLineHeight = deSemaphoreNaturalLineHeightFromTextLayer(textLayer);
      // TODO(14688277): We shouldn't have to check this, but semaphore has a bug where the baseline is
      // incorrect when using the automatic default. Either way, this doesn't affect the result.
      if (lineHeight != naturalLineHeight) {
        CGFloat baseline = [textLayer.baseline.val floatValue];
        frame.origin.y += (lineHeight - deSemaphoreDefaultBaselineOffsetFromTextLayer(textLayer) - baseline);
      }
    } else {
      DESemaphoreAddWarning([NSError semaphoreWarningForLineHeightWithoutOtherFontInfo]);
    }
  }

  DEValue *value = nil;
  if (!frameError) {
    value = [DEValue valueWithFloatVec2: {frame.origin.x, frame.origin.y}];
  } else if (!required) {
    value = [DEValue valueWithFloatVec2: {0, 0}];
  } else if (outError) {
    *outError = frameError;
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreSizeValueBlock)
{
  NSError *frameError = nil;
  CGRect frame = [layer.frame toCGRect];

  DESemaphoreTextLayer *const textLayer =
    context == DESemaphoreSetPortContextText ? DESafeCastToClass(layer, DESemaphoreTextLayer) : nil;

  using namespace diamond::engine;
  Dimension widthDimension;
  Dimension heightDimension;

  // Adjust for layout
  if (deSemaphoreLayerLayoutEnabled(layer) || (state.inLayout && state.semaphoreSource == DESemaphoreSourceFigma)) {
    // Adjust width for AUTO and GROW.
    if (NSString *layoutWidth = layer.metadata.layout.width) {
      if ([layoutWidth isEqualToString:kDESemaphoreLayoutSizeAuto]) {
        frame.size.width = 0;
        widthDimension.type = DimensionType::AUTO;
      } else if ([layoutWidth isEqualToString:kDESemaphoreLayoutSizeGrow]) {
        // Only apply GROW when the parent is not AUTO, otherwise it will have no width.
        if (!state.parentWidth.isAuto()) {
          widthDimension.type = DimensionType::GROW;
        }
      }
    }

    // Adjust height for AUTO and GROW
    if (NSString *layoutHeight = layer.metadata.layout.height) {
      if ([layoutHeight isEqualToString:kDESemaphoreLayoutSizeAuto]) {
        frame.size.height = 0;
        heightDimension.type = DimensionType::AUTO;
      } else if ([layoutHeight isEqualToString:kDESemaphoreLayoutSizeGrow]) {
        // Only apply GROW when the parent is not AUTO, otherwise it will have no width.
        if (!state.parentHeight.isAuto()) {
          heightDimension.type = DimensionType::GROW;
        }
      }
    }
  }
  // A bit hacky here, but we have to look at the Sketch text behavior to determine if the width should
  // actually be respected or if we want autosizing. Should only adjust FIXED to AUTO.
  else if (textLayer != nil && widthDimension.isFixed() && layer.metadata.sketch != nil &&
           layer.metadata.sketch.textBehaviour == DESemaphoreTextBehaviorAuto) {
    frame.size.width = 0;
    widthDimension.type = DimensionType::AUTO;
  }

  // Adjust text height to auto if possible to do without loss of computed size.
  if (textLayer != nil) {
    if (heightDimension.isFixed()) {
      const CGFloat lineHeight = deSemaphoreLineHeightFromTextLayer(textLayer);
      // If height is an exact multiple of line height we have multiple lines and it
      // is safe to auto-size height.
      if (fmodf(frame.size.height, lineHeight) == 0.0) {
        frame.size.height = 0;
        heightDimension.type = DimensionType::AUTO;
      }
      // If the line height is greater than the frame height, then let's assume for now
      // that this is a vertical-trim text layer from Figma. We need a real flag for this
      // since this will not catch multi-line text.
      else if (deSemaphoreCapHeightLeadingTrimFromTextLayer(textLayer)) {
        frame.size.height = 0;
        heightDimension.type = DimensionType::AUTO;
      }

      // If exactly one line of text and width is fixed, then we can auto-size width.
      if (lineHeight == frame.size.height && widthDimension.isFixed()) {
        frame.size.width = 0;
        widthDimension.type = DimensionType::AUTO;
      }
    } else if (heightDimension.type == DimensionType::GROW) {
      // If the font is taller than the space Figma gave to it, then it actually needs to
      // use auto sizing instead of grow, or it will become too tall.
      const CGFloat fontSize = [textLayer.fontSize.val floatValue];
      if (state.semaphoreSource == DESemaphoreSourceFigma && fontSize > frame.size.height) {
        frame.size.height = 0;
        heightDimension.type = DimensionType::AUTO;
      }
    }
  }

  DEValue *value = nil;
  if (!frameError) {
    // Helper to apply the same logic to both dimensions to finalize.
    void (^finalizeDimension)(Dimension &, const Dimension &, const CGFloat) =
      ^void(Dimension &dimension, const Dimension &parentDimension, const CGFloat size) {
        switch (dimension.type) {
          case DimensionType::FIXED:
            // If dimension is fixed, then set the size.
            dimension.value = size;
            break;

          case DimensionType::GROW:
            // If this is a text layer with a GROW dimension and the parent has AUTO for the
            // same dimension, then we have to set our dimension to AUTO so that we will be
            // sized the same as in Sketch.
            if (textLayer != nil && parentDimension.type == DimensionType::AUTO) {
              dimension.type = DimensionType::AUTO;
            }
            break;

          case DimensionType::AUTO:
          case DimensionType::PERCENTAGE:
          default:
            // Nothing to do to finalize.
            break;
        }
      };

    finalizeDimension(widthDimension, state.parentWidth, frame.size.width);
    finalizeDimension(heightDimension, state.parentHeight, frame.size.height);

    value = [DEValue valueWithDimensionVec2:DimensionVec2(widthDimension, heightDimension)];
  } else if (!required) {
    value = [DEValue valueWithDimensionVec2:DimensionVec2Make({0, 0})];
  } else if (outError) {
    *outError = frameError;
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreMasksToBoundsValueBlock)
{
  DEValue *value = nil;
  DESemaphoreGroupLayer *group = DESafeCastToClass(layer, DESemaphoreGroupLayer);
  DESemaphoreArtboardLayer *artboard = DESafeCastToClass(layer, DESemaphoreArtboardLayer);
  if (NullableBool *const clip = group.clip ?: artboard.clip) {
    BOOL maskToBounds = [clip.val boolValue];
    value = [DEValue valueWithBool:maskToBounds];
  } else if (!required) {
    value = [DEValue valueWithBool:NO];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:kDESemaphoreKeyClip];
  }
  return value;
};

#pragma mark - Color Ports

static DEValue *deSemaphoreValueFromColorData(DESemaphoreColor *color,
                                              NSString *colorKeyPath,
                                              BOOL required,
                                              NSError *_Nullable *_Nonnull outError,
                                              DEValue *_Nullable defaultColor = nil)
{
  if (defaultColor == nil) {
    defaultColor = [DEValue valueWithColorSRGBComponents: {0, 0, 0, 0}];
  }
  if (!color) {
    if (!required) {
      return defaultColor;
    }
    if (outError) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:colorKeyPath];
    }
    return nil;
  }

  return [DEValue valueWithColorSRGBComponents: {color.r, color.g, color.b, color.a}];
}

static DEValue *deSemaphoreGradientColorValue(DESemaphoreGradient *gradient,
                                              NSString *gradientKeyPath,
                                              BOOL required,
                                              NSError *_Nullable *_Nonnull outError)
{
  if (!gradient) {
    if (!required) {
      return nil;
    }
    if (outError) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:gradientKeyPath];
    }
    return nil;
  }

  // Determine gradient type
  diamond::engine::GradientColorType gradientType = diamond::engine::GradientColorType::NONE;
  if ([gradient.type isEqualToString:kDESemaphoreGradientTypeLinear]) {
    gradientType = diamond::engine::GradientColorType::LINEAR;
  } else if ([gradient.type isEqualToString:kDESemaphoreGradientTypeRadial]) {
    gradientType = diamond::engine::GradientColorType::RADIAL;
  }

  // Build gradient stops
  std::vector<diamond::engine::GradientStop> gradientStops;

  // Prefer stops array if available (new multi-stop format)
  if (gradient.stops && gradient.stops.count > 0) {
    gradientStops.reserve(gradient.stops.count);
    for (DESemaphoreGradientStop *stop in gradient.stops) {
      diamond::engine::Color color {stop.color.r, stop.color.g, stop.color.b, stop.color.a};
      gradientStops.push_back(diamond::engine::GradientStop {stop.position, color});
    }
  } else {
    // Fall back to startColor/endColor for backward compatibility
    if (gradient.startColor) {
      diamond::engine::Color startColor {
        gradient.startColor.r, gradient.startColor.g, gradient.startColor.b, gradient.startColor.a};
      gradientStops.push_back(diamond::engine::GradientStop {0.0f, startColor});
    }
    if (gradient.endColor) {
      diamond::engine::Color endColor {
        gradient.endColor.r, gradient.endColor.g, gradient.endColor.b, gradient.endColor.a};
      gradientStops.push_back(diamond::engine::GradientStop {1.0f, endColor});
    }
  }

  // Build start and end positions
  // Normalize to avoid negative zero (-0.0) display issues
  auto normalizeZero = [](float v) { return v == 0.0f ? 0.0f : v; };
  diamond::engine::Point startPosition {normalizeZero(gradient.startPosition.x),
                                        normalizeZero(gradient.startPosition.y)};
  diamond::engine::Point endPosition {normalizeZero(gradient.endPosition.x), normalizeZero(gradient.endPosition.y)};

  float radialRatio = gradient.radialRatio;
  diamond::engine::GradientColor gradientColor(gradientStops, gradientType, startPosition, endPosition, radialRatio);

  return [DEValue valueWithGradientColor:gradientColor];
}

deDefinePortValueBlockFunction(deSemaphoreForegroundColorValueBlock)
{
  NSString *colorKeyPath = @"fill.color";

  DESemaphoreColor *color;
  if (DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer)) {
    if (textLayer.textColor) {
      color = textLayer.textColor;
      colorKeyPath = @"textColor";
    }
  }
  if (!color) {
    DESemaphoreFill *const gradientFill = layer.gradientFill;
    if ([gradientFill.type isEqualToString:kDESemaphoreFillTypeGradient] && gradientFill.gradient) {
      return deSemaphoreGradientColorValue(gradientFill.gradient, @"gradientFill.gradient", required, outError);
    }
    DESemaphoreFill *const fill = layer.fill;
    if ([fill.type isEqualToString:kDESemaphoreFillTypeGradient] && fill.gradient) {
      return deSemaphoreGradientColorValue(fill.gradient, @"fill.gradient", required, outError);
    }
    color = fill.color;
  }
  return deSemaphoreValueFromColorData(color, colorKeyPath, required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreBackgroundColorValueBlock)
{
  DEValue *defaultColor = nil;

  // Default artboards to have a white background if none specified.
  if (context == DESemaphoreSetPortContextArtboard) {
    defaultColor = [DEValue valueWithColorSRGBComponents: {1, 1, 1, 1}];
  }

  // First check gradientFill (new format: image + gradient data from plugin)
  DESemaphoreFill *gradientFill = layer.gradientFill;
  if ([gradientFill.type isEqualToString:kDESemaphoreFillTypeGradient] && gradientFill.gradient) {
    return deSemaphoreGradientColorValue(gradientFill.gradient, @"gradientFill.gradient", required, outError);
  }
  // Then check regular fill (for direct gradient fills)
  DESemaphoreFill *fill = layer.fill;
  if ([fill.type isEqualToString:kDESemaphoreFillTypeGradient] && fill.gradient) {
    return deSemaphoreGradientColorValue(fill.gradient, @"fill.gradient", required, outError);
  }

  return deSemaphoreValueFromColorData(
    DESafeCastToClass(extra, DESemaphoreColor) ?: layer.fill.color, @"fill.color", required, outError, defaultColor);
};

deDefinePortValueBlockFunction(deSemaphoreStrokeColorValueBlock)
{
  // Nothing specified stroke color, yet, so just make it transparent so we do not show it.
  DEValue *value = [DEValue valueWithColorSRGBComponents: {0., 0., 0., 0.}];

  if (context == DESemaphoreSetPortContextBorder) {
    NSString *borderType = layer.border.type;
    if ([borderType isEqualToString:@"color"]) {
      if (layer.border.color) {
        value = deSemaphoreValueFromColorData(layer.border.color, @"border.color", required, outError);
      } else if (required && outError) {
        *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"border.color"];
      }
    } else if ([borderType isEqualToString:@"gradient"]) {
      if (layer.border.gradient) {
        value = deSemaphoreGradientColorValue(layer.border.gradient, @"border.gradient", required, outError);
      } else if (required && outError) {
        *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"border.color"];
      }
    } else {
      // Unknown or empty border type
      if (!required) {
        if (borderType != nil) {
          DESemaphoreAddWarning([NSError semaphoreWarningForUnsupportedBorderType:borderType]);
        } else {
          DESemaphoreAddWarning([NSError semaphoreWarningForUnspecifiedBorderType]);
        }
      } else if (outError) {
        if (borderType != nil) {
          *outError = [NSError semaphoreErrorInvalidValue:borderType forLayerKeyPath:@"border.type"];
        } else {
          *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"border.type"];
        }
      }
    }
  }

  return value;
};

#pragma mark - Text Layer Ports

deDefinePortValueBlockFunction(deSemaphoreTextValueBlock)
{
  // When setting text, let's check for multiple attributed runs being set for it, which we
  // do not currently support, so we can give a custom warning message.
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  if (textLayer.attributeRuns.count > 1) {
    DESemaphoreAddWarning([NSError semaphoreWarningForTextHasMultipleAttributeRuns]);
  }

  DEValue *value = nil;
  if (textLayer.value) {
    value = [DEValue valueWithString:textLayer.value];
  } else if (!required) {
    value = [DEValue valueWithString:@""];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"value"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreFontNameValueBlock)
{
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  NSString *const postscriptName = textLayer.fontPostscriptName;
  NSFont *const exactFont =
    postscriptName.length ? [NSFont fontWithName:postscriptName size:[textLayer.fontSize.val floatValue]] : nil;
  if (postscriptName.length && !exactFont) {
    DESemaphoreAddWarning([NSError semaphoreWarningForMissingFont:postscriptName]);
  }

  if (NSFont *const font = exactFont ?: deSemaphoreFontFromTextLayer(textLayer)) {
    value = [DEValue valueWithString:font.fontName];
  } else if (NSString *const fontName = postscriptName.length ? postscriptName : textLayer.fontFamily;
             fontName.length) {
    if (!postscriptName.length) {
      DESemaphoreAddWarning([NSError semaphoreWarningForMissingFont:fontName]);
    }
    value = [DEValue valueWithString:fontName];
  } else if (!required) {
    value = [DEValue valueWithString:@"System-Bold"];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"fontPostscriptName"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreFontSizeValueBlock)
{
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  if (textLayer.fontSize) {
    CGFloat fontSize = [textLayer.fontSize.val floatValue];
    value = [DEValue valueWithFloat:fontSize];
  } else if (!required) {
    value = [DEValue valueWithFloat:50];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"fontSize"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreFontLineHeightValueBlock)
{
  // NOTE: Semaphore calls line height lineSpacing.
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  if (textLayer.lineSpacing) {
    CGFloat lineSpacing = deSemaphoreLineHeightFromTextLayer(textLayer);
    value = [DEValue valueWithFloat:lineSpacing];
  } else if (!required) {
    value = [DEValue valueWithFloat:0];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"lineSpacing"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreFontCharacterSpacingValueBlock)
{
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  if (textLayer.characterSpacing) {
    CGFloat characterSpacing = [textLayer.characterSpacing.val floatValue];

    // Semaphore doesn't currently differentiate between auto and 0, so assume auto for 0 for now. (#13502414)
    if (characterSpacing == 0) {
      value = [DEValue valueWithFloat:-10000];
    } else {
      value = [DEValue valueWithFloat:characterSpacing];
    }
  } else if (!required) {
    value = [DEValue valueWithFloat:-10000];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"characterSpacing"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreFontParagraphSpacingValueBlock)
{
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  if (textLayer.paragraphSpacing) {
    CGFloat paragraphSpacing = [textLayer.paragraphSpacing.val floatValue];
    value = [DEValue valueWithFloat:paragraphSpacing];
  } else if (!required) {
    value = [DEValue valueWithFloat:0];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"paragraphSpacing"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreHorizontalTextAlignmentValueBlock)
{
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);

  switch (textLayer.textAlignmentHorizontal) {
    case DESemaphoreTextAlignmentHorizontalLeft:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::TextAlignment::LEFT];
    case DESemaphoreTextAlignmentHorizontalCenter:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::TextAlignment::CENTER];
    case DESemaphoreTextAlignmentHorizontalRight:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::TextAlignment::RIGHT];
    case DESemaphoreTextAlignmentHorizontalJustified:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::TextAlignment::JUSTIFY];

    case DESemaphoreTextAlignmentHorizontalNatural:
    default:
      break;
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreVerticalTextAlignmentValueBlock)
{
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);

  if (!textLayer) {
    return nil;
  }

  switch (textLayer.textAlignmentVertical) {
    case DESemaphoreTextAlignmentVerticalTop:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::VerticalAlignment::TOP];
    case DESemaphoreTextAlignmentVerticalCenter:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::VerticalAlignment::MIDDLE];
    case DESemaphoreTextAlignmentVerticalBottom:
      return [DEValue valueWithInteger:(DEInteger)diamond::engine::VerticalAlignment::BOTTOM];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESemaphoreTextAlignmentVertical, textLayer.textAlignmentVertical);
  }
};

deDefinePortValueBlockFunction(deSemaphoreTextAttributesValueBlock)
{
  DEValue *value = nil;
  DESemaphoreTextLayer *textLayer = DESafeCastToClass(layer, DESemaphoreTextLayer);
  if (textLayer.attributeRuns.count > 0) {
    NSMutableArray<NSDictionary *> *jsonAttributes = [NSMutableArray new];
    for (int i = 0; i != textLayer.attributeRuns.count; ++i) {
      NSMutableDictionary *const jsonAttribute = [[textLayer.attributeRuns[i] toDict] mutableCopy];
      NSString *const fontPostscriptName = DESafeCastToClass(jsonAttribute[@"fontPostscriptName"], NSString);
      NSString *const fontFamily = DESafeCastToClass(jsonAttribute[@"fontFamily"], NSString);
      NSNumber *const fontWeight = DESafeCastToClass(jsonAttribute[@"fontWeight"], NSNumber);
      NSNumber *const fontSize = DESafeCastToClass(jsonAttribute[@"fontSize"], NSNumber);
      NSFont *const font =
        fontSize != nil ? deSemaphoreFont(fontPostscriptName, fontFamily, fontWeight, fontSize.floatValue) : nil;
      if (font) {
        jsonAttribute[@"fontPostscriptName"] = font.fontName;
      }
      [jsonAttributes addObject:jsonAttribute];
    }
    diamond::engine::TextAttributes textAttributes =
      diamond::engine::textAttributesFromJSON(textLayer.value ?: @"", jsonAttributes, 1);
    DETextAttributesModel *model = [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];
    value = [DEValue valueWithTextAttributes:model];
  } else if (!required) {
    diamond::engine::TextAttributes textAttributes;
    DETextAttributesModel *model = [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];
    value = [DEValue valueWithTextAttributes:model];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"paragraphSpacing"];
  }
  return value;
};

#pragma mark - Gradient Fill Ports

deDefinePortValueBlockFunction(deSemaphoreSetPortGradientTypeBlock)
{
  DEValue *linearValue = [DEValue valueWithInteger:(DEInteger)diamond::engine::GradientType::LINEAR];

  NSString *gradientTypeKeyPath = @"fill.gradient.type";
  if (!layer.fill.gradient.type) {
    if (!required) {
      return linearValue;
    }
    if (outError) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:gradientTypeKeyPath];
    }
    return nil;
  }

  if ([layer.fill.gradient.type isEqualToString:@"linear"]) {
    return linearValue;
  } else if ([layer.fill.gradient.type isEqualToString:@"radial"]) {
    return [DEValue valueWithInteger:(DEInteger)diamond::engine::GradientType::RADIAL];
  } else if (!required) {
    return linearValue;
  } else {
    if (outError) {
      *outError = [NSError semaphoreErrorInvalidValue:layer.fill.gradient.type forLayerKeyPath:gradientTypeKeyPath];
    }
    return nil;
  }
};

static DEValue *deSemaphoreValueFromPointData(DESemaphorePoint *_Nullable point,
                                              NSString *pointKeyPath,
                                              BOOL required,
                                              NSError *_Nullable *_Nonnull outError)
{
  if (!point) {
    if (!required) {
      return [DEValue valueWithFloatVec2: {0, 0}];
    }
    if (outError) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:pointKeyPath];
    }
    return nil;
  }

  return [DEValue valueWithFloatVec2: {point.x, point.y}];
}

deDefinePortValueBlockFunction(deSemaphoreSetPortGradientStartPositionBlock)
{
  return deSemaphoreValueFromPointData(
    layer.fill.gradient.startPosition, @"fill.gradient.startPosition", required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreSetPortGradientEndPositionBlock)
{
  return deSemaphoreValueFromPointData(
    layer.fill.gradient.endPosition, @"fill.gradient.endPosition", required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreSetPortGradientStartColorBlock)
{
  return deSemaphoreValueFromColorData(layer.fill.gradient.startColor, @"fill.gradient.startColor", required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreSetPortGradientEndColorBlock)
{
  return deSemaphoreValueFromColorData(layer.fill.gradient.endColor, @"fill.gradient.endColor", required, outError);
};

#pragma mark - Shadows

static DESemaphoreShadow *deSemaphoreShadowFromLayer(DESemaphoreLayer *layer)
{
  // Semaphore can have multiple shadows, but we only have one, so we just grab the first one.
  return layer.shadows.firstObject;
}

deDefinePortValueBlockFunction(deSemaphoreSetPortShadowColorValueBlock)
{
  DESemaphoreShadow *shadow = deSemaphoreShadowFromLayer(layer);
  return deSemaphoreValueFromColorData(shadow.color, @"shadow.color", required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreSetPortShadowOpacityValueBlock)
{
  DESemaphoreShadow *shadow = deSemaphoreShadowFromLayer(layer);

  DEValue *value = nil;
  if (shadow) {
    value = [DEValue valueWithFloat:1.0]; // Opaque if any shadow exists.
  } else if (!required) {
    value = [DEValue valueWithFloat:0.0]; // Transparent if no shadow exists.
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"shadow"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreSetPortShadowRadiusValueBlock)
{
  DESemaphoreShadow *shadow = deSemaphoreShadowFromLayer(layer);

  DEValue *value = nil;
  if (shadow.blur) {
    CGFloat blur = [shadow.blur.val floatValue];
    if (source == DESemaphoreSourceFigma) {
      blur = deSemaphoreBlurRadiusFromFigmaRadius(blur);
    }
    value = [DEValue valueWithFloat:blur];
  } else if (!required) {
    value = [DEValue valueWithFloat:0.0];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"shadow.blur"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreSetPortShadowOffsetValueBlock)
{
  DESemaphoreShadow *shadow = deSemaphoreShadowFromLayer(layer);
  return deSemaphoreValueFromPointData(shadow.offset, @"shadow.offset", required, outError);
};

#pragma mark - Layout

// Helper to grab a Vec4 that is split up across Top/Right/Bottom/Left keys.
static DEValue *deSemaphoreValueForLayoutVec4(NSArray<NullableFloat *> *_Nullable values,
                                              NSString *keyPath,
                                              bool required,
                                              NSError *_Nullable *_Nonnull outError)
{
  NullableFloat *top = nil;
  NullableFloat *right = nil;
  NullableFloat *bottom = nil;
  NullableFloat *left = nil;

  DEValue *value = nil;
  if (values != nil && values.count >= 1 && values.count <= 4) {
    if (values.count == 1) {
      // [X] => [X, X, X, X]
      top = values[0];
      right = values[0];
      bottom = values[0];
      left = values[0];
    } else if (values.count == 2) {
      // [X, Y] => [X, Y, X, Y]
      top = values[0];
      right = values[1];
      bottom = values[0];
      left = values[1];
    } else if (values.count == 3) {
      // [A, B, C] => [A, B, C, B]
      top = values[0];
      right = values[1];
      bottom = values[2];
      left = values[1];
    } else if (values.count == 4) {
      // [A, B, C, D] => [A, B, C, D]
      top = values[0];
      right = values[1];
      bottom = values[2];
      left = values[3];
    }
  }

  if (top != nil && right != nil && bottom != nil && left != nil) {
    value = [DEValue valueWithFloatVec4: {
                                           .x = [top.val floatValue],
                                           .y = [right.val floatValue],
                                           .z = [bottom.val floatValue],
                                           .w = [left.val floatValue],
                                         }];
  } else if (!required) {
    value = [DEValue valueWithFloatVec4: {0, 0, 0, 0}];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
  }
  return value;
}

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutEnabledValueBlock)
{
  bool enabled = false;
  if (layer.layout) {
    enabled = deSemaphoreLayerLayoutEnabled(layer);
  } else if (required && outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"layout.isEnabled"];
  }
  return [DEValue valueWithBool:enabled];
};

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutSpacingValueBlock)
{
  using namespace diamond::engine;
  DESemaphoreLayerMetadataLayout *layoutMetadata = layer.metadata.layout;
  NullableFloat *spacingX = layoutMetadata.spacingX;
  NullableFloat *spacingY = layoutMetadata.spacingY;
  BOOL spaceBetweenX = [layoutMetadata.spaceBetweenX.val boolValue];
  BOOL spaceBetweenY = [layoutMetadata.spaceBetweenY.val boolValue];

  // Was spacing properly set?
  BOOL spacingSpecified = spacingX != nil || spacingY != nil || spaceBetweenX || spaceBetweenY;

  // If this is from Figma and there is only one sublayer, then we will use
  // AROUND instead of BETWEEN to match how Figma displays items. Computed
  // lazily only if we need to know it.
  std::optional<bool> fromFigmaAndShouldUseAroundSpacing = std::nullopt;
  bool (^computeFromFigmaAndShouldUseAroundSpacing)(void) = ^(void) {
    if (source == DESemaphoreSourceFigma) {
      if (auto *const group = DESafeCastToClass(layer, DESemaphoreGroupLayer)) {
        return group.layers.count == 1;
      }
    }
    return false;
  };

  DEValue *value;
  if (spacingSpecified) {
    // Calculate if we have fixed spacing or space between for each axis
    SpacingVec2 spacing = SpacingVec2();
    if (spaceBetweenX) {
      if (!fromFigmaAndShouldUseAroundSpacing.has_value()) {
        fromFigmaAndShouldUseAroundSpacing = computeFromFigmaAndShouldUseAroundSpacing();
      }
      if (*fromFigmaAndShouldUseAroundSpacing) {
        spacing.x = Spacing(SpacingType::AROUND, 0);
      } else {
        spacing.x = Spacing(SpacingType::BETWEEN, 0);
      }
    } else {
      spacing.x = SpacingMake([spacingX.val floatValue]);
    }

    if (spaceBetweenY) {
      if (!fromFigmaAndShouldUseAroundSpacing.has_value()) {
        fromFigmaAndShouldUseAroundSpacing = computeFromFigmaAndShouldUseAroundSpacing();
      }
      if (*fromFigmaAndShouldUseAroundSpacing) {
        spacing.y = Spacing(SpacingType::AROUND, 0);
      } else {
        spacing.y = Spacing(SpacingType::BETWEEN, 0);
      }
    } else {
      spacing.y = SpacingMake([spacingY.val floatValue]);
    }
    value = [DEValue valueWithSpacingVec2:spacing];
  } else if (!required) {
    value = [DEValue valueWithSpacingVec2:SpacingVec2Make(0, 0)];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"metadata.layout.spacing*"];
  }

  return value;
};

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutPaddingValueBlock)
{
  // If a layer comes from Figma and has padding, that padding is ignored in Figma when
  // there are no sublayers. We will expand the layer to fit the padding, so if the layer
  // is smaller than the sum of the padding, the padding can make us grow. So we must
  // ignore padding when coming from Figma if there are no sublayers.
  if (source == DESemaphoreSourceFigma && deSemaphoreLayerLayoutEnabled(layer) &&
      deSemaphoreSublayerCount(layer) == 0) {
    return [DEValue valueWithFloatVec4:diamond::engine::FloatVec4Zero];
  }
  return deSemaphoreValueForLayoutVec4(layer.metadata.layout.padding, @"metadata.layout.padding", required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutAlignItemsValueBlock)
{
  CGFloat horizontalAlign = 0;
  CGFloat verticalAlign = 0;

  NSString *keyPath = @"metadata.layout.alignmentX";
  NSString *alignItems = layer.metadata.layout.alignmentX;
  if (alignItems) {
    if (deSemaphoreLayoutAlignItemsValid(alignItems)) {
      horizontalAlign = deSemaphoreLayoutAlignItemsRead(alignItems);
    } else if (outError) {
      *outError = [NSError semaphoreErrorInvalidValue:alignItems forLayerKeyPath:keyPath];
    }
  } else if (required && outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
  }

  keyPath = @"metadata.layout.alignmentY";
  alignItems = layer.metadata.layout.alignmentY;

  if (alignItems != nil) {
    if (deSemaphoreLayoutAlignItemsValid(alignItems)) {
      verticalAlign = deSemaphoreLayoutAlignItemsRead(alignItems);
    } else if (outError) {
      *outError = [NSError semaphoreErrorInvalidValue:alignItems forLayerKeyPath:keyPath];
    }
  } else if (required && outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
  }

  return [DEValue valueWithFloatVec2:(DEFloatVec2) {horizontalAlign, verticalAlign}];
};

deDefinePortValueBlockFunction(deSemaphoreLayoutCapHeightBaselineValueBlock)
{
  __block BOOL capHeightBaselineEnabled = NO;

  if (auto *const group = DESafeCastToClass(layer, DESemaphoreGroupLayer)) {
    __block NSUInteger textSublayerCount = 0;
    __block NSUInteger textSublayerWithLayerVerticalTrimCount = 0;
    [group.layers forEachWithLayerFunc:^(DESemaphoreLayer *sublayer) {
      if (auto *const textLayer = DESafeCastToClass(sublayer, DESemaphoreTextLayer)) {
        textSublayerCount++;
        if (deSemaphoreCapHeightLeadingTrimFromTextLayer(textLayer)) {
          capHeightBaselineEnabled = YES;
          textSublayerWithLayerVerticalTrimCount++;
        }
      }
    }];
    if (textSublayerWithLayerVerticalTrimCount > 1 && textSublayerCount != textSublayerWithLayerVerticalTrimCount) {
      DESemaphoreAddWarning([NSError semaphoreWarningForGroupHasTextWithDifferentVerticalTrim]);
    }
  }

  return [DEValue valueWithBool:capHeightBaselineEnabled];
};

deDefinePortValueBlockFunction(deSemaphoreLayoutStackValueBlock)
{
  const diamond::engine::SublayerStacking stacking = deSemaphoreLayerSublayerStacking(layer, source, outError);

  return [DEValue valueWithInteger:static_cast<DEInteger>(stacking)];
};

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutDirectionValueBlock)
{
  NSString *keyPath = @"metadata.layout.direction";
  NSString *direction = layer.metadata.layout.direction;

  FlexDirection result = FlexDirection::COLUMN;

  if (direction != nil) {
    if (deSemaphoreLayoutDirectionValid(direction)) {
      result = deSemaphoreLayoutDirectionRead(direction);
    } else if (outError) {
      *outError = [NSError semaphoreErrorInvalidValue:direction forLayerKeyPath:keyPath];
    }
  } else if (required && outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
  }

  return [DEValue valueWithInteger:(DEInteger)result];
};

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutMarginValueBlock)
{
  // Margin only applies when you are in layout, but Sketch will keep sending what
  // was set if a layer was in layout at some point, so only read if in layout.
  if (state.inLayout) {
    return deSemaphoreValueForLayoutVec4(layer.metadata.layout.margin, @"metadata.layout.margin", required, outError);
  } else {
    return [DEValue valueWithFloatVec4: {0, 0, 0, 0}];
  }
};

deDefinePortValueBlockFunction(deSemaphoreSetPortLayoutAbsolutePositionValueBlock)
{
  NSString *keyPath = @"layout.position";
  NSString *position = layer.layout.position;

  BOOL result = NO;

  if (position != nil) {
    if (deSemaphoreLayoutPositionValid(position)) {
      result = deSemaphoreLayoutPositionRead(position);
    } else if (outError) {
      *outError = [NSError semaphoreErrorInvalidValue:position forLayerKeyPath:keyPath];
    }
  } else if (required && outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
  }

  return [DEValue valueWithBool:result];
};

deDefinePortValueBlockFunction(deSemaphoreSetPortScreenStartState)
{
  // We do not have constants for this as these are not built in code, but screens use
  // this port with an enum that has 0:Dismissed and 1:Presented, so we will set to 1.
  return [DEValue valueWithInteger:1];
};

#pragma mark - Image

deDefinePortValueBlockFunction(deSemaphoreImageValueBlock)
{
  DEValue *value = nil;
  DEIdentifier imageIdentifier = [(NSNumber *)extra deIdentifierValue];
  if (imageIdentifier != DEIdentifierInvalid || !required) {
    value = [DEValue valueWithImage:imageIdentifier];
  } else if (outError) {
    *outError = [NSError semaphoreErrorImageUploadToEngineFailed];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreContentModeValueBlock)
{
  NSString *keyPath = @"fill.behavior";
  NSString *fillBehavior = layer.fill.behavior;

  diamond::engine::ContentMode result = diamond::engine::ContentMode::RESIZE_ASPECT_FILL;
  if (fillBehavior != nil) {
    result = deSemaphoreFillContentModeRead(fillBehavior);
  } else if (required && outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
  }
  return [DEValue valueWithInteger:(DEInteger)result];
};

#pragma mark - Shape

DEValue *deSemaphoreUnstructuredPathValueForLayerData(DESemaphoreShapeLayer *layer,
                                                      BOOL required,
                                                      NSError *_Nullable *_Nullable outError)
{
  NSError *frameError = nil;
  CGRect frame = [layer.frame toCGRect];
  if (frameError) {
    if (required) {
      return nil;
    }
    if (outError) {
      *outError = frameError;
    }
    return nil;
  }

  DEValue *result = nil;
  diamond::engine::PathBuilder builder;
  DEValue *value = [DEValue valueWithUnstructured:[layer toDict]];

  // NOTE: x and y are [0-1] within the frame anchored in the upper left.
  diamond::engine::FloatVec4 computedFrame = {
    .x = frame.origin.x, .y = frame.origin.y, .z = frame.size.width, .w = frame.size.height};
  const auto uu = value.wireValue.asUnstructuredRefOrCopy();
  diamond::engine::Path path = builder.build(uu.unstructured, 1, computedFrame);

  NSError *err = nil;

  switch (builder.error()) {
    case diamond::engine::PathBuilderError::NoError:
      break;
    case diamond::engine::PathBuilderError::UnstructuredNotAMap:
    case diamond::engine::PathBuilderError::MissingPathKey:
      err = [NSError semaphoreErrorMissingLayerKeyPath:@"path"];
      break;
    case diamond::engine::PathBuilderError::PathKeyNotAnArray:
      err = [NSError semaphoreErrorMissingLayerKeyPath:@"path.instruction"];
      break;
    case diamond::engine::PathBuilderError::InstructionError:
      err = [NSError semaphoreErrorInvalidValue:[NSString stringWithUTF8String:builder.errorData().c_str()]
                                forLayerKeyPath:@"path.instruction.type"];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::PathBuilderError, builder.error());
      break;
  }

  if (err) {
    if (required && outError) {
      *outError = err;
    }
  } else {
    DEPathModel *pathModel = [DEPathModel modelWithEnginePath:path];
    result = [DEValue valueWithPath:pathModel];
  }

  return result;
}

deDefinePortValueBlockFunction(deSemaphoreShapeValueBlock)
{
  return deSemaphoreUnstructuredPathValueForLayerData(
    DESafeCastToClass(layer, DESemaphoreShapeLayer), required, outError);
};

deDefinePortValueBlockFunction(deSemaphoreStrokeWidthValueBlock)
{
  NSString *keyPath = @"border.thickness";
  CGFloat width = layer.border.thickness;

  DEValue *value = nil;
  if (width > 0) {
    value = [DEValue valueWithFloat:width];
  } else if (!required) {
    value = [DEValue valueWithFloat:0];
  } else if (outError) {
    *outError = [NSError semaphoreErrorInvalidValue:[@(layer.border.thickness) stringValue] forLayerKeyPath:keyPath];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreBorderPositionValueBlock)
{
  NSString *keyPath = @"border.position";
  NSString *position = layer.border.position;

  DEValue *value = nil;
  if ([position isEqualToString:@"inside"]) {
    value = [DEValue valueWithInteger:(DEInteger)diamond::engine::BorderPosition::Inside];
  } else if ([position isEqualToString:@"outside"]) {
    value = [DEValue valueWithInteger:(DEInteger)diamond::engine::BorderPosition::Outside];
  } else if ([position isEqualToString:@"center"] || !required) {
    value = [DEValue valueWithInteger:(DEInteger)diamond::engine::BorderPosition::Center];
  } else if (outError) {
    if (position == nil) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:keyPath];
    } else {
      *outError = [NSError semaphoreErrorInvalidValue:position forLayerKeyPath:keyPath];
    }
  }
  return value;
};

#pragma mark - Rounded Rect

deDefinePortValueBlockFunction(deSemaphoreSetPortCornerRadiusBlock)
{
  DEValue *value = nil;
  DESemaphoreRectangleLayer *rectLayer = DESafeCastToClass(layer, DESemaphoreRectangleLayer);
  DESemaphoreGroupLayer *groupLayer = DESafeCastToClass(layer, DESemaphoreGroupLayer);
  DESemaphoreArtboardLayer *artboardLayer = DESafeCastToClass(layer, DESemaphoreArtboardLayer);

  if (NSArray<NullableFloat *> *cornerRadiiArray =
      rectLayer.cornerRadii ?: groupLayer.cornerRadii ?: artboardLayer.cornerRadii) {
    if (cornerRadiiArray.count == 4) {
      // We need to flip the last components because Sketch stores the corner radius in different order.
      value = [DEValue valueWithFloatVec4:DEFloatVec4 {
                                            [cornerRadiiArray[0].val floatValue], // TOP LEFT
                                            [cornerRadiiArray[1].val floatValue], // TOP RIGHT
                                            [cornerRadiiArray[3].val floatValue], // BOTTOM LEFT
                                            [cornerRadiiArray[2].val floatValue], // BOTTOM RIGHT
                                          }];
    } else if (cornerRadiiArray.count == 1) {
      float cr = [cornerRadiiArray[0].val floatValue];
      value = [DEValue valueWithFloatVec4:DEFloatVec4 {cr, cr, cr, cr}];
    } else if (outError) {
      *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"cornerRadii"];
    }
  } else if (NullableFloat *cornerRadius =
             rectLayer.cornerRadius ?: groupLayer.cornerRadius ?: artboardLayer.cornerRadius) { // fallback
    float cr = [cornerRadius.val floatValue];
    value = [DEValue valueWithFloatVec4:DEFloatVec4 {cr, cr, cr, cr}];
  } else if (!required) {
    value = [DEValue valueWithWireValue:diamond::engine::LayerDefaults::RADIUS];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"cornerRadii"];
  }
  return value;
};

deDefinePortValueBlockFunction(deSemaphoreSetPortCornerSmoothingBlock)
{
  DEValue *value = nil;
  DESemaphoreRectangleLayer *rectLayer = DESafeCastToClass(layer, DESemaphoreRectangleLayer);
  DESemaphoreGroupLayer *groupLayer = DESafeCastToClass(layer, DESemaphoreGroupLayer);
  DESemaphoreArtboardLayer *artboardLayer = DESafeCastToClass(layer, DESemaphoreArtboardLayer);

  if (NullableFloat *const cornerSmoothing =
      rectLayer.cornerSmoothing ?: groupLayer.cornerSmoothing ?: artboardLayer.cornerSmoothing) {
    value = [DEValue valueWithBool:[cornerSmoothing.val doubleValue] != 0];
  } else if (!required) {
    value = [DEValue valueWithWireValue:diamond::engine::LayerDefaults::SMOOTH_CORNERS];
  } else if (outError) {
    *outError = [NSError semaphoreErrorMissingLayerKeyPath:@"cornerSmoothing"];
  }
  return value;
};

#pragma mark -

BOOL deSemaphoreSetLayerPortValues(DESemaphoreLayer *semLayer,
                                   DEPatchInstance *layer,
                                   DESemaphoreReaderState *state,
                                   DESemaphoreSource source,
                                   NSError *_Nullable *_Nonnull outError,
                                   std::vector<DESemaphoreSetPortConfig> setPortConfigs)
{
  for (auto setPortConfig : setPortConfigs) {
    NSError *setterError = nil;

    DEIdentifier portTag = DEIdentifierInvalid;
    DESemaphorePortValueBlock valueBlock = NULL;

    switch (setPortConfig.port) {
      case DESemaphoreSetPortEnable:
        portTag = DELayerPortTag::Enable;
        valueBlock = deSemaphoreEnableValueBlock;
        break;

      case DESemaphoreSetPortAnchor:
        portTag = DELayerPortTag::Anchor;
        valueBlock = deSemaphoreAnchorValueBlock;
        break;

      case DESemaphoreSetPortBackgroundColor:
        portTag = DELayerPortTag::BackgroundColor;
        valueBlock = deSemaphoreBackgroundColorValueBlock;
        break;

      case DESemaphoreSetPortForegroundColor:
        portTag = DELayerPortTag::ForegroundColor;
        valueBlock = deSemaphoreForegroundColorValueBlock;
        break;

      case DESemaphoreSetPortFontName:
        portTag = DELayerPortTag::FontName;
        valueBlock = deSemaphoreFontNameValueBlock;
        break;

      case DESemaphoreSetPortFontSize:
        portTag = DELayerPortTag::FontSize;
        valueBlock = deSemaphoreFontSizeValueBlock;
        break;

      case DESemaphoreSetPortFontLineHeight:
        portTag = DELayerPortTag::LineHeight;
        valueBlock = deSemaphoreFontLineHeightValueBlock;
        break;

      case DESemaphoreSetPortFontCharacterSpacing:
        portTag = DELayerPortTag::CharacterSpacing;
        valueBlock = deSemaphoreFontCharacterSpacingValueBlock;
        break;

      case DESemaphoreSetPortFontParagraphSpacing:
        portTag = DELayerPortTag::ParagraphSpacing;
        valueBlock = deSemaphoreFontParagraphSpacingValueBlock;
        break;

      case DESemaphoreSetPortTextHorizontalAlignment:
        portTag = DELayerPortTag::TextAlignment;
        valueBlock = deSemaphoreHorizontalTextAlignmentValueBlock;
        break;

      case DESemaphoreSetPortTextVerticalAlignment:
        portTag = DELayerPortTag::VerticalAlignment;
        valueBlock = deSemaphoreVerticalTextAlignmentValueBlock;
        break;

      case DESemaphoreSetPortTextAttributes:
        portTag = DELayerPortTag::TextAttributes;
        valueBlock = deSemaphoreTextAttributesValueBlock;
        break;

      case DESemaphoreSetPortImage:
        portTag = DELayerPortTag::Image;
        valueBlock = deSemaphoreImageValueBlock;
        break;

      case DESemaphoreSetPortContentMode:
        portTag = DELayerPortTag::ContentMode;
        valueBlock = deSemaphoreContentModeValueBlock;
        break;

      case DESemaphoreSetPortOpacity:
        portTag = DELayerPortTag::Opacity;
        valueBlock = deSemaphoreOpacityValueBlock;
        break;

      case DESemaphoreSetPortBlendMode:
        portTag = DELayerPortTag::BlendMode;
        valueBlock = deSemaphoreBlendModeValueBlock;
        break;

      case DESemaphoreSetPortPosition:
        portTag = DELayerPortTag::Position;
        valueBlock = deSemaphorePositionValueBlock;
        break;

      case DESemaphoreSetPortRotation:
        valueBlock = deSemaphoreRotationValueBlock;
        portTag = DELayerPortTag::Rotation;
        break;

      case DESemaphoreSetPortSize:
        portTag = DELayerPortTag::Size;
        valueBlock = deSemaphoreSizeValueBlock;
        break;

      case DESemaphoreSetPortMasksToBounds:
        portTag = DELayerPortTag::MasksToBounds;
        valueBlock = deSemaphoreMasksToBoundsValueBlock;
        break;

      case DESemaphoreSetPortText:
        portTag = DELayerPortTag::Text;
        valueBlock = deSemaphoreTextValueBlock;
        break;

      case DESemaphoreSetPortGradientType:
        portTag = DELayerPortTag::GradientType;
        valueBlock = deSemaphoreSetPortGradientTypeBlock;
        break;

      case DESemaphoreSetPortGradientStartColor:
        portTag = DELayerPortTag::Color1;
        valueBlock = deSemaphoreSetPortGradientStartColorBlock;
        break;

      case DESemaphoreSetPortGradientEndColor:
        portTag = DELayerPortTag::Color2;
        valueBlock = deSemaphoreSetPortGradientEndColorBlock;
        break;

      case DESemaphoreSetPortGradientStartPosition:
        portTag = DELayerPortTag::StartPosition;
        valueBlock = deSemaphoreSetPortGradientStartPositionBlock;
        break;

      case DESemaphoreSetPortGradientEndPosition:
        portTag = DELayerPortTag::EndPosition;
        valueBlock = deSemaphoreSetPortGradientEndPositionBlock;
        break;

      case DESemaphoreSetPortShape:
        portTag = DELayerPortTag::Shape;
        valueBlock = deSemaphoreShapeValueBlock;
        break;

      case DESemaphoreSetPortCornerRadius:
        portTag = DELayerPortTag::Radius;
        valueBlock = deSemaphoreSetPortCornerRadiusBlock;
        break;

      case DESemaphoreSetPortCornerSmoothing:
        portTag = DELayerPortTag::SmoothCorners;
        valueBlock = deSemaphoreSetPortCornerSmoothingBlock;
        break;

        // Border

      case DESemaphoreSetPortStrokeColor:
        portTag = DELayerPortTag::StrokeColor;
        valueBlock = deSemaphoreStrokeColorValueBlock;
        break;

      case DESemaphoreSetPortStrokeWidth:
        portTag = DELayerPortTag::StrokeWidth;
        valueBlock = deSemaphoreStrokeWidthValueBlock;
        break;

      case DESemaphoreSetPortBorderPosition:
        portTag = DELayerPortTag::BorderPosition;
        valueBlock = deSemaphoreBorderPositionValueBlock;
        break;

        // Shadow

      case DESemaphoreSetPortShadowColor:
        portTag = DELayerPortTag::ShadowColor;
        valueBlock = deSemaphoreSetPortShadowColorValueBlock;
        break;

      case DESemaphoreSetPortShadowOffset:
        portTag = DELayerPortTag::ShadowOffset;
        valueBlock = deSemaphoreSetPortShadowOffsetValueBlock;
        break;

      case DESemaphoreSetPortShadowRadius:
        portTag = DELayerPortTag::ShadowRadius;
        valueBlock = deSemaphoreSetPortShadowRadiusValueBlock;
        break;

      case DESemaphoreSetPortShadowOpacity:
        portTag = DELayerPortTag::ShadowOpacity;
        valueBlock = deSemaphoreSetPortShadowOpacityValueBlock;
        break;

        // Layout Container

      case DESemaphoreSetPortLayoutEnabled:
        portTag = DELayerPortTag::FlexLayoutEnabled;
        valueBlock = deSemaphoreSetPortLayoutEnabledValueBlock;
        break;

      case DESemaphoreSetPortLayoutSpacing:
        portTag = DELayerPortTag::FlexSpacing;
        valueBlock = deSemaphoreSetPortLayoutSpacingValueBlock;
        break;

      case DESemaphoreSetPortLayoutPadding:
        portTag = DELayerPortTag::FlexPadding;
        valueBlock = deSemaphoreSetPortLayoutPaddingValueBlock;
        break;

      case DESemaphoreSetPortLayoutFlexDirection:
        portTag = DELayerPortTag::FlexDirection;
        valueBlock = deSemaphoreSetPortLayoutDirectionValueBlock;
        break;

      case DESemaphoreSetPortLayoutAlignItems:
        portTag = DELayerPortTag::FlexAlignItems;
        valueBlock = deSemaphoreSetPortLayoutAlignItemsValueBlock;
        break;

      case DESemaphoreSetPortLayoutCapHeightBaseline:
        portTag = DELayerPortTag::LayoutWithCapHeightBaseline;
        valueBlock = deSemaphoreLayoutCapHeightBaselineValueBlock;
        break;

      case DESemaphoreSetPortLayoutStack:
        portTag = DELayerPortTag::SublayerStacking;
        valueBlock = deSemaphoreLayoutStackValueBlock;
        break;

        // Layout Child

      case DESemaphoreSetPortLayoutMargin:
        portTag = DELayerPortTag::FlexMargin;
        valueBlock = deSemaphoreSetPortLayoutMarginValueBlock;
        break;

      case DESemaphoreSetPortLayoutAbsolutePosition:
        portTag = DELayerPortTag::PositionType;
        valueBlock = deSemaphoreSetPortLayoutAbsolutePositionValueBlock;
        break;

        // Screen

      case DESemaphoreSetPortScreenStartState:
        portTag = DEScreenPortTagStartState;
        valueBlock = deSemaphoreSetPortScreenStartState;
        break;

        // Macros

      case DESemaphoreSetPortMacroBorder: {
        // Ignore if no border information in layer.
        if (semLayer.border == nil) {
          break;
        }

        if (!deSemaphoreSetLayerPortValues(
              semLayer,
              layer,
              state,
              source,
              outError,
              {
                {DESemaphoreSetPortStrokeColor, setPortConfig.required, DESemaphoreSetPortContextBorder},
                {DESemaphoreSetPortStrokeWidth, setPortConfig.required, DESemaphoreSetPortContextBorder},
                {DESemaphoreSetPortBorderPosition, setPortConfig.required, DESemaphoreSetPortContextBorder},
              })) {
          return NO;
        }
        break;
      }

      case DESemaphoreSetPortMacroShadow: {
        NSArray<DESemaphoreShadow *> *shadows = semLayer.shadows;

        // Ignore if no shadow information in layer.
        if (shadows == nil) {
          break;
        }

        if (shadows.count > 1) {
          DESemaphoreAddWarning([NSError semaphoreWarningForMultipleShadowsOnLayerType:semLayer.className]);
        }

        if (!deSemaphoreSetLayerPortValues(semLayer,
                                           layer,
                                           state,
                                           source,
                                           outError,
                                           {
                                             {DESemaphoreSetPortShadowColor},
                                             {DESemaphoreSetPortShadowOpacity},
                                             {DESemaphoreSetPortShadowRadius},
                                             {DESemaphoreSetPortShadowOffset},
                                           })) {
          return NO;
        }
        break;
      }

      case DESemaphoreSetPortMacroLayoutContainer: {
        // Ignore if no layout information in layer.
        if (semLayer.layout == nil) {
          if (!deSemaphoreSetLayerPortValues(semLayer,
                                             layer,
                                             state,
                                             source,
                                             outError,
                                             {
                                               {DESemaphoreSetPortLayoutEnabled},
                                             })) {
            return NO;
          }
        } else {
          if (!deSemaphoreSetLayerPortValues(semLayer,
                                             layer,
                                             state,
                                             source,
                                             outError,
                                             {
                                               {DESemaphoreSetPortLayoutEnabled},
                                               {DESemaphoreSetPortLayoutSpacing},
                                               {DESemaphoreSetPortLayoutPadding},
                                               {DESemaphoreSetPortLayoutFlexDirection},
                                               {DESemaphoreSetPortLayoutAlignItems},
                                               {DESemaphoreSetPortLayoutCapHeightBaseline},
                                               {DESemaphoreSetPortLayoutStack},
                                             })) {
            return NO;
          }
        }
        break;
      }

      case DESemaphoreSetPortMacroLayoutChild: {
        // Ignore if no layout information in layer.
        if (semLayer.layout == nil) {
          break;
        }

        if (!deSemaphoreSetLayerPortValues(semLayer,
                                           layer,
                                           state,
                                           source,
                                           outError,
                                           {
                                             {DESemaphoreSetPortLayoutMargin},
                                             {DESemaphoreSetPortLayoutAbsolutePosition},
                                           })) {
          return NO;
        }
        break;
      }

      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DESemaphoreSetPort, setPortConfig.port);
        break;
    }

    // Some ports are macros that trigger other ports and will not specify a portTag for themselves, so skip.
    if (portTag == DEIdentifierInvalid) {
      continue;
    }

    deSemaphoreSetPortValue(portTag,
                            valueBlock,
                            (BOOL)setPortConfig.required,
                            source,
                            semLayer,
                            setPortConfig.context,
                            setPortConfig.extra,
                            layer,
                            state,
                            &setterError);

    // Only fail if an error and this setter is required.
    if (setterError && setPortConfig.required) {
      if (outError) {
        *outError = setterError;
      }
      return NO;
    }
  }

  return YES;
}

NSString *deSemaphoreReadImageIdentifier(NullableInt *rawValue, NSError *_Nullable *_Nonnull outError)
{
  NSString *imageIdentifier;
  if (rawValue.val != nil) {
    imageIdentifier = rawValue.val.stringValue;
  } else {
    // Anything else is an error
    if (outError) {
      *outError = [NSError semaphoreErrorImageInvalidIdentifier:rawValue];
    }
    return nil;
  }
  return imageIdentifier;
}

BOOL deSemaphoreLayerIsCircleImage(DESemaphoreEllipseLayer *layer)
{
  if (layer == nil || ![layer.fill.type isEqualToString:@"image"]) {
    return NO;
  }
  return abs(layer.frame.width - layer.frame.height) < FLT_EPSILON;
}
