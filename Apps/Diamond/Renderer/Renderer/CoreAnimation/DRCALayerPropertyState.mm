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

#import "DRCALayerPropertyState.h"

#import <cmath>

#import <Common/DPlatformDefines.h>
#import <Common/DRColor+MainColorSpace.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <RendererBase/DRGradientLayer.h>
#import <diamond/utils/math.h>

#import "DRCALayer.h"
#import "DRTextLayer.h"

#pragma mark - Helpers

using namespace diamond::math;

NS_INLINE CGFloat toRadians(diamond::engine::Float degrees)
{
  const CGFloat wcf = M_PI / 180.0;
  return wcf * degrees;
}

NS_INLINE DRColor *toDRColor(const FloatVec4 &color)
{
  return [DRColor colorWithMainColorSpaceRed:diamond::toCGFloat(color.x)
                                       green:diamond::toCGFloat(color.y)
                                        blue:diamond::toCGFloat(color.z)
                                       alpha:diamond::toCGFloat(color.w)];
}

NS_INLINE CGColorRef toCGColor(const FloatVec4 &color)
{
  return toDRColor(color).CGColor;
}

#pragma mark - Standard Color Setters

// Wraps implementing the custom setter which takes in a FloatVec4 and the default setter
// which takes in a CGColorRef. Inputs:
//
// setterName: Used to determine the setter name. Ex: BackgroundColor -> setBackgroundColor
// layerClass: The layer type this expects to set on. Ex: CAShapeLayer
// layerProperty: The property on the layer that will be set with result: Ex: backgroundColor
// stateProperty: The property on the state object that contains info about this property
// Ex: backgroundColor
//
#define _implementColorSetter(setterName, layerClass, layerProperty, stateProperty)                                    \
  void set##setterName(layerClass<DRCALayerStorageProtocol> *layer, const FloatVec4 &color)                            \
  {                                                                                                                    \
    DRCALayerPropertyColorState &state = layer.dr_propertyState.stateProperty;                                         \
    if (state.valid && state.color == color)                                                                           \
      return;                                                                                                          \
    state.valid = true;                                                                                                \
    state.color = color;                                                                                               \
    layer.layerProperty = toCGColor(color);                                                                            \
  }                                                                                                                    \
  void set##setterName(layerClass<DRCALayerStorageProtocol> *layer, CGColorRef color)                                  \
  {                                                                                                                    \
    DRCALayerPropertyColorState &state = layer.dr_propertyState.stateProperty;                                         \
    state.valid = false;                                                                                               \
    layer.layerProperty = color;                                                                                       \
  }

// Just like the method above, but some classes like TextColor requiere DRColor instead of CGColor.
// This cannot be casted because CGColor is not a Toll-Free Bridged type to NSColor neither UIColor.
// https://developer.apple.com/library/content/documentation/CoreFoundation/Conceptual/CFDesignConcepts/Articles/tollFreeBridgedTypes.html

#define _implementDRColorSetter(setterName, layerClass, layerProperty, stateProperty)                                  \
  void set##setterName(layerClass<DRCALayerStorageProtocol> *layer, const FloatVec4 &color)                            \
  {                                                                                                                    \
    DRCALayerPropertyColorState &state = layer.dr_propertyState.stateProperty;                                         \
    if (state.valid && state.color == color)                                                                           \
      return;                                                                                                          \
    state.valid = true;                                                                                                \
    state.color = color;                                                                                               \
    layer.layerProperty = toDRColor(color);                                                                            \
  }                                                                                                                    \
  void set##setterName(layerClass<DRCALayerStorageProtocol> *layer, CGColorRef color)                                  \
  {                                                                                                                    \
    DRCALayerPropertyColorState &state = layer.dr_propertyState.stateProperty;                                         \
    state.valid = false;                                                                                               \
    layer.layerProperty = [DRColor colorWithCGColor:color];                                                            \
  }

_implementColorSetter(BackgroundColor, CALayer, backgroundColor, backgroundColor);
_implementColorSetter(BorderColor, CALayer, borderColor, borderColor);
_implementColorSetter(FillColor, CAShapeLayer, fillColor, layerTypeSpecificColor1);
_implementColorSetter(ShadowColor, CALayer, shadowColor, shadowColor);
_implementColorSetter(StrokeColor, CAShapeLayer, strokeColor, layerTypeSpecificColor2);
_implementDRColorSetter(TextColor, DRTextLayer, color, layerTypeSpecificColor1);
_implementDRColorSetter(BackgroundTextColor, DRTextLayer, bgColor, layerTypeSpecificColor2);
_implementDRColorSetter(StrokeTextColor, DRTextLayer, strokeColor, borderColor);

#pragma mark - Custom Color Setters

void setCellColor(DRCAEmitterLayer<DRCALayerStorageProtocol> *layer, CAEmitterCell *cell, const FloatVec4 &color)
{
  // Grab current state
  DRCALayerPropertyColorState &state = layer.dr_propertyState.layerTypeSpecificColor1;

  // Bail if no change needed
  if (state.valid && state.color == color) {
    return;
  }

  // Update state
  state.valid = true;
  state.color = color;

  // Update layer
  cell.color = toCGColor(color);
}

