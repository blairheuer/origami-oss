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

#include "layer_port_creation.h"

#include <diamond/foundation/layer_effects.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
Port makeLayerPortForTag(
    LayerPorts::LayerPortTag tag,
    Value defaultValue,
    PortEditorData editorData) {
  return makePortFromInfo(infoForLayerPort(tag), defaultValue, editorData);
}

Port makePortFromInfo(
    LayerPortInfo info,
    Value defaultValue,
    PortEditorData editorData) {
  return Port{
      .name = info.displayName,
      .tag = info.tag,
      .typeInfo = info.typeInfo,
      .defaultValue = defaultValue,
      .editorData = editorData};
}

Port makeAnchorPort() {
  return makeLayerPortForTag(
      LayerPorts::Anchor, LayerDefaults::ANCHOR, PortEditorData{});
}

Port makeEnablePort() {
  return makeLayerPortForTag(LayerPorts::Enable, LayerDefaults::ENABLE);
}

Port makeOpacityPort() {
  return makeLayerPortForTag(LayerPorts::Opacity, LayerDefaults::OPACITY);
}

Port makeForegroundColorPort(
    std::string name,
    const GradientColor& defaultValue,
    std::string category,
    PortTag referencePortTag) {
  LayerPortInfo info = infoForLayerPort(LayerPorts::ForegroundColor);
  info.displayName = name;

  PortEditorData editorData = PortEditorData{
      .hasReference = (referencePortTag != UnreferencedPortTag),
      .referencePortTag = referencePortTag,
  };

  if (!category.empty()) {
    editorData.category = category;
  }

  return makePortFromInfo(info, defaultValue, editorData);
}

Port makeBackgroundColorPort(
    std::string name,
    bool transparentDefault,
    std::string category,
    PortTag referencePortTag) {
  LayerPortInfo info = infoForLayerPort(LayerPorts::BackgroundColor);
  info.displayName = name;
  const Float channel = 0.5;

  PortEditorData editorData = PortEditorData{
      .hasReference = (referencePortTag != UnreferencedPortTag),
      .referencePortTag = referencePortTag,
  };

  if (!category.empty()) {
    editorData.category = category;
  }

  return makePortFromInfo(
      info,
      GradientColor(
          {channel, channel, channel, transparentDefault ? 0.0 : 1.0}),
      editorData);
}

Port makePositionPort() {
  return makeLayerPortForTag(LayerPorts::Position, LayerDefaults::POSITION);
}

Port makePositionTypePort() {
  return makeLayerPortForTag(
      LayerPorts::PositionType,
      LayerDefaults::POSITION_TYPE,
      PortEditorData{
          .hiddenName = true,
          .enumOptions = defaultEnumOptionsForTypeInfo(
              infoForLayerPort(LayerPorts::PositionType).typeInfo)});
}

Port makeZIndexPort() {
  return makeLayerPortForTag(LayerPorts::ZIndex, LayerDefaults::Z_INDEX);
}

Port makePivotPort() {
  return makeLayerPortForTag(
      LayerPorts::Pivot,
      LayerDefaults::PIVOT,
      PortEditorData{
          .category = LayerDefaults::Categories::TRANSFORM,
      });
}

Port makeRotationPort() {
  return makeLayerPortForTag(
      LayerPorts::Rotation,
      LayerDefaults::ROTATION,
      PortEditorData{
          .category = LayerDefaults::Categories::TRANSFORM,
      });
}

Port makeModel3DPositionPort() {
  return makeLayerPortForTag(LayerPorts::Position, LayerDefaults::POSITION);
}

Port makeModel3DRotationPort() {
  return makeLayerPortForTag(LayerPorts::Rotation, LayerDefaults::ROTATION);
}

Port makeModel3DScalePort() {
  return makeLayerPortForTag(LayerPorts::Scale, FloatVec3{1.0, 1.0, 1.0});
}

Port makeScalePort() {
  return makeLayerPortForTag(
      LayerPorts::Scale,
      LayerDefaults::SCALE,
      PortEditorData{
          .category = LayerDefaults::Categories::TRANSFORM,
      });
}

Port makeBlendModePort() {
  return makeLayerPortForTag(
      LayerPorts::BlendMode,
      LayerDefaults::BLEND_MODE,
      PortEditorData{
          .category = LayerDefaults::Categories::FILTERS,
          .enumOptions =
              {
                  "Normal", // BlendMode::Normal
                  "Darken", // BlendMode::Darken
                  "Multiply", // and so on...
                  "Color Burn",
                  "Lighten",
                  "Screen",
                  "Color Dodge",
                  "Overlay",
                  "Soft Light",
                  "Hard Light",
                  "Difference",
                  "Exclusion",
                  "Hue",
                  "Saturation",
                  "Color",
                  "Luminosity",
                  "Plus Lighter",
                  "Plus Darker",
              },
      });
}

