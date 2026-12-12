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

#include "CachedRenderState.h"

#include <folly/MapUtil.h>
#include "YogaNodeContext.h"

namespace diamond::engine::renderer {
CachedRenderStateSubHierarchy::CachedRenderStateSubHierarchy() {
  yogaConfig = YGConfigNew();

  // NOTE: We cannot use Yoga rounding, as we lay out all of our layers with
  // Yoga and turning this on will result in choppy animations. Rounding must be
  // applied manually where necessary.
  YGConfigSetPointScaleFactor(yogaConfig, 0.0);
  YGConfigSetErrata(yogaConfig, YGErrataClassic);

  yogaRoot = YGNodeNewWithConfig(yogaConfig);
  YGNodeStyleSetWidthPercent(yogaRoot, 100);
  YGNodeStyleSetHeightPercent(yogaRoot, 100);
  YGNodeStyleSetMinWidth(yogaRoot, YGUndefined);
  YGNodeStyleSetMinHeight(yogaRoot, YGUndefined);

  YGNodeStyleSetFlexDirection(yogaRoot, YGFlexDirectionColumn);
  YGNodeStyleSetFlexWrap(yogaRoot, YGWrapNoWrap);

  YGNodeStyleSetAlignItems(yogaRoot, YGAlignFlexStart);
  YGNodeStyleSetAlignContent(yogaRoot, YGAlignFlexStart);
  YGNodeStyleSetJustifyContent(yogaRoot, YGJustifyFlexStart);

  YGNodeStyleSetPadding(yogaRoot, YGEdgeTop, 0);
  YGNodeStyleSetPadding(yogaRoot, YGEdgeRight, 0);
  YGNodeStyleSetPadding(yogaRoot, YGEdgeBottom, 0);
  YGNodeStyleSetPadding(yogaRoot, YGEdgeLeft, 0);

  YGNodeStyleSetFlexGrow(yogaRoot, 0);
  YGNodeStyleSetFlexShrink(yogaRoot, 0);
  YGNodeStyleSetAlignSelf(yogaRoot, YGAlignAuto);
}

CachedRenderStateSubHierarchy::~CachedRenderStateSubHierarchy() {
  if (yogaRoot) {
    if (void* context = YGNodeGetContext(yogaRoot)) {
      delete static_cast<PatchIndexPath*>(context);
    }
    YGNodeSetContext(yogaRoot, nullptr);
    YGNodeFree(yogaRoot);
    yogaRoot = nullptr;
  }

  YGConfigFree(yogaConfig);
}

const RenderLayer& CachedRenderStateSubHierarchy::getLayerMustCheckIfValid(
    const PatchIndexPath& layerPath) const {
  static const RenderLayerConfigurator invalidRenderLayerConfigurator =
      RenderLayerConfigurator(false);
  // Do not call getConfigurator here since we need a const reference.
  auto& configurator = folly::get_ref_default(
      configurators, layerPath, invalidRenderLayerConfigurator);
  // Note that if configurator is not valid, it will have an invalid
  // RenderLayer, which is what we would want to return here anyways if it was
  // not found.
  return configurator.renderLayer;
}

RenderLayer& CachedRenderStateSubHierarchy::getLayerMustCheckIfValid(
    const PatchIndexPath& layerPath) {
  auto& configurator = getConfigurator(layerPath);
  // Note that if configurator is not valid, it will have an invalid
  // RenderLayer, which is what we would want to return here anyways if it was
  // not found.
  return configurator.renderLayer;
}

RenderLayerConfigurator& CachedRenderStateSubHierarchy::getConfigurator(
    const PatchIndexPath& layerPath) {
  static RenderLayerConfigurator invalidRenderLayerConfigurator =
      RenderLayerConfigurator(false);
  // Have to find manually instead of using folly::get_ref_default to get a
  // non-const reference.
  auto it = configurators.find(layerPath);
  if (it != configurators.end()) {
    return it->second;
  } else {
    return invalidRenderLayerConfigurator;
  }
}
} // namespace diamond::engine::renderer
