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

#import "DRCARenderLayerHostPlan.h"

#import <diamond/foundation/render_layer.h>
#import <diamond/utils/math.h>

using diamond::engine::RenderLayer;
using diamond::engine::RenderLayerType;

namespace {
bool renderLayerSupportsAdvancedBorder(const RenderLayer &renderLayer)
{
  switch (renderLayer.type) {
    case RenderLayerType::SCENE_GROUP:
    case RenderLayerType::DEFAULT:
    case RenderLayerType::SHAPE:
    case RenderLayerType::IMAGE:
    case RenderLayerType::STANDARD_SHAPE:
    case RenderLayerType::VIDEO:
    default:
      return true;

    case RenderLayerType::TEXT:
    case RenderLayerType::MODEL:
    case RenderLayerType::PARTICLE:
    case RenderLayerType::GRADIENT:
    case RenderLayerType::COLOR_FILL:
    case RenderLayerType::PRIVATE_BLUR:
    case RenderLayerType::PRIVATE_REFLECTIVE_LAYER:
    case RenderLayerType::PRIVATE_REFLECTIVE_CONTAINER:
    case RenderLayerType::PRIVATE_REFLECTIVE_ELEMENT:
    case RenderLayerType::CLONE_LAYER:
    case RenderLayerType::EMBODIMENT_LAYER:
    case RenderLayerType::HLS:
    case RenderLayerType::KEYFRAMES1:
    case RenderLayerType::KEYFRAMES:
    case RenderLayerType::ILLUSTRATION:
    case RenderLayerType::STATIC_MAP:
    case RenderLayerType::MAP_VIEW:
    case RenderLayerType::LOTTIE:
    case RenderLayerType::SHADER:
    case RenderLayerType::VIEW_3D:
    case RenderLayerType::MODEL_3D:
    case RenderLayerType::GROUP_3D:
      return false;
  }
}

bool renderLayerShouldDeferBorderDrawing(const RenderLayer &renderLayer)
{
  return renderLayer.type == RenderLayerType::TEXT;
}

bool canUseNativeCornerRadius(const RenderLayer &renderLayer)
{
  return renderLayer.allCornerRadiusComponentsAreEqual() || renderLayer.isPseudoIndependentCornerRadius();
}

bool renderLayerUsesContentMaskToBounds(const RenderLayer &renderLayer)
{
  return (renderLayer.type != RenderLayerType::SHAPE && renderLayer.type != RenderLayerType::STANDARD_SHAPE) &&
    renderLayer.masksToBounds;
}
} // namespace

DRCARenderLayerHostPlan::DRCARenderLayerHostPlan(const RenderLayer &renderLayer)
{
  _hasVisibleShadow = renderLayer.shadow.has_value() && renderLayer.shadow->opacity > 0;
  _supportsAdvancedBorder = renderLayerSupportsAdvancedBorder(renderLayer);
  _defersBorderDrawing = renderLayerShouldDeferBorderDrawing(renderLayer);

  const bool hasStroke = renderLayer.stroke.has_value();
  _usesAdvancedBorder = hasStroke && _supportsAdvancedBorder && !_defersBorderDrawing;
  _usesSimpleBorderFallback = hasStroke && !_supportsAdvancedBorder && !_defersBorderDrawing;

  _hasCornerRadius = renderLayer.hasCornerRadius();
  _usesShapeGeometryCornerRadius = _hasCornerRadius && renderLayer.type == RenderLayerType::STANDARD_SHAPE;
  _usesNativeCornerRadius =
    _hasCornerRadius && renderLayer.type != RenderLayerType::STANDARD_SHAPE && canUseNativeCornerRadius(renderLayer);
  _usesCornerRadiusMaskLayer =
    _hasCornerRadius && renderLayer.type != RenderLayerType::STANDARD_SHAPE && !_usesNativeCornerRadius;
  _usesContentMaskToBounds = renderLayerUsesContentMaskToBounds(renderLayer);
  const bool hasContentLayerEffects =
    renderLayer.contentLayerEffects.has_value() && !renderLayer.contentLayerEffects->isEmpty();
  _needsWrapperLayer = hasContentLayerEffects ||
    ((_usesContentMaskToBounds || _usesCornerRadiusMaskLayer) && (_hasVisibleShadow || _usesAdvancedBorder));
}

bool DRCARenderLayerHostPlan::hasVisibleShadow() const
{
  return _hasVisibleShadow;
}

bool DRCARenderLayerHostPlan::supportsAdvancedBorder() const
{
  return _supportsAdvancedBorder;
}

bool DRCARenderLayerHostPlan::defersBorderDrawing() const
{
  return _defersBorderDrawing;
}

bool DRCARenderLayerHostPlan::usesAdvancedBorder() const
{
  return _usesAdvancedBorder;
}

bool DRCARenderLayerHostPlan::usesSimpleBorderFallback() const
{
  return _usesSimpleBorderFallback;
}

bool DRCARenderLayerHostPlan::hasCornerRadius() const
{
  return _hasCornerRadius;
}

bool DRCARenderLayerHostPlan::usesShapeGeometryCornerRadius() const
{
  return _usesShapeGeometryCornerRadius;
}

bool DRCARenderLayerHostPlan::usesNativeCornerRadius() const
{
  return _usesNativeCornerRadius;
}

bool DRCARenderLayerHostPlan::usesCornerRadiusMaskLayer() const
{
  return _usesCornerRadiusMaskLayer;
}

bool DRCARenderLayerHostPlan::usesContentMaskToBounds() const
{
  return _usesContentMaskToBounds;
}

bool DRCARenderLayerHostPlan::needsWrapperLayer() const
{
  return _needsWrapperLayer;
}