Port makeContentLayerEffectsPort() {
  return makeLayerPortForTag(
      LayerPorts::ContentLayerEffects,
      LayerEffects::empty(),
      PortEditorData{
          .category = LayerDefaults::Categories::FILTERS,
      });
}

Port makeSizePort(Float dimension) {
  return makeLayerPortForTag(
      LayerPorts::Size, DimensionVec2Make({dimension, dimension}));
}

Port makeAutoSizePort() {
  return makeLayerPortForTag(LayerPorts::Size, DimensionVec2MakeAuto());
}

Port makeImagePort() {
  return makeLayerPortForTag(LayerPorts::Image, LayerDefaults::UNKNOWN_IMAGE);
}

Port makeImageURLPort() {
  return makeLayerPortForTag(
      LayerPorts::ImageURL,
      LayerDefaults::EMPTY_STRING,
      PortEditorData{.category = LayerDefaults::Categories::DATA});
}

Port makeImageURLReloadPort() {
  return makeLayerPortForTag(
      LayerPorts::ImageReload,
      LayerDefaults::FALSEY,
      PortEditorData{.category = LayerDefaults::Categories::DATA});
}

Port makeRadiusPort() {
  return makeLayerPortForTag(LayerPorts::Radius, LayerDefaults::RADIUS);
}

Port makeSmoothCornersPort() {
  return makeLayerPortForTag(
      LayerPorts::SmoothCorners, LayerDefaults::SMOOTH_CORNERS);
}

Port makeMasksToBoundsPort() {
  return makeLayerPortForTag(
      LayerPorts::MasksToBounds,
      LayerDefaults::MASK_TO_BOUNDS,
      PortEditorData{
          .category = LayerDefaults::Categories::CONTENT,
      });
}

Port makeSublayerStackingPort() {
  return makeLayerPortForTag(
      LayerPorts::SublayerStacking,
      LayerDefaults::SUBLAYER_STACKING,
      PortEditorData{
          .category = LayerDefaults::Categories::CONTENT,
          .enumOptions =
              {
                  "First On Top", // SublayerStacking::FirstOnTop
                  "Last On Top", // SublayerStacking::LastOnTop
              },
      });
}

Port makeVideoPlayPort() {
  return makeLayerPortForTag(LayerPorts::Play, LayerDefaults::PLAY);
}

Port makeVideoScrubPort() {
  return makeLayerPortForTag(
      LayerPorts::Scrub,
      LayerDefaults::SCRUB,
      PortEditorData{
          .category = LayerDefaults::Categories::PLAYBACK,
      });
}

Port makeVideoScrubTimePort() {
  return makeLayerPortForTag(
      LayerPorts::ScrubTime,
      LayerDefaults::SCRUB_TIME,
      PortEditorData{
          .category = LayerDefaults::Categories::PLAYBACK,
      });
}

Port makeVideoSpeedPort() {
  return makeLayerPortForTag(
      LayerPorts::Rate,
      LayerDefaults::RATE,
      PortEditorData{
          .category = LayerDefaults::Categories::PLAYBACK,
      });
}

Port makeVideoLoopPort() {
  return makeLayerPortForTag(
      LayerPorts::Loop,
      LayerDefaults::RATE,
      PortEditorData{
          .category = LayerDefaults::Categories::PLAYBACK,
      });
}

Port makeImageContentModePort() {
  return makeLayerPortForTag(
      LayerPorts::ContentMode,
      LayerDefaults::CONTENT_MODE,
      PortEditorData{
          .enumOptions = {
              "Fill", // ContentMode::RESIZE_ASPECT_FILL
              "Fit", // ContentMode::RESIZE_ASPECT
              "Stretch", // ContentMode::RESIZE
              "Tile", // ContentMode::TILE
          }});
};

Port makeVideoContentModePort(ContentMode defaultContentMode) {
  return makeLayerPortForTag(
      LayerPorts::ContentMode,
      (Integer)defaultContentMode,
      PortEditorData{
          .enumOptions = {
              "Fill", // ContentMode::RESIZE_ASPECT_FILL
              "Fit", // ContentMode::RESIZE_ASPECT
              "Stretch", // ContentMode::RESIZE
              // ContentMode::TILE not supported for video!
          }});
}

Port makeVideoCurrentTimeOutputPort() {
  return Port{
      .name = "Current Time",
      .tag = LayerPorts::CurrentTime,
      .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
      .defaultValue = LayerDefaults::UNKNOWN_TIME,
  };
}

