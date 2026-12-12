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

#include "layer_ports.h"

#include <mutex>

#include <diamond/core/gated_defines.h>
#include <diamond/foundation/enum_schema_helpers.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
TypeInfo typeInfoForLayerPort(LayerPorts::LayerPortTag tag) {
  switch (tag) {
    // General
    case LayerPorts::Enable:
      return {Type::BOOLEAN};
    case LayerPorts::Position:
      return {Type::VEC3, SubtypeFloat::Position};
    case LayerPorts::PositionType:
      return {Type::INTEGER, SubtypeInteger::PositionTypeEnum};
    case LayerPorts::Size:
      return {Type::DIMENSION_VEC2};
    case LayerPorts::Rotation:
      return {Type::VEC3, SubtypeFloat::Rotation};
    case LayerPorts::Pivot:
      return {Type::VEC3, SubtypeFloat::Anchor};
    case LayerPorts::BackgroundColor:
      return {Type::COLOR};
    case LayerPorts::Opacity:
      return {
          Type::FLOAT,
          SubtypeFloat::Percent,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(1.0)};
    case LayerPorts::Image:
      return {Type::IMAGE};
    case LayerPorts::Shape:
      return {Type::PATH};
    case LayerPorts::ForegroundColor:
      return {Type::COLOR};
    case LayerPorts::Text:
      return {Type::STRING};
    case LayerPorts::Scale:
      return {
          Type::VEC3,
          SubtypeFloat::Percent,
          TypeInfo::MinimumValue(),
          TypeInfo::MaximumValue(),
          TypeInfo::AutoSentinelValue(-10000),
          {0, 0, 0}};
    case LayerPorts::Anchor:
      return {Type::VEC2, SubtypeFloat::Anchor};
    case LayerPorts::FontName:
      // A font value is a single Unstructured: a bare string (static font
      // PostScript name) or a Map
      // {"name": …, <axisTag>: …} (variable font). A stored STRING value is
      // still accepted (coerced).
      return {Type::UNSTRUCTURED, SubtypeUnstructured::Font};
    case LayerPorts::FontSize:
      return {Type::FLOAT};
    case LayerPorts::StrokeColor:
      return {Type::COLOR};
    // NOTE: Nothing for 19!
    case LayerPorts::StrokeWidth:
      return {Type::FLOAT, SubtypeFloat::Size};
    case LayerPorts::StrokeStart:
      return {Type::FLOAT, SubtypeFloat::Percent};
    case LayerPorts::StrokeEnd:
      return {Type::FLOAT, SubtypeFloat::Percent};
    case LayerPorts::Video:
      return {Type::VIDEO};
    // For corner radius we layout the components in a 2x2 grid and set the
    // following dependency: [0] Top Left: No dependency [1] Top Right: Depends
    // on Top Left (0) [2] Bottom Left: Depends on Top Left (0) [3] Bottom
    // Right: Depends on Bottom Left (2)
    case LayerPorts::Radius:
      return {
          Type::VEC4,
          SubtypeFloat::CornerRadius,
          TypeInfo::MinimumValue(),
          TypeInfo::MaximumValue(),
          TypeInfo::AutoSentinelValue(-10000),
          {0, 0, 0, 2}};
    // NOTE: Nothing for 25!
    case LayerPorts::SmoothCorners:
      return {Type::BOOLEAN};
    case LayerPorts::ContentMode:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::LineCap:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::LineJoin:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::MasksToBounds:
      return {Type::BOOLEAN};
    case LayerPorts::BorderPosition:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::DesignSystem:
      return {Type::STRING};
    case LayerPorts::ColorStyle:
      return {Type::STRING};
    case LayerPorts::DesignSystemPlatform:
      return {Type::STRING};
    case LayerPorts::ImageReload:
      return {Type::BOOLEAN, SubtypeBool::Pulse};
    case LayerPorts::ImageURL:
      return {Type::STRING};
    case LayerPorts::NetworkImage:
      return {Type::IMAGE};

    case LayerPorts::LayerID:
      return {Type::UNSTRUCTURED};
    case LayerPorts::JSON:
      return {Type::UNSTRUCTURED};

    // Particle System
    case LayerPorts::Lifetime:
      return {Type::FLOAT, SubtypeFloat::Duration};
    case LayerPorts::BirthRate:
      return {Type::FLOAT};
    case LayerPorts::Velocity:
      return {Type::FLOAT};
    case LayerPorts::VelocityVariance:
      return {Type::FLOAT};
    case LayerPorts::Angle:
      return {Type::FLOAT, SubtypeFloat::Angle};
    case LayerPorts::AngleVariance:
      return {Type::FLOAT, SubtypeFloat::Angle};
    case LayerPorts::Acceleration:
      return {Type::VEC3};
    case LayerPorts::SizeVariance:
      return {Type::FLOAT};
    case LayerPorts::SizeDelta:
      return {Type::FLOAT};
    case LayerPorts::ColorChange:
      return {Type::COLOR};
    case LayerPorts::RandomSeed:
      return {Type::INTEGER};

    // Gradient
    case LayerPorts::Color1:
      return {Type::COLOR};
    case LayerPorts::Color2:
      return {Type::COLOR};
    case LayerPorts::StartPosition:
      return {Type::VEC2, SubtypeFloat::Anchor};
    case LayerPorts::EndPosition:
      return {Type::VEC2, SubtypeFloat::Anchor};
    case LayerPorts::GradientType:
      return {Type::INTEGER, SubtypeInteger::Enum};

    // Video
    case LayerPorts::Play:
      return {Type::BOOLEAN};
    case LayerPorts::Scrub:
      return {Type::BOOLEAN};
    case LayerPorts::ScrubTime:
      return {Type::FLOAT, SubtypeFloat::Duration};
    case LayerPorts::Rate:
      return {Type::FLOAT, SubtypeFloat::Percent};
    case LayerPorts::Loop:
      return {Type::BOOLEAN};
    case LayerPorts::Volume:
      return {
          Type::FLOAT,
          SubtypeFloat::Percent,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(1.0)};
    case LayerPorts::PlaybackType:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::URL:
      return {Type::STRING};
    case LayerPorts::AlternateVideo:
      return {Type::VIDEO};
    case LayerPorts::OtherVideo:
      return {Type::VIDEO};
    case LayerPorts::PrimaryVideo:
      return {Type::VIDEO};
    case LayerPorts::SecondaryVideo:
      return {Type::VIDEO};
    case LayerPorts::TertiaryVideo:
      return {Type::VIDEO};

    // Shadow
    case LayerPorts::ShadowColor:
      return {Type::COLOR, SubtypeColor::SolidOnly};
    case LayerPorts::ShadowOpacity:
      return {
          Type::FLOAT,
          SubtypeFloat::Percent,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(1.0)};
    case LayerPorts::ShadowOffset:
      return {Type::VEC2, SubtypeFloat::Position};
    case LayerPorts::ShadowRadius:
      return {Type::FLOAT, SubtypeGeneric, TypeInfo::MinimumValue(Integer(0))};

    // Blur
    case LayerPorts::BlurRadius:
      return {
          Type::FLOAT,
          SubtypeGeneric,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(80.0)};
    case LayerPorts::BlurSaturation:
      return {
          Type::FLOAT,
          SubtypeFloat::Percent,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(4.0)};
    case LayerPorts::BlurScale:
      return {
          Type::FLOAT,
          SubtypeFloat::Percent,
          TypeInfo::MinimumValue(0),
          TypeInfo::MaximumValue(1)};

    // Text
    case LayerPorts::CharacterSpacing:
      return {
          Type::FLOAT,
          SubtypeFloat::CharacterSpacing,
          TypeInfo::MinimumValue(),
          TypeInfo::MaximumValue(),
          TypeInfo::AutoSentinelValue(-10000)};
    case LayerPorts::LineHeight:
      return {
          Type::FLOAT,
          SubtypeGeneric,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(),
          TypeInfo::AutoSentinelValue(0.0)};
    case LayerPorts::ParagraphSpacing:
      return {
          Type::FLOAT,
          SubtypeGeneric,
          TypeInfo::MinimumValue(0.0),
          TypeInfo::MaximumValue(),
          TypeInfo::AutoSentinelValue(0.0)};
    case LayerPorts::TextAlignment:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::VerticalAlignment:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::TextDecorator:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::TextTransform:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::TextAttributes:
      return {Type::TEXT_ATTRIBUTES};
    case LayerPorts::AttributesOverride:
      return {Type::TEXT_ATTRIBUTES};
    case LayerPorts::DesignSystemTextStyle:
      return {Type::STRING};
    case LayerPorts::TextTruncation:
      return {Type::INTEGER, SubtypeInteger::Enum};

    // Text Input
    case LayerPorts::BeginEditing:
      return {Type::BOOLEAN, SubtypeBool::Pulse};
    case LayerPorts::EndEditing:
      return {Type::BOOLEAN, SubtypeBool::Pulse};
    case LayerPorts::SetText:
      return {Type::BOOLEAN, SubtypeBool::Pulse};
    case LayerPorts::KeyboardType:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::MultiLine:
      return {Type::BOOLEAN};

    // Flexbox
    case LayerPorts::FlexDirection:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::FlexAlignItems:
      return {Type::VEC2, SubtypeFloat::Anchor};
    case LayerPorts::FlexMargin:
      return {Type::VEC4, SubtypeFloat::Edges};
    case LayerPorts::FlexPadding:
      return {Type::VEC4, SubtypeFloat::Edges};
    case LayerPorts::FlexSpacing:
      return {Type::SPACING_VEC2};
    case LayerPorts::FlexLayoutEnabled:
      return {Type::BOOLEAN};
    case LayerPorts::FlexAlignSelf:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::LayoutWithCapHeightBaseline:
      return {Type::BOOLEAN};
    case LayerPorts::SublayerStacking:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::ZIndex:
      return {Type::INTEGER};

    // Keyframes
    case LayerPorts::VectorData:
      return {Type::UNSTRUCTURED};
    case LayerPorts::KeyframesFile:
      return {Type::KEYFRAMES};
    case LayerPorts::LottieAnimation:
      return {Type::LOTTIE_ANIMATION};

    // JavaScript Layer
    case LayerPorts::RenderLayerType:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::StandardShape:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::Max:
      return {Type::INTEGER, SubtypeInteger::Enum};

    // Map Layer
    case LayerPorts::MapCenter:
      return {Type::VEC2, SubtypeFloat::MapCenter};
    case LayerPorts::MapSpan:
      return {Type::VEC2, SubtypeFloat::MapSpan};
    case LayerPorts::MapAnnotations:
      return {Type::UNSTRUCTURED};
    case LayerPorts::MapConfiguration:
    case LayerPorts::MapUserLocationMode:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::MapShowScale:
    case LayerPorts::MapShowCompass:
      return {Type::BOOLEAN};

    // Perspective Group
    case LayerPorts::Perspective:
      return {
          Type::FLOAT,
          SubtypeGeneric,
          TypeInfo::MinimumValue(1.0),
          TypeInfo::MaximumValue(10000.0)};
    case LayerPorts::PerspectiveOrigin:
      return {Type::VEC3, SubtypeFloat::Position};
    case LayerPorts::PerspectiveRotation:
      return {Type::VEC3, SubtypeFloat::Rotation};

    // 3D Scene Layer
    case LayerPorts::View3DImageBasedLightingImage:
      return {Type::IMAGE};
    case LayerPorts::View3DImageBasedLightingIntensity:
      return {Type::FLOAT, SubtypeGeneric, TypeInfo::MinimumValue(0.0)};
    case LayerPorts::View3DImageBasedLightingShowBackground:
    case LayerPorts::View3DImageBasedLightingEnabled:
      return {Type::BOOLEAN};
    case LayerPorts::View3DFieldOfView:
      return {Type::FLOAT, SubtypeGeneric, TypeInfo::MinimumValue(0.001)};
    case LayerPorts::View3DCameraNear:
    case LayerPorts::View3DCameraFar:
      return {Type::FLOAT, SubtypeGeneric, TypeInfo::MinimumValue(0.0)};
    case LayerPorts::View3DCameraProjectionType:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::View3DCameraPosition:
      return {Type::VEC3, SubtypeFloat::Position};
    case LayerPorts::View3DCameraRotation:
      return {Type::VEC3, SubtypeFloat::Rotation};
    case LayerPorts::Model3DOrigin:
      return {Type::VEC3, SubtypeFloat::Position};
    case LayerPorts::Model3DOriginRotation:
      return {Type::VEC3, SubtypeFloat::Rotation};
    case LayerPorts::Model3DOriginScale:
      return {Type::FLOAT, SubtypeGeneric};
    case LayerPorts::Model3DOriginOrientation:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::Model3DAnimation:
      return {Type::INTEGER, SubtypeGeneric};
    case LayerPorts::Setup3D:
      return {Type::BOOLEAN};

    // Other Sound tags
    case LayerPorts::AlternateAudio:
    case LayerPorts::AlternateSound:
    case LayerPorts::Audio:
    case LayerPorts::OtherAudio:
    case LayerPorts::OtherSound:
    case LayerPorts::PrimaryAudio:
    case LayerPorts::PrimarySound:
    case LayerPorts::SecondaryAudio:
    case LayerPorts::SecondarySound:
    case LayerPorts::Sound:
    case LayerPorts::TertiaryAudio:
    case LayerPorts::TertiarySound:
      return {Type::SOUND};

    // Spark Effect
    case LayerPorts::AlternateEffect:
    case LayerPorts::Effect:
    case LayerPorts::OtherEffect:
    case LayerPorts::PrimaryEffect:
    case LayerPorts::SecondaryEffect:
    case LayerPorts::TertiaryEffect:
      return {Type::SPARK_EFFECT};

    // Model 3D
    case LayerPorts::AlternateModel3D:
    case LayerPorts::Model3D:
    case LayerPorts::OtherModel3D:
    case LayerPorts::PrimaryModel3D:
    case LayerPorts::SecondaryModel3D:
    case LayerPorts::TertiaryModel3D:
      return {Type::MODEL_3D};

    // Other Color tags
    case LayerPorts::AlternateColor:
    case LayerPorts::BottomColor:
    case LayerPorts::Color:
    case LayerPorts::MiddleColor:
    case LayerPorts::OtherColor:
    case LayerPorts::PrimaryColor:
    case LayerPorts::SecondaryColor:
    case LayerPorts::TertiaryColor:
    case LayerPorts::TopColor:
      return {Type::COLOR};

    // Other Image tags
    case LayerPorts::AlternateImage:
    case LayerPorts::Avatar:
    case LayerPorts::Background:
    case LayerPorts::BottomImage:
    case LayerPorts::EndImage:
    case LayerPorts::Icon:
    case LayerPorts::LargeImage:
    case LayerPorts::MediumImage:
    case LayerPorts::MiddleImage:
    case LayerPorts::OtherImage:
    case LayerPorts::PrimaryImage:
    case LayerPorts::SecondaryImage:
    case LayerPorts::SmallImage:
    case LayerPorts::StartImage:
    case LayerPorts::TertiaryImage:
    case LayerPorts::TopImage:
      return {Type::IMAGE};

    // Other String tags
    case LayerPorts::AlternateLabel:
    case LayerPorts::AlternateText:
    case LayerPorts::AlternateURL:
    case LayerPorts::BottomText:
    case LayerPorts::Description:
    case LayerPorts::Email:
    case LayerPorts::EndText:
    case LayerPorts::Label:
    case LayerPorts::LargeLabel:
    case LayerPorts::LargeText:
    case LayerPorts::Lastname:
    case LayerPorts::MediumLabel:
    case LayerPorts::MediumText:
    case LayerPorts::MiddleLabel:
    case LayerPorts::MiddleText:
    case LayerPorts::Name:
    case LayerPorts::OtherLabel:
    case LayerPorts::OtherText:
    case LayerPorts::OtherURL:
    case LayerPorts::PrimaryLabel:
    case LayerPorts::PrimaryText:
    case LayerPorts::PrimaryURL:
    case LayerPorts::SecondaryLabel:
    case LayerPorts::SecondaryText:
    case LayerPorts::SecondaryURL:
    case LayerPorts::SmallLabel:
    case LayerPorts::SmallText:
    case LayerPorts::StartText:
    case LayerPorts::Subtitle:
    case LayerPorts::TertiaryLabel:
    case LayerPorts::TertiaryText:
    case LayerPorts::TertiaryURL:
    case LayerPorts::Title:
    case LayerPorts::TopText:
    case LayerPorts::Username:
      return {Type::STRING};
    case LayerPorts::BlendMode:
      return {Type::INTEGER, SubtypeInteger::Enum};
    case LayerPorts::ContentLayerEffects:
      return {Type::LAYER_EFFECTS};

    default:
      // this is the case of other custom general purpose tags won't have an
      // associated type
      return nullTypeInfo();
  }
}

