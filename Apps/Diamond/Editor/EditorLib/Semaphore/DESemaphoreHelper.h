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

#import <vector>

#import <Foundation/Foundation.h>

#import <EditorLib/DESemaphoreSource.h>
#import <Model/DEIdentifier.h>
#import <diamond/foundation/render_layer_enums_generated.h>

@class DEPatchInstance;
@class DESemaphoreEllipseLayer;
@class DESemaphoreLayer;
@class DESemaphoreReaderState;
@class DESemaphoreShapeLayer;
@class DEValue;
@class NullableInt;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Simple Helpers

/// Returns whether layout is enabled on the layer.
BOOL deSemaphoreLayerLayoutEnabled(DESemaphoreLayer *const layer);

CGFloat deSemaphoreBlurRadiusFromFigmaRadius(CGFloat radius);

/// Returns the sublayer stacking for the given layer.
diamond::engine::SublayerStacking deSemaphoreLayerSublayerStacking(DESemaphoreLayer *const layer,
                                                                   const DESemaphoreSource source,
                                                                   NSError *_Nullable *_Nullable outError = nil);

#pragma mark -

NSString *const kDESemaphoreReaderErrorDomain = @"com.facebook.origami.semaphoreReader";

typedef NS_ENUM(NSUInteger, DESemaphoreSetPort) {
  DESemaphoreSetPortEnable,
  DESemaphoreSetPortAnchor,
  DESemaphoreSetPortBackgroundColor,
  DESemaphoreSetPortForegroundColor,
  DESemaphoreSetPortFontName,
  DESemaphoreSetPortFontSize,
  DESemaphoreSetPortFontLineHeight,
  DESemaphoreSetPortFontCharacterSpacing,
  DESemaphoreSetPortFontParagraphSpacing,
  DESemaphoreSetPortTextHorizontalAlignment,
  DESemaphoreSetPortTextVerticalAlignment,
  DESemaphoreSetPortTextAttributes,
  DESemaphoreSetPortImage,
  DESemaphoreSetPortContentMode,
  DESemaphoreSetPortOpacity,
  DESemaphoreSetPortBlendMode,
  DESemaphoreSetPortPosition,
  DESemaphoreSetPortRotation,
  DESemaphoreSetPortSize,
  DESemaphoreSetPortMasksToBounds,
  DESemaphoreSetPortText,
  DESemaphoreSetPortGradientType,
  DESemaphoreSetPortGradientStartColor,
  DESemaphoreSetPortGradientEndColor,
  DESemaphoreSetPortGradientStartPosition,
  DESemaphoreSetPortGradientEndPosition,
  DESemaphoreSetPortShape,
  DESemaphoreSetPortStrokeColor,
  DESemaphoreSetPortStrokeWidth,
  DESemaphoreSetPortBorderPosition,
  DESemaphoreSetPortCornerRadius,
  DESemaphoreSetPortCornerSmoothing,

  // Shadow
  DESemaphoreSetPortShadowColor,
  DESemaphoreSetPortShadowOpacity,
  DESemaphoreSetPortShadowOffset,
  DESemaphoreSetPortShadowRadius,

  // Layout Container
  DESemaphoreSetPortLayoutEnabled,
  DESemaphoreSetPortLayoutSpacing,
  DESemaphoreSetPortLayoutPadding,
  DESemaphoreSetPortLayoutFlexDirection,
  DESemaphoreSetPortLayoutAlignItems,
  DESemaphoreSetPortLayoutCapHeightBaseline,
  DESemaphoreSetPortLayoutStack,

  // Layout Child
  DESemaphoreSetPortLayoutMargin,
  DESemaphoreSetPortLayoutAbsolutePosition,

  // Screen
  DESemaphoreSetPortScreenStartState,

  // Macros imply multiple ports
  DESemaphoreSetPortMacroBorder,
  DESemaphoreSetPortMacroShadow,
  DESemaphoreSetPortMacroLayoutContainer,
  DESemaphoreSetPortMacroLayoutChild,
};

typedef NS_ENUM(NSUInteger, DESemaphoreSetPortContext) {
  DESemaphoreSetPortContextNone = 0,
  DESemaphoreSetPortContextText,
  DESemaphoreSetPortContextBorder,
  DESemaphoreSetPortContextArtboard,
};

typedef NS_ENUM(BOOL, DESemaphoreSet) {
  DESemaphoreSetOptional = NO,
  DESemaphoreSetRequired = YES,
};

typedef NS_ENUM(DEIdentifier, DELayerEffectPortTag) {
  DELayerEffectInputPort = 39,
  DELayerEffectOutput = 1200,
  DEBlurEffectRadiusPort = 1103,
  DEVariableBlurEffectMaskImagePort = 1110,
  DEVariableBlurEffectNormalizeTransparentEdgesPort = 1113,
  DEVariableBlurEffectDitherPort = 1114,
};

struct DESemaphoreSetPortConfig {
  DESemaphoreSetPort port = DESemaphoreSetPortEnable;
  DESemaphoreSet required = DESemaphoreSetOptional;
  DESemaphoreSetPortContext context = DESemaphoreSetPortContextNone;
  id extra = nil; // something specific to the given context
};

BOOL deSemaphoreSetLayerPortValues(DESemaphoreLayer *semLayer,
                                   DEPatchInstance *layer,
                                   DESemaphoreReaderState *state,
                                   DESemaphoreSource source,
                                   NSError *_Nullable *_Nonnull error,
                                   std::vector<DESemaphoreSetPortConfig> portSetters);

NSString *deSemaphoreReadImageIdentifier(NullableInt *rawValue, NSError *_Nullable *_Nonnull error);

BOOL deSemaphoreLayerIsCircleImage(DESemaphoreEllipseLayer *layer);

/// Returns the path value in the layer data.
DEValue *deSemaphoreUnstructuredPathValueForLayerData(DESemaphoreShapeLayer *layer,
                                                      BOOL required = NO,
                                                      NSError *_Nullable *_Nullable outError = nil);

NS_ASSUME_NONNULL_END
