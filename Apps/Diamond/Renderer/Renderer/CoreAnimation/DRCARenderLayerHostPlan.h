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

#pragma once

namespace diamond::engine {
struct RenderLayer;
}

class DRCARenderLayerHostPlan final {
public:
  explicit DRCARenderLayerHostPlan(const diamond::engine::RenderLayer &renderLayer);

  bool hasVisibleShadow() const;
  bool supportsAdvancedBorder() const;
  bool defersBorderDrawing() const;
  bool usesAdvancedBorder() const;
  bool usesSimpleBorderFallback() const;
  bool hasCornerRadius() const;
  bool usesShapeGeometryCornerRadius() const;
  bool usesNativeCornerRadius() const;
  bool usesCornerRadiusMaskLayer() const;
  bool usesContentMaskToBounds() const;
  bool needsWrapperLayer() const;

private:
  bool _hasVisibleShadow = false;
  bool _supportsAdvancedBorder = false;
  bool _defersBorderDrawing = false;
  bool _usesAdvancedBorder = false;
  bool _usesSimpleBorderFallback = false;
  bool _hasCornerRadius = false;
  bool _usesShapeGeometryCornerRadius = false;
  bool _usesNativeCornerRadius = false;
  bool _usesCornerRadiusMaskLayer = false;
  bool _usesContentMaskToBounds = false;
  bool _needsWrapperLayer = false;
};