const std::vector<std::string> defaultEnumOptionsForTypeInfo(
    const TypeInfo& info) {
  if (info.type == Type::INTEGER &&
      info.subtype == to_underlying(SubtypeInteger::PositionTypeEnum)) {
    return {
        "Relative",
        "Absolute",
    };
  }
  return {};
}

static std::string displayNameForLayerPort(LayerPorts::LayerPortTag tag) {
  switch (tag) {
    // General
    case LayerPorts::Enable:
      return "Enable";
    case LayerPorts::Position:
      return "Position";
    case LayerPorts::PositionType:
      return "Position Type";
    case LayerPorts::Size:
      return "Size";
    case LayerPorts::Rotation:
      return "Rotation";
    case LayerPorts::Pivot:
      return "Pivot";
    case LayerPorts::BackgroundColor:
      return "Background Color";
    case LayerPorts::Opacity:
      return "Opacity";
    case LayerPorts::Image:
      return "Image";
    case LayerPorts::Shape:
      return "Shape";
    case LayerPorts::ForegroundColor:
      return "Foreground Color";
    case LayerPorts::Text:
      return "Text";
    case LayerPorts::Scale:
      return "Scale";
    case LayerPorts::Anchor:
      return "Anchor";
    case LayerPorts::FontName:
      return "Font Name";
    case LayerPorts::FontSize:
      return "Font Size";
    case LayerPorts::StrokeColor:
      return "Color";
    // NOTE: Nothing for 19!
    case LayerPorts::StrokeWidth:
      return "Width";
    case LayerPorts::StrokeStart:
      return "Start";
    case LayerPorts::StrokeEnd:
      return "End";
    case LayerPorts::Video:
      return "Video";
    case LayerPorts::Radius:
      return "Radius";
    case LayerPorts::SmoothCorners:
      return "Smoothing";
    // NOTE: Nothing for 25!
    case LayerPorts::ContentMode:
      return "Fill Style";
    case LayerPorts::LineCap:
      return "Line Cap";
    case LayerPorts::LineJoin:
      return "Line Join";
    case LayerPorts::MasksToBounds:
      return "Clip Content";
    case LayerPorts::BorderPosition:
      return "Position";
    case LayerPorts::ImageReload:
      return "Reload";
    case LayerPorts::ImageURL:
      return "URL";
    case LayerPorts::SublayerStacking:
      return "Stack";
    case LayerPorts::ZIndex:
      return "Z-Index";

    case LayerPorts::LayerID:
      return "Layer";

    // Particle System
    case LayerPorts::Lifetime:
      return "Lifetime";
    case LayerPorts::BirthRate:
      return "Birthrate";
    case LayerPorts::Velocity:
      return "Velocity";
    case LayerPorts::VelocityVariance:
      return "Velocity Variance";
    case LayerPorts::Angle:
      return "Angle";
    case LayerPorts::AngleVariance:
      return "Angle Range";
    case LayerPorts::Acceleration:
      return "Acceleration";
    case LayerPorts::SizeVariance:
      return "Size Range";
    case LayerPorts::SizeDelta:
      return "Size Delta";
    case LayerPorts::ColorChange:
      return "Color Change";
    case LayerPorts::RandomSeed:
      return "Random Seed";

    // Gradient
    case LayerPorts::Color1:
      return "Start Color";
    case LayerPorts::Color2:
      return "End Color";
    case LayerPorts::StartPosition:
      return "Start Position";
    case LayerPorts::EndPosition:
      return "End Position";
    case LayerPorts::GradientType:
      return "Type";

    // Video
    case LayerPorts::Play:
      return "Play";
    case LayerPorts::Scrub:
      return "Scrub";
    case LayerPorts::ScrubTime:
      return "Scrub Time";
    case LayerPorts::Rate:
      return "Rate";
    case LayerPorts::Loop:
      return "Loop";
    case LayerPorts::Volume:
      return "Volume";
    case LayerPorts::PlaybackType:
      return "Playback";
    case LayerPorts::URL:
      return "URL";

    // Shadow
    case LayerPorts::ShadowColor:
      return "Color";
    case LayerPorts::ShadowOpacity:
      return "Opacity";
    case LayerPorts::ShadowOffset:
      return "Offset";
    case LayerPorts::ShadowRadius:
      return "Radius";

    // Blur
    case LayerPorts::BlurRadius:
      return "Blur Radius";
    case LayerPorts::BlurSaturation:
      return "Saturation";
    case LayerPorts::BlurScale:
      return "Blur Scale";

    // Text
    case LayerPorts::CharacterSpacing:
      return "Character Spacing";
    case LayerPorts::LineHeight:
      return "Line Height";
    case LayerPorts::ParagraphSpacing:
      return "Paragraph Spacing";
    case LayerPorts::TextAlignment:
      return "Alignment";
    case LayerPorts::VerticalAlignment:
      return "Vertical Alignment";
    case LayerPorts::TextDecorator:
      return "Decoration";
    case LayerPorts::TextTransform:
      return "Transform";
    case LayerPorts::TextAttributes:
      return "Text Attributes";
    case LayerPorts::TextTruncation:
      return "Truncation";

    // Text Input
    case LayerPorts::BeginEditing:
      return "Begin Editing";
    case LayerPorts::EndEditing:
      return "End Editing";
    case LayerPorts::SetText:
      return "Set Text";
    case LayerPorts::KeyboardType:
      return "Keyboard Type";
    case LayerPorts::MultiLine:
      return "Multiline";

    // Flexbox
    case LayerPorts::FlexDirection:
      return "Direction";
    case LayerPorts::FlexAlignItems:
      return "Alignment";
    case LayerPorts::FlexMargin:
      return "Margin";
    case LayerPorts::FlexPadding:
      return "Padding";
    case LayerPorts::FlexSpacing:
      return "Spacing";
    case LayerPorts::FlexLayoutEnabled:
      return "Layout";
    case LayerPorts::FlexAlignSelf:
      return "Align Self";
    case LayerPorts::LayoutWithCapHeightBaseline:
      return "Cap & Baseline";

    // Keyframes
    case LayerPorts::VectorData:
      return "";
    case LayerPorts::KeyframesFile:
      return "";
    case LayerPorts::LottieAnimation:
      return "";

    // JavaScript Layer
    case LayerPorts::RenderLayerType:
      return "Layer Type";
    case LayerPorts::StandardShape:
      return "Shape";

    // Perspective Group
    case LayerPorts::Perspective:
      return "Perspective";
    case LayerPorts::PerspectiveOrigin:
      return "Origin";
    case LayerPorts::PerspectiveRotation:
      return "Rotation";

    // Other typed Tags
    case LayerPorts::AlternateAudio:
      return "Alternate Audio";
    case LayerPorts::AlternateColor:
      return "Alternate Color";
    case LayerPorts::AlternateEffect:
      return "Alternate Effect";
    case LayerPorts::AlternateImage:
      return "Alternate Image";
    case LayerPorts::AlternateLabel:
      return "Alternate Label";
    case LayerPorts::AlternateSound:
      return "Alternate Sound";
    case LayerPorts::AlternateText:
      return "Alternate Text";
    case LayerPorts::AlternateURL:
      return "Alternate URL";
    case LayerPorts::AlternateVideo:
      return "Alternate Video";
    case LayerPorts::Audio:
      return "Audio";
    case LayerPorts::Avatar:
      return "Avatar";
    case LayerPorts::Background:
      return "Background";
    case LayerPorts::BottomColor:
      return "Bottom Color";
    case LayerPorts::BottomImage:
      return "Bottom Image";
    case LayerPorts::BottomText:
      return "Bottom Text";
    case LayerPorts::Color:
      return "Color";
    case LayerPorts::Description:
      return "Description";
    case LayerPorts::Effect:
      return "Effect";
    case LayerPorts::Email:
      return "Email";
    case LayerPorts::EndImage:
      return "End Image";
    case LayerPorts::EndText:
      return "End Text";
    case LayerPorts::Icon:
      return "Icon";
    case LayerPorts::JSON:
      return "JSON";
    case LayerPorts::Label:
      return "Label";
    case LayerPorts::LargeImage:
      return "Large Image";
    case LayerPorts::LargeLabel:
      return "Large Label";
    case LayerPorts::LargeText:
      return "Large Text";
    case LayerPorts::Lastname:
      return "Last name";
    case LayerPorts::MediumImage:
      return "Medium Image";
    case LayerPorts::MediumLabel:
      return "Medium Label";
    case LayerPorts::MediumText:
      return "Medium Text";
    case LayerPorts::MiddleColor:
      return "Middle Color";
    case LayerPorts::MiddleImage:
      return "Middle Image";
    case LayerPorts::MiddleLabel:
      return "Middle Label";
    case LayerPorts::MiddleText:
      return "Middle Text";
    case LayerPorts::Name:
      return "Name";
    case LayerPorts::OtherAudio:
      return "Other Audio";
    case LayerPorts::OtherColor:
      return "Other Color";
    case LayerPorts::OtherEffect:
      return "Other Effect";
    case LayerPorts::OtherImage:
      return "Other Image";
    case LayerPorts::View3DImageBasedLightingEnabled:
      return "Enable";
    case LayerPorts::View3DImageBasedLightingImage:
      return "Image";
    case LayerPorts::View3DImageBasedLightingIntensity:
      return "Intensity";
    case LayerPorts::View3DImageBasedLightingShowBackground:
      return "Show Background";
    case LayerPorts::View3DFieldOfView:
      return "Field of View";
    case LayerPorts::View3DCameraNear:
      return "Near";
    case LayerPorts::View3DCameraFar:
      return "Far";
    case LayerPorts::View3DCameraProjectionType:
      return "Projection";
    case LayerPorts::View3DCameraPosition:
      return "Position";
    case LayerPorts::View3DCameraRotation:
      return "Rotation";
    case LayerPorts::Model3DOrigin:
      return "Offset";
    case LayerPorts::Model3DOriginRotation:
      return "Orientation";
    case LayerPorts::Model3DOriginScale:
      return "Scale Factor";
    case LayerPorts::Model3DOriginOrientation:
      return "Up Axis";
    case LayerPorts::Model3DAnimation:
      return "Animation";
    case LayerPorts::Setup3D:
      return "Setup";
    case LayerPorts::OtherLabel:
      return "Other Label";
    case LayerPorts::OtherSound:
      return "Other Sound";
    case LayerPorts::OtherText:
      return "Other Text";
    case LayerPorts::OtherURL:
      return "Other URL";
    case LayerPorts::OtherVideo:
      return "Other Video";
    case LayerPorts::PrimaryAudio:
      return "Primary Audio";
    case LayerPorts::PrimaryColor:
      return "Primary Color";
    case LayerPorts::PrimaryEffect:
      return "Primary Effect";
    case LayerPorts::PrimaryImage:
      return "Primary Image";
    case LayerPorts::PrimaryLabel:
      return "Primary Label";
    case LayerPorts::PrimarySound:
      return "Primary Sound";
    case LayerPorts::PrimaryText:
      return "Primary Text";
    case LayerPorts::PrimaryURL:
      return "Primary URL";
    case LayerPorts::PrimaryVideo:
      return "Primary Video";
    case LayerPorts::SecondaryAudio:
      return "Secondary Audio";
    case LayerPorts::SecondaryColor:
      return "Secondary Color";
    case LayerPorts::SecondaryEffect:
      return "Secondary Effect";
    case LayerPorts::SecondaryImage:
      return "Secondary Image";
    case LayerPorts::SecondaryLabel:
      return "Secondary Label";
    case LayerPorts::SecondarySound:
      return "Secondary Sound";
    case LayerPorts::SecondaryText:
      return "Secondary Text";
    case LayerPorts::SecondaryURL:
      return "Secondary URL";
    case LayerPorts::SecondaryVideo:
      return "Secondary Video";
    case LayerPorts::SmallImage:
      return "Small Image";
    case LayerPorts::SmallLabel:
      return "Small Label";
    case LayerPorts::SmallText:
      return "Small Text";
    case LayerPorts::Sound:
      return "Sound";
    case LayerPorts::StartImage:
      return "Start Image";
    case LayerPorts::StartText:
      return "Start Text";
    case LayerPorts::Subtitle:
      return "Subtitle";
    case LayerPorts::TertiaryAudio:
      return "Tertiary Audio";
    case LayerPorts::TertiaryColor:
      return "Tertiary Color";
    case LayerPorts::TertiaryEffect:
      return "Tertiary Effect";
    case LayerPorts::TertiaryImage:
      return "Tertiary Image";
    case LayerPorts::TertiaryLabel:
      return "Tertiary Label";
    case LayerPorts::TertiarySound:
      return "Tertiary Sound";
    case LayerPorts::TertiaryText:
      return "Tertiary Text";
    case LayerPorts::TertiaryURL:
      return "TertiaryURL";
    case LayerPorts::TertiaryVideo:
      return "Tertiary Video";
    case LayerPorts::Title:
      return "Title";
    case LayerPorts::TopColor:
      return "Top Color";
    case LayerPorts::TopImage:
      return "Top Image";
    case LayerPorts::TopText:
      return "Top Text";
    case LayerPorts::Username:
      return "Username";

    // Custom Tags
    case LayerPorts::Action:
      return "Action";
    case LayerPorts::Active:
      return "Active";
    case LayerPorts::Age:
      return "Age";
    case LayerPorts::Alternate:
      return "Alternate";
    case LayerPorts::AlternateAction:
      return "Alternate Action";
    case LayerPorts::AlternateButton:
      return "Alternate Button";
    case LayerPorts::AlternateDate:
      return "Alternate Date";
    case LayerPorts::AlternateField:
      return "Alternate Field";
    case LayerPorts::AlternateFile:
      return "Alternate File";
    case LayerPorts::Animate:
      return "Animate";
    case LayerPorts::AnimationCurve:
      return "Animation Curve";
    case LayerPorts::AspectRatio:
      return "Aspect Ratio";
    case LayerPorts::Audience:
      return "Audience";
    case LayerPorts::Bottom:
      return "Bottom";
    case LayerPorts::BottomButton:
      return "Bottom Button";
    case LayerPorts::BottomField:
      return "Bottom Field";
    case LayerPorts::Button:
      return "Button";
    case LayerPorts::Comment:
      return "Comment";
    case LayerPorts::Data:
      return "Data";
    case LayerPorts::Date:
      return "Date";
    case LayerPorts::Disabled:
      return "Disabled";
    case LayerPorts::DurationTag:
      return "Duration";
    case LayerPorts::Enabled:
      return "Enabled";
    case LayerPorts::End:
      return "End";
    case LayerPorts::EndAction:
      return "End Action";
    case LayerPorts::EndDate:
      return "End Date";
    case LayerPorts::Epoch:
      return "Epoch";
    case LayerPorts::Featured:
      return "Featured";
    case LayerPorts::Field:
      return "Field";
    case LayerPorts::File:
      return "File";
    case LayerPorts::Footer:
      return "Footer";
    case LayerPorts::Header:
      return "Header";
    case LayerPorts::Hidden:
      return "Hidden";
    case LayerPorts::Highlighted:
      return "Highlighted";
    case LayerPorts::Inactive:
      return "Inactive";
    case LayerPorts::Jump:
      return "Jump";
    case LayerPorts::Large:
      return "Large";
    case LayerPorts::LargeButton:
      return "Large Button";
    case LayerPorts::Likes:
      return "Likes";
    case LayerPorts::Location:
      return "Location";
    case LayerPorts::LoopIndex:
      return "Loop Index";
    case LayerPorts::Medium:
      return "Medium";
    case LayerPorts::MediumButton:
      return "Medium Button";
    case LayerPorts::Middle:
      return "Middle";
    case LayerPorts::MiddleButton:
      return "Middle Button";
    case LayerPorts::MiddleField:
      return "Middle Field";
    case LayerPorts::Other:
      return "Other";
    case LayerPorts::OtherAction:
      return "Other Action";
    case LayerPorts::OtherButton:
      return "Other Button";
    case LayerPorts::OtherDate:
      return "Other Date";
    case LayerPorts::OtherField:
      return "Other Field";
    case LayerPorts::OtherFile:
      return "Other File";
    case LayerPorts::Pause:
      return "Pause";
    case LayerPorts::Percent:
      return "Percent";
    case LayerPorts::Post:
      return "Post";
    case LayerPorts::Primary:
      return "Primary";
    case LayerPorts::PrimaryAction:
      return "Primary Action";
    case LayerPorts::PrimaryButton:
      return "Primary Button";
    case LayerPorts::PrimaryDate:
      return "Primary Date";
    case LayerPorts::PrimaryField:
      return "Primary Field";
    case LayerPorts::PrimaryFile:
      return "Primary File";
    case LayerPorts::Profile:
      return "Profile";
    case LayerPorts::Progress:
      return "Progress";
    case LayerPorts::Range:
      return "Range";
    case LayerPorts::Reaction:
      return "Reaction";
    case LayerPorts::ScrollPosition:
      return "Scroll Position";
    case LayerPorts::Secondary:
      return "Secondary";
    case LayerPorts::SecondaryAction:
      return "Secondary Action";
    case LayerPorts::SecondaryButton:
      return "Secondary Button";
    case LayerPorts::SecondaryDate:
      return "Secondary Date";
    case LayerPorts::SecondaryField:
      return "Secondary Field";
    case LayerPorts::SecondaryFile:
      return "Secondary File";
    case LayerPorts::Selected:
      return "Selected";
    case LayerPorts::Skip:
      return "Skip";
    case LayerPorts::Small:
      return "Small";
    case LayerPorts::SmallButton:
      return "Small Button";
    case LayerPorts::Source:
      return "Source";
    case LayerPorts::Speed:
      return "Speed";
    case LayerPorts::Start:
      return "Start";
    case LayerPorts::StartAction:
      return "Start Action";
    case LayerPorts::StartDate:
      return "Start Date";
    case LayerPorts::Status:
      return "Status";
    case LayerPorts::Stop:
      return "Stop";
    case LayerPorts::Style:
      return "Style";
    case LayerPorts::Tertiary:
      return "Tertiary";
    case LayerPorts::TertiaryAction:
      return "Tertiary Action";
    case LayerPorts::TertiaryButton:
      return "Tertiary Button";
    case LayerPorts::TertiaryDate:
      return "Tertiary Date";
    case LayerPorts::TertiaryField:
      return "Tertiary Field";
    case LayerPorts::TertiaryFile:
      return "Tertiary File";
    case LayerPorts::Timestamp:
      return "Timestamp";
    case LayerPorts::Top:
      return "Top";
    case LayerPorts::TopButton:
      return "Top Button";
    case LayerPorts::TopField:
      return "Top Field";
    case LayerPorts::BlendMode:
      return "Blend Mode";
    case LayerPorts::ContentLayerEffects:
      return "Effects";

    // Any ports not listed here get an empty display name
    default:
      return "";
  }
}

