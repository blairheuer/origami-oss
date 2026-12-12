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

#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRCALayerStorageProtocol.h>
#import <diamond/foundation/array.h>
#import <diamond/foundation/types.h>

@class DRCAEmitterLayer;
@class DRGradientLayer;
@class DRTextLayer;

using diamond::engine::Array;
using diamond::engine::Float;
using diamond::engine::FloatVec3;
using diamond::engine::FloatVec4;
using diamond::engine::GradientColor;

#pragma mark - Setters

// Setters all us to set layer properties from raw values, avoiding computing the native
// values whenever possible.

// Standard Color Setters

// Wraps defining the custom setter which takes in a FloatVec4 and the default setter
// which takes in a CGColorRef.
//
// setterName: Used to determine the setter name. Ex: BackgroundColor -> setBackgroundColor
// layerClass: The layer type this expects to set on. Ex: CAShapeLayer
//
#define _declareColorSetter(setterName, layerClass)                                                                    \
  void set##setterName(layerClass<DRCALayerStorageProtocol> *layer, const FloatVec4 &color);                           \
  void set##setterName(layerClass<DRCALayerStorageProtocol> *layer, CGColorRef color)

_declareColorSetter(BackgroundColor, CALayer);
_declareColorSetter(BorderColor, CALayer);
_declareColorSetter(FillColor, CAShapeLayer);
_declareColorSetter(ShadowColor, CALayer);
_declareColorSetter(StrokeColor, CAShapeLayer);
_declareColorSetter(TextColor, DRTextLayer);
_declareColorSetter(BackgroundTextColor, DRTextLayer);
_declareColorSetter(StrokeTextColor, DRTextLayer);

// Custom Color Setters

// Needs to be custom because we use the layer for caching, but are setting the property
// on a child cell layer.
void setCellColor(DRCAEmitterLayer<DRCALayerStorageProtocol> *layer, CAEmitterCell *cell, const FloatVec4 &color);

// Needs to be custom because it gets two colors in an array instead of just one.
void setGradientColors(DRGradientLayer<DRCALayerStorageProtocol> *layer, const GradientColor &gradient);

// Transform Setters

CATransform3D transformFromRenderLayerProperties(const FloatVec3 &rotation,
                                                 const FloatVec3 &scale,
                                                 const Float zPosition,
                                                 const CGFloat screenWidth,
                                                 const BOOL isInsideScene3DGroup = NO);

void setTransform(CALayer<DRCALayerStorageProtocol> *layer,
                  const FloatVec3 &rotation,
                  const FloatVec3 &scale,
                  const Float zPosition,
                  const CGFloat screenWidth,
                  const BOOL isInsideScene3DGroup = NO);

void setTransform(CALayer<DRCALayerStorageProtocol> *layer, const CATransform3D transform);

#pragma mark - State

// We store state in structs on an object attached to each layer, so we can keep track of
// the raw values that contribute to a property and compare them to determine if the
// value has changed and avoid computing and setting the more expensive property values.

typedef struct DRCALayerPropertyColorState {
  bool valid = false;
  FloatVec4 color = {0.0, 0.0, 0.0, 0.0};
} DRCALayerPropertyColorState;

typedef struct DRCALayerPropertyTransformState {
  bool valid = false;
  FloatVec3 rotation = {0.0, 0.0, 0.0};
  FloatVec3 scale = {1.0, 1.0, 1.0};
  Float zPosition = 0.0;
  CGFloat screenWidth = 0.0;
} DRCALayerPropertyTransformState;

// NOTE: We store the structs in an object instead of parent struct because we have to
// associate it with various layer classes, which would have to have logic to allocate
// and free the structs manually. With a little more overhead, this handles that for us.

@interface DRCALayerPropertyState : NSObject

@property (nonatomic, readonly, assign) DRCALayerPropertyColorState &backgroundColor;
@property (nonatomic, readonly, assign) DRCALayerPropertyColorState &borderColor;
@property (nonatomic, readonly, assign) DRCALayerPropertyColorState &shadowColor;

// These states are used based on the layer type, so if you add additional properties that
// store state using these, you must make sure that no other property for that layer type
// is also using it, or you will end up with unexpected results.
@property (nonatomic, readonly, assign) DRCALayerPropertyColorState &layerTypeSpecificColor1;
@property (nonatomic, readonly, assign) DRCALayerPropertyColorState &layerTypeSpecificColor2;

// Cached gradient colors for comparing against new gradient stops
@property (nonatomic, readonly, assign) std::vector<DRCALayerPropertyColorState> &gradientColors;

@property (nonatomic, readonly, assign) DRCALayerPropertyTransformState &transform;

@end