void setGradientColors(DRGradientLayer<DRCALayerStorageProtocol> *layer, const GradientColor &gradient)
{
  const auto &stops = gradient.gradientStops;
  // Grab current gradient state
  std::vector<DRCALayerPropertyColorState> &colorStates = layer.dr_propertyState.gradientColors;

  // Check if any colors changed
  bool needsUpdate = false;
  if (colorStates.size() != stops.size()) {
    // If the number of gradient colors have changed, we need to update
    needsUpdate = true;
  } else {
    for (size_t i = 0; i < stops.size(); ++i) {
      const auto &state = colorStates[i];
      if (!state.valid || state.color != stops[i].color) {
        needsUpdate = true;
        break;
      }
    }
  }

  if (!needsUpdate) {
    return;
  }

  // Update cached states
  colorStates.resize(stops.size());
  for (size_t i = 0; i < stops.size(); ++i) {
    colorStates[i].valid = true;
    colorStates[i].color = stops[i].color;
  }

  // Update layer with new colors
  NSArray *layerColors =
    diamond::NSArrayWriter(stops, [](const auto &stop) { return (__bridge id)toCGColor(stop.color); });
  layer.colors = layerColors;
}

#pragma mark - Transform Setters

// Transform

CATransform3D transformFromRenderLayerProperties(const FloatVec3 &rotation,
                                                 const FloatVec3 &scale,
                                                 const Float zPosition,
                                                 const CGFloat screenWidth,
                                                 const BOOL isInsideScene3DGroup)
{
  // Apply transform to layer
  CATransform3D transform = CATransform3DIdentity;

  // Z rotation shouldn't enable perspective - just X and Y
  // Changing Z position should also opt in to perspective
  // BUT: Skip own perspective if inside a 3D Scene Group (parent provides it via sublayerTransform)
  BOOL shouldEnablePerspective = !isInsideScene3DGroup && (rotation.x != 0 || rotation.y != 0 || zPosition != 0);

  // Perspective
  if (shouldEnablePerspective) {
    transform.m34 = -1.0 / screenWidth;
  } else {
    // Reset back to no perspective
    transform.m34 = 0;
  }

  // Rotation
  if (fabs(rotation.x) > __DBL_EPSILON__) {
    transform = CATransform3DRotate(transform, toRadians(rotation.x), 1, 0, 0);
  }
  if (fabs(rotation.y) > __DBL_EPSILON__) {
    transform = CATransform3DRotate(transform, toRadians(rotation.y), 0, 1, 0);
  }
  if (fabs(rotation.z) > __DBL_EPSILON__) {
    transform = CATransform3DRotate(transform, toRadians(rotation.z), 0, 0, 1);
  }

  // Scale (apply as long as our scale is not 1)
  if (!FloatsEqual(scale.x, 1.0) || !FloatsEqual(scale.y, 1.0) || !FloatsEqual(scale.z, 1.0)) {
    transform = CATransform3DScale(
      transform, diamond::toCGFloat(scale.x), diamond::toCGFloat(scale.y), diamond::toCGFloat(scale.z));
  }

  // Z-Position
  // Skip transform translation when inside a 3D Scene Group - layer.zPosition is set separately
  // and works with the parent's sublayerTransform. Adding both causes doubling.
  if (!isInsideScene3DGroup && !FloatIsZero(fabs(zPosition))) {
    // Translate by Z so Z-Position scales the layer properly (3D perspective)
    transform = CATransform3DTranslate(transform, 0, 0, zPosition);
  }

  return transform;
}

void setTransform(CALayer<DRCALayerStorageProtocol> *layer,
                  const FloatVec3 &rotation,
                  const FloatVec3 &scale,
                  const Float zPosition,
                  const CGFloat screenWidth,
                  const BOOL isInsideScene3DGroup)
{
  // Grab current state.
  DRCALayerPropertyTransformState &state = layer.dr_propertyState.transform;

  // Bail if no change needed.
  if (state.valid && state.scale == scale && FloatsEqual(state.zPosition, zPosition) &&
      FloatsEqual(state.screenWidth, screenWidth) && state.rotation == rotation) {
    return;
  }

  // Update state.
  state.valid = true;
  state.rotation = rotation;
  state.scale = scale;
  state.zPosition = zPosition;
  state.screenWidth = screenWidth;

  layer.transform = transformFromRenderLayerProperties(rotation, scale, zPosition, screenWidth, isInsideScene3DGroup);
}

void setTransform(CALayer<DRCALayerStorageProtocol> *layer, const CATransform3D transform)
{
  if (layer.dr_propertyState) {
    // Grab current state.
    DRCALayerPropertyTransformState &state = layer.dr_propertyState.transform;

    // Invalidate state.
    state.valid = false;

    // Update layer.
    layer.transform = transform;
  }
}

#pragma mark - State Object

@implementation DRCALayerPropertyState

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _backgroundColor = {};
  _borderColor = {};
  _shadowColor = {};

  _layerTypeSpecificColor1 = {};
  _layerTypeSpecificColor2 = {};

  _gradientColors = {};

  _transform = {};

  return self;
}

@end