Port makeVideoDurationOutputPort() {
  return Port{
      .name = "Duration",
      .tag = LayerPorts::Duration,
      .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
      .defaultValue = LayerDefaults::UNKNOWN_TIME,
  };
}

Port makeVideoNaturalSizeOutputPort() {
  return Port{
      .name = "Natural Size",
      .tag = LayerPorts::NaturalSize,
      .typeInfo = {Type::VEC2, SubtypeFloat::Size},
      .defaultValue = LayerDefaults::UNKNOWN_SIZE,
  };
}

Port makeVideoAudioMeteringOutputPort() {
  return Port{
      .name = "Metering",
      .tag = LayerPorts::AudioMetering,
      .typeInfo = {Type::PATCH_INDEX_PATH, SubtypePatchIndexPath::Connection},
      .defaultValue = emptyPatchIndexPath(),
  };
}

Port makeLineCapPort() {
  return makeLayerPortForTag(
      LayerPorts::LineCap,
      LayerDefaults::LINE_CAP,
      PortEditorData{
          .category = LayerDefaults::Categories::STROKE,
          .enumOptions =
              {
                  "Butt", // LineCap::Butt
                  "Round", // LineCap::Round
                  "Square" // LineCap::Square
              },
      });
}

Port makeLineJoinPort() {
  return makeLayerPortForTag(
      LayerPorts::LineJoin,
      LayerDefaults::LINE_JOIN,
      PortEditorData{
          .category = LayerDefaults::Categories::STROKE,
          .enumOptions =
              {
                  "Miter", // LineJoin::Miter
                  "Round", // LineJoin::Round
                  "Bevel" // LineJoin::Bevel
              },
      });
}

Port makeBorderPosition(BorderPosition defaultBorderPosition) {
  return makeLayerPortForTag(
      LayerPorts::BorderPosition,
      (Integer)defaultBorderPosition,
      PortEditorData{
          .category = LayerDefaults::Categories::STROKE,
          .enumOptions =
              {
                  "Inside", // BorderPosition::Inside
                  "Center", // BorderPosition::Center
                  "Outside" // BorderPosition::Outside
              },
      });
}

Port makeFontPort(PortTag referencePortTag) {
  LayerPortInfo info = infoForLayerPort(LayerPorts::FontName);
  info.displayName = "Font";
  return makePortFromInfo(
      std::move(info),
      LayerDefaults::FONT_NAME,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
      });
}

Port makeFontSizePort(PortTag referencePortTag) {
  return makeLayerPortForTag(
      LayerPorts::FontSize,
      LayerDefaults::FONT_SIZE,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
      });
}

Port makeCharacterSpacingPort(PortTag referencePortTag) {
  return makeLayerPortForTag(
      LayerPorts::CharacterSpacing,
      LayerDefaults::CHARACTER_SPACING,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag});
}

Port makeTextDecoratorStylePort(PortTag referencePortTag) {
  return makeLayerPortForTag(
      LayerPorts::TextDecorator,
      LayerDefaults::TEXT_DECORATOR,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
          .enumOptions =
              {
                  "None",
                  "Underline - Single",
                  "Underline - Double",
                  "StrikeThrough - Single",
                  "StrikeThrough - Double",
              },
      });
}

Port makeTextTransformPort(PortTag referencePortTag) {
  return makeLayerPortForTag(
      LayerPorts::TextTransform,
      LayerDefaults::TEXT_TRANSFORM,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .hasReference = (referencePortTag != UnreferencedPortTag),
          .referencePortTag = referencePortTag,
          .enumOptions =
              {
                  "None",
                  "Uppercase",
                  "Lowercase",
                  "Capitalize",
              },
      });
}

Port makeTextAlignmentPort() {
  return makeLayerPortForTag(
      LayerPorts::TextAlignment,
      LayerDefaults::TEXT_ALIGNMENT,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .enumOptions = {
              "Left", // TextAlignment::LEFT
              "Center", // TextAlignment::CENTER
              "Right", // TextAlignment::RIGHT
              "Justify", // TextAlignment::JUSTIFY
          }});
}

Port makeVerticalAlignmentPort() {
  return makeLayerPortForTag(
      LayerPorts::VerticalAlignment,
      LayerDefaults::VERTICAL_ALIGNMENT,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .enumOptions = {
              "Top", // VerticalAlignment::TOP
              "Middle", // VerticalAlignment::MIDDLE
              "Bottom", // VerticalAlignment::BOTTOM
          }});
}

Port makeTextTruncationPort() {
  return makeLayerPortForTag(
      LayerPorts::TextTruncation,
      LayerDefaults::TEXT_TRUNCATION,
      PortEditorData{
          .category = LayerDefaults::Categories::TYPOGRAPHY,
          .enumOptions = {
              "None", // TextTruncation::None
              "End", // TextTruncation::End
          }});
}

