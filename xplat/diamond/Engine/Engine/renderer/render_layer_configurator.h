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

#include <optional>

#include <diamond/foundation/defs.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/render_layer.h>
#include <folly/container/F14Set.h>
#include "render_layer_configurator_helpers.h"

namespace diamond::engine {
class EvalBuiltinInstance;
class EvalPort;
struct ExecPatch;
struct PortValuesReader;

namespace renderer {
class IntermediateLayer;
}

struct ParentToChildLayerConfigurationState final {
  bool layoutEnabled = false;
  FloatVec2 parentEstimatedSize = {0, 0};
  // Note that the following properties might have value that should be ignored
  // if layoutEnabled = false
  FloatVec2 flexSpacing = {0, 0};
  FlexDirection flexDirection =
      static_cast<FlexDirection>(Integer(LayerDefaults::FLEX_DIRECTION));
  FlexJustifyContent flexJustify =
      FlexJustifyContent::FLEX_START; // Note this is always derived from
                                      // layoutSpacing_ and layoutAlignItems_,
                                      // so it doesn't have a LayerDefaults::
                                      // entry
  bool flexWrap = false;
  bool withCapHeightBaseline = LayerDefaults::LAYOUT_WITH_CAP_HEIGHT_BASELINE;
  SublayerStacking layoutSublayerStacking = SublayerStacking::FirstOnTop;
  // True if any ancestor is a 3D Scene Group - children inherit parent's
  // perspective
  bool isInsideScene3DGroup = false;
};

struct RenderLayerConfigurator final {
 public:
  RenderLayer renderLayer = {};

  explicit RenderLayerConfigurator(
      const bool enabled); // This constructor returns an invalid
                           // RenderLayerConfigurator.
  explicit RenderLayerConfigurator(
      const renderer::IntermediateLayer* const intermediateLayer);
  ~RenderLayerConfigurator();

  /// Whether this represents a valid layer.
  bool isValid(void) const;

  /**
   Configuration that will read the dirty ports and configure the RenderLayer.
   @param currentFrame The frame number, which is used to mark layers as dirtied
   this frame.
   */
  void configure(const bool forceUpdate, const FrameNumber currentFrame);

  FrameNumber lastRebuiltFrame;

  /**
   This is similar to finalizeConfiguration, but it also depends on state from
   the parent. Because it depends on context from the parent it is not called
   every frame. Call it if (parentContextHasChanged || layoutNeedsFinalization)
   */
  using ImageSizeGetter = std::function<FloatVec2(ID resource)>;
  void finalizeLayoutConfiguration(
      const ParentToChildLayerConfigurationState& parentContext,
      const ImageSizeGetter& imageSizeGetter,
      const bool isFirstChild,
      const FrameNumber currentFrame);
  bool layoutNeedsFinalization;

  /**
   This is used as a flag to indicate the children need
   finalizeLayoutConfiguration(...) called. The caller of
   finalizeLayoutConfiguration(...) should reset this flag to false when it is
   finished.
   */
  bool configurationStateForChildrenChanged = true;
  ParentToChildLayerConfigurationState configurationStateForChildren = {};

  /// Whether this is valid for the original layer path of the intermediate
  /// layer.
  bool isValidForIntermediateLayer(
      const renderer::IntermediateLayer* const intermediateLayer) const;

 private:
  /// Helper for processing ports.
  bool configurePort(
      const EvalPort* port,
      const LoopIndex loopIndex,
      const bool forceUpdate,
      const bool helperDrivenUpdate,
      const FrameNumber currentFrame);
  bool needsHelperDrivenPortUpdate(void) const;
  bool helperShouldForceUpdatePort(const PortTag tag) const;

  /**
   The idea with this method is that it can take all state from the port values
   (which were already updated and stored in this configurator) and make more
   complicated Render state by combining the values. For example, a Stroke is
   set to none if the color, thickness, or start/end make it invisible.
   */
  void finalizeConfiguration(FrameNumber currentFrame);

  // For layers set to auto which can't contain children (e.g. Images) we can't
  // use Yoga's auto sizing as it has no idea of our content size. This helper
  // Fn works out if we can use Yoga sizing or if we've calculated our own
  // 'auto' size
  bool yogaCanAutoSize(bool autoOnAxis, bool layoutEnabled);

  // The builtin for the layer patch instance.
  const Builtin builtin_;

  bool hasNeverConfigured_ = true;

  std::vector<RenderLayerConfiguratorHelperVariant> helpers_;

  PositionType positionType_ = static_cast<PositionType>(
      Integer(LayerDefaults::POSITION_TYPE)); // Note this only means something
                                              // if in a layout container
  FloatVec3 positionFloats_ = LayerDefaults::POSITION;
  FloatVec2 relativeTo_ = LayerDefaults::ANCHOR;
  DimensionVec2 _size =
      DimensionVec2{}; // Note that different layers have different defaults for
                       // this port. This default is just used when the port
                       // itself doesn't exist.

  bool sizeIsLegacyType_ = false;

  FlexAlignSelf layoutAlignSelf_ =
      static_cast<FlexAlignSelf>(Integer(LayerDefaults::FLEX_ALIGN_SELF));
  FloatVec2 layoutAlignItems_ = LayerDefaults::FLEX_ALIGN_ITEMS;
  SpacingVec2 layoutSpacing_ = LayerDefaults::FLEX_SPACING;
  FloatVec4 layoutPadding_ = LayerDefaults::FLEX_PADDING;
  FloatVec4 layoutMargin_ = LayerDefaults::FLEX_MARGIN;

  bool hasCustomYogaMeasure_ = false;
  bool parentUsesCapHeightBaseline_ = false;

  void updateValue(
      PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      FrameNumber currentFrame);

  // Builtin instance if normalized.
  EvalBuiltinInstance* instance_ = nullptr;

  // Components can have different original layer paths than their layer path
  // because it is replaced by the first enabled child. Only set this if it
  // differs, so we can avoid comparing in the common case.
  std::optional<PatchIndexPath> originalLayerPath_;
};
} // namespace diamond::engine