using value_type =
    boost::bimap<LayerPorts::LayerPortTag, std::string>::value_type;

// These names are automatically transformed to camelCase when used as
// JavaScript patch properties, so you should not use multiple capital letters
// in a row (i.e. "URL").
static void initializePortUniqueNames(
    boost::bimap<LayerPorts::LayerPortTag, std::string>& map) {
  folly::F14FastMap<LayerPorts::LayerPortTag, std::string> names = {
      // General
      {LayerPorts::Enable, "Enable"},
      {LayerPorts::Position, "Position"},
      {LayerPorts::PositionType, "Position Type"},
      {LayerPorts::Size, "Size"},
      {LayerPorts::Rotation, "Rotation"},
      {LayerPorts::Pivot, "Pivot"},
      {LayerPorts::BackgroundColor, "Background Color"},
      {LayerPorts::Opacity, "Opacity"},
      {LayerPorts::Image, "Image"},
      {LayerPorts::Shape, "Shape"},
      {LayerPorts::ForegroundColor, "Foreground Color"},
      {LayerPorts::Text, "Text"},
      {LayerPorts::Scale, "Scale"},
      {LayerPorts::Anchor, "Anchor"},
      {LayerPorts::FontName, "Font Name"},
      {LayerPorts::FontSize, "Font Size"},
      {LayerPorts::StrokeColor, "Stroke Color"},
      // NOTE: Nothing for 19!
      {LayerPorts::StrokeWidth, "Stroke Width"},
      {LayerPorts::StrokeStart, "Stroke Start"},
      {LayerPorts::StrokeEnd, "Stroke End"},
      {LayerPorts::Video, "Video"},
      {LayerPorts::Radius, "Radius"},
      {LayerPorts::SmoothCorners, "Smooth Corners"},
      // NOTE: Nothing for 25!
      {LayerPorts::ContentMode, "Content Mode"},
      {LayerPorts::LineCap, "Line Cap"},
      {LayerPorts::LineJoin, "Line Join"},
      {LayerPorts::MasksToBounds, "Masks To Bounds"},
      {LayerPorts::BorderPosition, "Border Position"},
      {LayerPorts::ImageReload, "Reload"},
      {LayerPorts::ImageURL, "Url"},

      {LayerPorts::LayerID, "Layer"},

      // Particle System
      {LayerPorts::Lifetime, "Lifetime"},
      {LayerPorts::BirthRate, "Birth Rate"},
      {LayerPorts::Velocity, "Velocity"},
      {LayerPorts::VelocityVariance, "Velocity Variance"},
      {LayerPorts::Angle, "Angle"},
      {LayerPorts::AngleVariance, "Angle Range"},
      {LayerPorts::Acceleration, "Acceleration"},
      {LayerPorts::SizeVariance, "Size Range"},
      {LayerPorts::SizeDelta, "Size Delta"},
      {LayerPorts::ColorChange, "Color Change"},
      {LayerPorts::RandomSeed, "RandomSeed"},

      // Gradient
      {LayerPorts::Color1, "Start Color"},
      {LayerPorts::Color2, "End Color"},
      {LayerPorts::StartPosition, "Start Position"},
      {LayerPorts::EndPosition, "End Position"},
      {LayerPorts::GradientType, "Gradient Type"},

      // Video
      {LayerPorts::Play, "Play"},
      {LayerPorts::Scrub, "Scrub"},
      {LayerPorts::ScrubTime, "Scrub Time"},
      {LayerPorts::Rate, "Rate"},
      {LayerPorts::Loop, "Loop"},
      {LayerPorts::Volume, "Volume"},
      {LayerPorts::PlaybackType, "Playback Type"},
      {LayerPorts::URL, "Url"},

      // Shadow
      {LayerPorts::ShadowColor, "Shadow Color"},
      {LayerPorts::ShadowOpacity, "Shadow Opacity"},
      {LayerPorts::ShadowOffset, "Shadow Offset"},
      {LayerPorts::ShadowRadius, "Shadow Radius"},

      // Blur
      {LayerPorts::BlurRadius, "Blur Radius"},
      {LayerPorts::BlurSaturation, "Blur Saturation"},
      {LayerPorts::BlurScale, "Blur Scale"},

      // Text
      {LayerPorts::CharacterSpacing, "Character Spacing"},
      {LayerPorts::LineHeight, "Line Height"},
      {LayerPorts::ParagraphSpacing, "Paragraph Spacing"},
      {LayerPorts::TextTruncation, "Truncation"},

      // Text Input
      {LayerPorts::BeginEditing, "Begin Editing"},
      {LayerPorts::EndEditing, "End Editing"},
      {LayerPorts::SetText, "Set Text"},
      {LayerPorts::KeyboardType, "Keyboard Type"},
      {LayerPorts::MultiLine, "Multiline"},

      // Flexbox
      {LayerPorts::FlexDirection, "Flex Direction"},
      {LayerPorts::FlexAlignItems, "Flex Align Items"},
      {LayerPorts::FlexMargin, "Flex Margin"},
      {LayerPorts::FlexPadding, "Flex Padding"},
      {LayerPorts::FlexSpacing, "Flex Spacing"},
      {LayerPorts::FlexLayoutEnabled, "Flex Layout Enabled"},
      {LayerPorts::FlexAlignSelf, "Flex Align Self"},
      {LayerPorts::LayoutWithCapHeightBaseline, "Layout Cap Height Baseline"},
      {LayerPorts::SublayerStacking, "Stack"},

      // Keyframes
      {LayerPorts::VectorData, "Vector Data"},
      {LayerPorts::LottieAnimation, "Lottie Animation"},

#if BUILD_SUPPORTS_JAVASCRIPT
      // JavaScript Layer
      {LayerPorts::RenderLayerType, "Layer Type"},
      {LayerPorts::StandardShape, "Standard Shape"},
#endif

      // Other typed Tags
      {LayerPorts::AlternateAudio, "Alternate Audio"},
      {LayerPorts::AlternateColor, "Alternate Color"},
      {LayerPorts::AlternateEffect, "Alternate Effect"},
      {LayerPorts::AlternateImage, "Alternate Image"},
      {LayerPorts::AlternateLabel, "Alternate Label"},
      {LayerPorts::AlternateSound, "Alternate Sound"},
      {LayerPorts::AlternateText, "Alternate Text"},
      {LayerPorts::AlternateURL, "Alternate URL"},
      {LayerPorts::AlternateVideo, "Alternate Video"},
      {LayerPorts::Audio, "Audio"},
      {LayerPorts::Avatar, "Avatar"},
      {LayerPorts::Background, "Background"},
      {LayerPorts::BottomColor, "Bottom Color"},
      {LayerPorts::BottomImage, "Bottom Image"},
      {LayerPorts::BottomText, "Bottom Text"},
      {LayerPorts::Color, "Color"},
      {LayerPorts::Description, "Description"},
      {LayerPorts::Effect, "Effect"},
      {LayerPorts::Email, "Email"},
      {LayerPorts::Model3DOrigin, "Model 3D Origin Offset"},
      {LayerPorts::Model3DOriginRotation, "Model 3D Origin Rotation"},
      {LayerPorts::Model3DOriginScale, "Model 3D Origin Scale"},
      {LayerPorts::Model3DOriginOrientation, "Model 3D Origin Orientation"},
      {LayerPorts::Model3DAnimation, "Model 3D Animation"},
      {LayerPorts::Model3D, "3D Model"},
      {LayerPorts::EndImage, "End Image"},
      {LayerPorts::EndText, "End Text"},
      {LayerPorts::Icon, "Icon"},
      {LayerPorts::JSON, "JSON"},
      {LayerPorts::Label, "Label"},
      {LayerPorts::LargeImage, "Large Image"},
      {LayerPorts::LargeLabel, "Large Label"},
      {LayerPorts::LargeText, "Large Text"},
      {LayerPorts::Lastname, "Last name"},
      {LayerPorts::MediumImage, "Medium Image"},
      {LayerPorts::MediumLabel, "Medium Label"},
      {LayerPorts::MediumText, "Medium Text"},
      {LayerPorts::MiddleColor, "Middle Color"},
      {LayerPorts::MiddleImage, "Middle Image"},
      {LayerPorts::MiddleLabel, "Middle Label"},
      {LayerPorts::MiddleText, "Middle Text"},
      {LayerPorts::Name, "Name"},
      {LayerPorts::OtherAudio, "Other Audio"},
      {LayerPorts::OtherColor, "Other Color"},
      {LayerPorts::OtherEffect, "Other Effect"},
      {LayerPorts::OtherImage, "Other Image"},
      {LayerPorts::OtherLabel, "Other Label"},
      {LayerPorts::OtherSound, "Other Sound"},
      {LayerPorts::OtherText, "Other Text"},
      {LayerPorts::OtherURL, "Other URL"},
      {LayerPorts::OtherVideo, "Other Video"},
      {LayerPorts::PrimaryAudio, "Primary Audio"},
      {LayerPorts::PrimaryColor, "Primary Color"},
      {LayerPorts::PrimaryEffect, "Primary Effect"},
      {LayerPorts::PrimaryImage, "Primary Image"},
      {LayerPorts::PrimaryLabel, "Primary Label"},
      {LayerPorts::PrimarySound, "Primary Sound"},
      {LayerPorts::PrimaryText, "Primary Text"},
      {LayerPorts::PrimaryURL, "Primary URL"},
      {LayerPorts::PrimaryVideo, "Primary Video"},
      {LayerPorts::SecondaryAudio, "Secondary Audio"},
      {LayerPorts::SecondaryColor, "Secondary Color"},
      {LayerPorts::SecondaryEffect, "Secondary Effect"},
      {LayerPorts::SecondaryImage, "Secondary Image"},
      {LayerPorts::SecondaryLabel, "Secondary Label"},
      {LayerPorts::SecondarySound, "Secondary Sound"},
      {LayerPorts::SecondaryText, "Secondary Text"},
      {LayerPorts::SecondaryURL, "Secondary URL"},
      {LayerPorts::SecondaryVideo, "Secondary Video"},
      {LayerPorts::SmallImage, "Small Image"},
      {LayerPorts::SmallLabel, "Small Label"},
      {LayerPorts::SmallText, "Small Text"},
      {LayerPorts::Sound, "Sound"},
      {LayerPorts::StartImage, "Start Image"},
      {LayerPorts::StartText, "Start Text"},
      {LayerPorts::Subtitle, "Subtitle"},
      {LayerPorts::TertiaryAudio, "Tertiary Audio"},
      {LayerPorts::TertiaryColor, "Tertiary Color"},
      {LayerPorts::TertiaryEffect, "Tertiary Effect"},
      {LayerPorts::TertiaryImage, "Tertiary Image"},
      {LayerPorts::TertiaryLabel, "Tertiary Label"},
      {LayerPorts::TertiarySound, "Tertiary Sound"},
      {LayerPorts::TertiaryText, "Tertiary Text"},
      {LayerPorts::TertiaryURL, "TertiaryURL"},
      {LayerPorts::TertiaryVideo, "Tertiary Video"},
      {LayerPorts::Title, "Title"},
      {LayerPorts::TopColor, "Top Color"},
      {LayerPorts::TopImage, "Top Image"},
      {LayerPorts::TopText, "Top Text"},
      {LayerPorts::Username, "Username"},

      // Custom Tags
      {LayerPorts::Action, "Action"},
      {LayerPorts::Active, "Active"},
      {LayerPorts::Age, "Age"},
      {LayerPorts::Alternate, "Alternate"},
      {LayerPorts::AlternateAction, "Alternate Action"},
      {LayerPorts::AlternateButton, "Alternate Button"},
      {LayerPorts::AlternateDate, "Alternate Date"},
      {LayerPorts::AlternateField, "Alternate Field"},
      {LayerPorts::AlternateFile, "Alternate File"},
      {LayerPorts::Animate, "Animate"},
      {LayerPorts::AnimationCurve, "Animation Curve"},
      {LayerPorts::AspectRatio, "Aspect Ratio"},
      {LayerPorts::Audience, "Audience"},
      {LayerPorts::Bottom, "Bottom"},
      {LayerPorts::BottomButton, "Bottom Button"},
      {LayerPorts::BottomField, "Bottom Field"},
      {LayerPorts::Button, "Button"},
      {LayerPorts::Comment, "Comment"},
      {LayerPorts::Data, "Data"},
      {LayerPorts::Date, "Date"},
      {LayerPorts::Disabled, "Disabled"},
      {LayerPorts::DurationTag, "Duration"},
      {LayerPorts::Enabled, "Enabled"},
      {LayerPorts::End, "End"},
      {LayerPorts::EndAction, "End Action"},
      {LayerPorts::EndDate, "End Date"},
      {LayerPorts::Epoch, "Epoch"},
      {LayerPorts::Featured, "Featured"},
      {LayerPorts::Field, "Field"},
      {LayerPorts::File, "File"},
      {LayerPorts::Footer, "Footer"},
      {LayerPorts::Header, "Header"},
      {LayerPorts::Hidden, "Hidden"},
      {LayerPorts::Highlighted, "Highlighted"},
      {LayerPorts::Inactive, "Inactive"},
      {LayerPorts::Jump, "Jump"},
      {LayerPorts::Large, "Large"},
      {LayerPorts::LargeButton, "Large Button"},
      {LayerPorts::Likes, "Likes"},
      {LayerPorts::Location, "Location"},
      {LayerPorts::LoopIndex, "Loop Index"},
      {LayerPorts::Medium, "Medium"},
      {LayerPorts::MediumButton, "Medium Button"},
      {LayerPorts::Middle, "Middle"},
      {LayerPorts::MiddleButton, "Middle Button"},
      {LayerPorts::MiddleField, "Middle Field"},
      {LayerPorts::Other, "Other"},
      {LayerPorts::OtherAction, "Other Action"},
      {LayerPorts::OtherButton, "Other Button"},
      {LayerPorts::OtherDate, "Other Date"},
      {LayerPorts::OtherField, "Other Field"},
      {LayerPorts::OtherFile, "Other File"},
      {LayerPorts::Pause, "Pause"},
      {LayerPorts::Percent, "Percent"},
      {LayerPorts::Post, "Post"},
      {LayerPorts::Primary, "Primary"},
      {LayerPorts::PrimaryAction, "Primary Action"},
      {LayerPorts::PrimaryButton, "Primary Button"},
      {LayerPorts::PrimaryDate, "Primary Date"},
      {LayerPorts::PrimaryField, "Primary Field"},
      {LayerPorts::PrimaryFile, "Primary File"},
      {LayerPorts::Profile, "Profile"},
      {LayerPorts::Progress, "Progress"},
      {LayerPorts::Range, "Range"},
      {LayerPorts::Reaction, "Reaction"},
      {LayerPorts::ScrollPosition, "Scroll Position"},
      {LayerPorts::Secondary, "Secondary"},
      {LayerPorts::SecondaryAction, "Secondary Action"},
      {LayerPorts::SecondaryButton, "Secondary Button"},
      {LayerPorts::SecondaryDate, "Secondary Date"},
      {LayerPorts::SecondaryField, "Secondary Field"},
      {LayerPorts::SecondaryFile, "Secondary File"},
      {LayerPorts::Selected, "Selected"},
      {LayerPorts::Skip, "Skip"},
      {LayerPorts::Small, "Small"},
      {LayerPorts::SmallButton, "Small Button"},
      {LayerPorts::Source, "Source"},
      {LayerPorts::Speed, "Speed"},
      {LayerPorts::Start, "Start"},
      {LayerPorts::StartAction, "Start Action"},
      {LayerPorts::StartDate, "Start Date"},
      {LayerPorts::Status, "Status"},
      {LayerPorts::Stop, "Stop"},
      {LayerPorts::Style, "Style"},
      {LayerPorts::Tertiary, "Tertiary"},
      {LayerPorts::TertiaryAction, "Tertiary Action"},
      {LayerPorts::TertiaryButton, "Tertiary Button"},
      {LayerPorts::TertiaryDate, "Tertiary Date"},
      {LayerPorts::TertiaryField, "Tertiary Field"},
      {LayerPorts::TertiaryFile, "Tertiary File"},
      {LayerPorts::Timestamp, "Timestamp"},
      {LayerPorts::Top, "Top"},
      {LayerPorts::TopButton, "Top Button"},
      {LayerPorts::TopField, "Top Field"},
      {LayerPorts::BlendMode, "Blend Mode"},
      {LayerPorts::ContentLayerEffects, "Effects"},
  };
  for (auto iter = names.begin(); iter != names.end(); iter++) {
    LayerPorts::LayerPortTag tag = iter->first;
    std::string str = iter->second;
    map.insert(value_type(tag, str));
  }
}

const boost::bimap<LayerPorts::LayerPortTag, std::string>&
layerPortUniqueNamesMap() {
  static boost::bimap<LayerPorts::LayerPortTag, std::string> map;

  static std::once_flag t;
  std::call_once(t, [&]() { initializePortUniqueNames(map); });

  return map;
}

LayerPortInfo infoForLayerPort(LayerPorts::LayerPortTag tag) {
  std::string uniqueName;
  auto iter = layerPortUniqueNamesMap().left.find(tag);
  if (iter != layerPortUniqueNamesMap().left.end()) {
    uniqueName = iter->second;
  }
  return LayerPortInfo{
      .tag = tag,
      .typeInfo = typeInfoForLayerPort(tag),
      .displayName = displayNameForLayerPort(tag),
      .uniqueName = uniqueName,
  };
}

bool layerPortIsCustomTag(LayerPorts::LayerPortTag tag) {
  return tag > LayerPorts::LayerPortTag::Max;
}
} // namespace diamond::engine
