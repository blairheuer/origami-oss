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

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/value.h>
#include "../builtins/prototype.h"

namespace diamond::engine {
Port makeLayerPortForTag(
    LayerPorts::LayerPortTag tag,
    Value defaultValue,
    PortEditorData editorData = PortEditorData{});
Port makePortFromInfo(
    LayerPortInfo info,
    Value defaultValue,
    PortEditorData editorData = PortEditorData{});

Port makeEnablePort();
Port makePositionPort();
Port makePositionTypePort();
Port makeZIndexPort();
Port makeAnchorPort();
Port makeSizePort(Float dimension = LayerDefaults::SCALAR_SIZE);
Port makeAutoSizePort();
Port makeOpacityPort();
Port makeForegroundColorPort(
    std::string name,
    const GradientColor& defaultValue = LayerDefaults::UNKNOWN_COLOR,
    std::string category = LayerDefaults::EMPTY_STRING,
    PortTag referencePortTag = UnreferencedPortTag);
Port makeBackgroundColorPort(
    std::string name,
    bool transparentDefault = LayerDefaults::TRANSPARENCY,
    std::string category = LayerDefaults::EMPTY_STRING,
    PortTag referencePortTag = UnreferencedPortTag);
Port makeScalePort();
Port makeRadiusPort();
Port makeSmoothCornersPort();
Port makeRotationPort();
// Position/rotation/scale for the 3D child layers of a 3D Scene -- currently
// 3D Model and 3D Group. Unlike their 2D counterparts, these are not placed in
// the Transform category: for a 3D node, position/rotation/scale together
// describe where it is in space, not a separate "advanced" adjustment on top
// of a 2D layout position.
Port makeModel3DPositionPort();
Port makeModel3DRotationPort();
Port makeModel3DScalePort();
Port makeBlendModePort();
Port makeContentLayerEffectsPort();
Port makePivotPort();
Port makeMasksToBoundsPort();
Port makeSublayerStackingPort();
Port makeImageContentModePort();
Port makeVideoPlayPort();
Port makeVideoScrubPort();
Port makeVideoScrubTimePort();
Port makeVideoSpeedPort();
Port makeVideoLoopPort();
Port makeVideoContentModePort(
    ContentMode defaultContentMode =
        static_cast<ContentMode>((Integer)LayerDefaults::CONTENT_MODE));
Port makeVideoCurrentTimeOutputPort();
Port makeVideoDurationOutputPort();
Port makeVideoNaturalSizeOutputPort();
Port makeVideoAudioMeteringOutputPort();

// Text Style Ports
Port makeFontPort(PortTag referencePortTag = UnreferencedPortTag);
Port makeFontSizePort(PortTag referencePortTag = UnreferencedPortTag);
Port makeCharacterSpacingPort(PortTag referencePortTag = UnreferencedPortTag);
Port makeTextDecoratorStylePort(PortTag referencePortTag = UnreferencedPortTag);
Port makeTextTransformPort(PortTag referencePortTag = UnreferencedPortTag);
Port makeTextAlignmentPort();
Port makeVerticalAlignmentPort();
Port makeTextTruncationPort();

// Stroke Ports
Port makeStrokeColorPort(
    std::string name,
    const GradientColor& defaultValue,
    PortTag referencePortTag = UnreferencedPortTag);
Port makeStrokeWidthPort(
    std::string name,
    Float defaultValue,
    PortTag referencePortTag = UnreferencedPortTag);
Port makeStrokeStartPort();
Port makeStrokeEndPort();

Port makeLineCapPort();
Port makeLineJoinPort();
Port makeBorderPosition(
    BorderPosition defaultBorderPosition =
        static_cast<BorderPosition>(Integer(BorderPosition::Center)));
Port makeImagePort();
Port makeImageURLPort();
Port makeImageURLReloadPort();

#pragma mark - Shadow Ports

// Shadow ports
Port makeShadowColorPort();
Port makeShadowOffsetPort();
Port makeShadowOpacityPort();
Port makeShadowRadiusPort();

// Macros to help with adding port categories
#define CATEGORY_STROKE                                              \
  makeStrokeColorPort("Color", LayerDefaults::STROKE_COLOR),         \
      makeStrokeWidthPort("Width", LayerDefaults::STROKE_WIDTH),     \
      makeStrokeStartPort(), makeStrokeEndPort(), makeLineCapPort(), \
      makeLineJoinPort(), makeBorderPosition(),

#define CATEGORY_STROKE_WITHOUT_POSITION                             \
  makeStrokeColorPort("Color", LayerDefaults::STROKE_COLOR),         \
      makeStrokeWidthPort("Width", LayerDefaults::STROKE_WIDTH),     \
      makeStrokeStartPort(), makeStrokeEndPort(), makeLineCapPort(), \
      makeLineJoinPort(),

#define CATEGORY_SHADOW                                                   \
  makeShadowColorPort(), makeShadowOpacityPort(), makeShadowRadiusPort(), \
      makeShadowOffsetPort(),

#define CATEGORY_TRANSFORM makeScalePort(), makeRotationPort(), makePivotPort(),

#define CATEGORY_FILTERS makeBlendModePort(), makeContentLayerEffectsPort(),

#pragma mark - Layout Ports

// Layout Container Properties
Port makeFlexLayoutEnabledPort(bool defaultOn);
Port makeFlexDirectionPort();
Port makeFlexAlignmentPort();
Port makeFlexSpacingPort();
Port makeFlexPaddingPort();
Port makeLayoutCapHeightBaselinePort();

// Layout child properties
Port makeFlexMarginPort();
Port makeFlexAlignSelfPort();

// NOTE: CATEGORY_LAYOUT_CONTAINER assumes CATEGORY_LAYOUT_CHILD so do not use
// both!

#define CATEGORY_LAYOUT_CONTAINER                                            \
  makeFlexLayoutEnabledPort(false), makeFlexDirectionPort(),                 \
      makeFlexAlignmentPort(), makeFlexSpacingPort(), makeFlexPaddingPort(), \
      makeFlexMarginPort(), makeLayoutCapHeightBaselinePort(),

#define CATEGORY_LAYOUT_CHILD makeFlexMarginPort(),

} // namespace diamond::engine