Port makeStrokeColorPort(
    std::string name,
    const GradientColor& defaultValue,
    PortTag referencePortTag) {
  LayerPortInfo info = infoForLayerPort(LayerPorts::StrokeColor);
  info.displayName = name;

  PortEditorData editorData = PortEditorData{
      .category = LayerDefaults::Categories::STROKE,
      .hasReference = (referencePortTag != UnreferencedPortTag),
      .referencePortTag = referencePortTag,
  };

  return makePortFromInfo(info, defaultValue, editorData);
}

Port makeStrokeWidthPort(
    std::string name,
    Float defaultValue,
    PortTag referencePortTag) {
  LayerPortInfo info = infoForLayerPort(LayerPorts::StrokeWidth);
  info.displayName = name;

  PortEditorData editorData = PortEditorData{
      .category = LayerDefaults::Categories::STROKE,
      .hasReference = (referencePortTag != UnreferencedPortTag),
      .referencePortTag = referencePortTag,
  };

  return makePortFromInfo(info, defaultValue, editorData);
}

Port makeStrokeStartPort() {
  return makeLayerPortForTag(
      LayerPorts::StrokeStart,
      LayerDefaults::STROKE_START,
      PortEditorData{
          .category = LayerDefaults::Categories::STROKE,
      });
}

Port makeStrokeEndPort() {
  return makeLayerPortForTag(
      LayerPorts::StrokeEnd,
      LayerDefaults::STROKE_END,
      PortEditorData{
          .category = LayerDefaults::Categories::STROKE,
      });
}

#pragma mark - Shadow Ports

Port makeShadowColorPort() {
  return makeLayerPortForTag(
      LayerPorts::ShadowColor,
      LayerDefaults::SHADOW_COLOR,
      PortEditorData{
          .category = LayerDefaults::Categories::SHADOW,
      });
}

Port makeShadowOffsetPort() {
  return makeLayerPortForTag(
      LayerPorts::ShadowOffset,
      LayerDefaults::SHADOW_OFFSET,
      PortEditorData{
          .category = LayerDefaults::Categories::SHADOW,
      });
}

Port makeShadowOpacityPort() {
  return makeLayerPortForTag(
      LayerPorts::ShadowOpacity,
      LayerDefaults::SHADOW_OPACITY,
      PortEditorData{
          .category = LayerDefaults::Categories::SHADOW,
      });
}

Port makeShadowRadiusPort() {
  return makeLayerPortForTag(
      LayerPorts::ShadowRadius,
      LayerDefaults::SHADOW_RADIUS,
      PortEditorData{
          .category = LayerDefaults::Categories::SHADOW,
      });
}

#pragma mark - Layout Ports

Port makeFlexDirectionPort() {
  return makeLayerPortForTag(
      LayerPorts::FlexDirection,
      LayerDefaults::FLEX_DIRECTION,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
          .enumOptions = {
              "Vertical", // FlexDirection::COLUMN
              "Horizontal", // FlexDirection::ROW
              "Grid", // FlexDirection::GRID (Column + Wrap)
          }});
}

Port makeFlexLayoutEnabledPort(bool defaultOn) {
  return makeLayerPortForTag(
      LayerPorts::FlexLayoutEnabled,
      (Bool)defaultOn,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
      });
}

Port makeFlexSpacingPort() {
  return makeLayerPortForTag(
      LayerPorts::FlexSpacing,
      LayerDefaults::FLEX_SPACING,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
      });
}

Port makeFlexAlignmentPort() {
  return makeLayerPortForTag(
      LayerPorts::FlexAlignItems,
      LayerDefaults::FLEX_ALIGN_ITEMS,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
      });
}

Port makeFlexMarginPort() {
  return makeLayerPortForTag(
      LayerPorts::FlexMargin,
      LayerDefaults::FLEX_MARGIN,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
      });
}

Port makeFlexPaddingPort() {
  return makeLayerPortForTag(
      LayerPorts::FlexPadding,
      LayerDefaults::FLEX_PADDING,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
      });
}

Port makeLayoutCapHeightBaselinePort() {
  return makeLayerPortForTag(
      LayerPorts::LayoutWithCapHeightBaseline,
      LayerDefaults::LAYOUT_WITH_CAP_HEIGHT_BASELINE,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
      });
}

Port makeFlexAlignSelfPort() {
  return makeLayerPortForTag(
      LayerPorts::FlexAlignSelf,
      LayerDefaults::FLEX_ALIGN_SELF,
      PortEditorData{
          .category = LayerDefaults::Categories::LAYOUT,
          .enumOptions = {"Auto", "Start", "Center", "End", "Stretch"}});
}
} // namespace diamond::engine
