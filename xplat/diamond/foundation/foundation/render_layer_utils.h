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

#include <diamond/foundation/IRenderLayerInfoGetter.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
struct PatchIndexPath;
struct RenderLayerHierarchy;

using renderLayerFilterFn =
    std::function<bool(const diamond::engine::PatchIndexPath& path)>;

/**
 The RenderLayer equivalent of CALayer's convertPoint:toLayer: and
 convertPoint:fromLayer:. This is used on both DWebRenderer & the Convert
 Position patch, which is why we are using an IRenderLayerInfoGetter to allow
 for different ways of accessing layer information.

 If you want to know what layers were visited when converting the point, then
 pass in a pointer to a vector to populate in `visitedLayerPaths`.
 */
std::optional<FloatVec3> convertPoint(
    const FloatVec3& point,
    const RenderLayer& fromParent,
    const RenderLayer& toParent,
    const Float screenWidth,
    const FloatVec2& fromAnchor,
    const FloatVec2& toAnchor,
    const IRenderLayerInfoGetter& infoGetter,
    folly::F14FastSet<PatchIndexPath>* const visitedLayerPaths = nullptr);

/// Converts a point from the root layer to the layer with the given layer path.
FloatVec2 convertPointToLayerPath(
    const FloatVec2& point,
    const PatchIndexPath& layerPath,
    const IRenderLayerInfoGetter& infoGetter,
    const bool relativeToTopLeft);

/// Converts a rectangle from fromLayer coordinate system to toLayer coordinate
/// system.
Rectangle convertRect(
    const Rectangle& rectangle,
    const RenderLayer& fromLayer,
    const RenderLayer& toLayer,
    const Float screenWidth,
    const IRenderLayerInfoGetter& infoGetter);

/// Returns all concatenated transforms from layer up to the root.
FloatMat4 transformsFromLayerToRoot(
    const RenderLayer& fromLayer,
    const Float screenWidth,
    const IRenderLayerInfoGetter& infoGetter);

/// The types of hit tests we can do in computeHitLayersAtPoint() below.
enum class HitLayerType : short {
  All,
  Interactive,
  Hoverable,
};

/// Returns the layers that are hit at the given point using the render layer
/// info getter.
///
/// - Parameters:
/// - point: point for hitTest.
/// - hitLayerType: This can hit only interactive layers, hoverable layers, or
/// all layers.
/// - hierarchy: the layer hierarchy to perform the hit testing.
/// - rootLayer: the root layer.
/// - infoGetter: an implementation of IRenderLayerInfoGetter to fetch layers,
/// usually the RenderState.
/// - filter: a lambda that specifies which layers should be filter out. By
/// default is empty, allowing every hitLayer pass.
std::vector<PatchIndexPath> computeHitLayersAtPoint(
    const Point& point,
    const HitLayerType hitLayerType,
    const RenderLayerHierarchy& hierarchy,
    const RenderLayer& rootLayer,
    const IRenderLayerInfoGetter& infoGetter,
    const renderLayerFilterFn& filter = {});

/// Returns a vector of vectors with the layer index paths that are hit within
/// given rect using the render layer info getter.
///
/// - Parameters:
/// - rect: rectangle for hitTest.
/// - layer: the layer to start performing the hit testing.
/// - rootLayer: the root layer.
/// - hierarchy: the layer hierarchy to perform the hit testing.
/// - infoGetter: an implementation of IRenderLayerInfoGetter to fetch layers,
/// usually the RenderState.
/// - filter: a lambda that specifies which layers should be filter out. By
/// default is empty, allowing every hitLayer pass.
std::vector<std::vector<PatchIndexPath>> computeHitTestAncestorSetAtRect(
    const Rectangle& rect,
    const RenderLayer& layer,
    const RenderLayer& rootLayer,
    const RenderLayerHierarchy& hierarchy,
    const IRenderLayerInfoGetter& infoGetter,
    const renderLayerFilterFn& filter = {});

bool isCameraVideoStreamRenderLayer(const diamond::engine::RenderLayer& layer);
} // namespace diamond::engine
