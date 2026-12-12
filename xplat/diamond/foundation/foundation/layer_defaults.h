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

#include <diamond/foundation/render_layer_enums.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine::LayerDefaults {
// GENERAL
inline const Value ENABLE = true;
inline const Value OPACITY = 1.0;
inline const Value ANCHOR = (FloatVec2){0.0, 0.0};
inline const Value POSITION = (FloatVec3){};
inline const Value POSITION_TYPE = (Integer)PositionType::RELATIVE;
inline const Value Z_INDEX = Integer(0);
inline const Value PIVOT = (FloatVec3){0.5, 0.5, 0.0};
inline const Value ROTATION = (FloatVec3){};
inline const Value SCALE = (FloatVec3){1., -10000, -10000};
inline const Value SCALAR_SIZE = 300;
inline const Value RADIUS = (FloatVec4){0, -10000, -10000, -10000};
inline const Value MASK_TO_BOUNDS = true;
inline const ContentMode CONTENT_MODE_ENUM = ContentMode::RESIZE_ASPECT_FILL;
inline const Value CONTENT_MODE = (Integer)CONTENT_MODE_ENUM;
inline const Value LINE_CAP = Integer(LineCap::Butt);
inline const Value BLEND_MODE = Integer(BlendMode::Normal);
inline const Value LINE_JOIN = Integer(LineJoin::Miter);
inline const Value BORDER_POSITION = Integer(BorderPosition::Center);
inline const Value START_COLOR = GradientColor({0, 0, 0, 1});
inline const Value END_COLOR = GradientColor({1, 1, 1, 1});
inline const Value START_POSITION = (FloatVec2){0.5, 0};
inline const Value END_POSITION = (FloatVec2){0.5, 1};
inline const Value STROKE_START = 0.0;
inline const Value STROKE_END = 1.0;
inline const Value GRADIENT_TYPE = (Integer)GradientType::LINEAR;
inline const Value FALSEY = false;
inline const Value SMOOTH_CORNERS = false;

inline const Value UNKNOWN_TIME = 0.0;
inline const Value UNKNOWN_RANGE = Integer(0);
inline const Value UNKNOWN_SIZE = FloatVec2{0.0, 0.0};
inline const Value UNKNOWN_IMAGE = Value::Image(IDInvalid);
inline const Value UNKNOWN_VIDEO = Value::Video(IDInvalid);
inline const Value UNKNOWN_KF2 = Value::Keyframes(IDInvalid);
inline const Value UNKNOWN_PARENT = Unstructured(IDInvalid);
inline const Value UNKNOWN_LOTTIE = Value::LottieAnimation(IDInvalid);

// MEDIA
inline const Value PLAY = true;
inline const Value SCRUB = false;
inline const Value SCRUB_TIME = 0.0;
inline const Value RATE = 1.0;
inline const Value LOOP = true;
inline const Value VOLUME = 1.0;
inline const Value PLAYBACK_TYPE = (Integer)VideoPlaybackType::ASYNCHRONOUS;

// TEXT
// The font port is UNSTRUCTURED(Font); a static font is a bare string value, so
// wrap the default name as an Unstructured string to keep the default's type
// consistent with the port.
inline const Value FONT_NAME = Unstructured("System-Regular");
inline const Value FONT_SIZE = 14.0;
inline const Value CHARACTER_SPACING = -10000;
inline const Value TEXT_DECORATOR = (Integer)TextDecoratorStyle::None;
inline const Value TEXT_TRANSFORM = (Integer)TextTransformType::None;
inline const Value LINE_HEIGHT = 0.0;
inline const Value PARAGRAPH_SPACING = 0.0;
inline const Value TEXT_ALIGNMENT = (Integer)TextAlignment::LEFT;
inline const Value VERTICAL_ALIGNMENT = (Integer)VerticalAlignment::TOP;
inline const Value EMPTY_STRING = "";
inline const Value TEXT = "Text";
inline const Value TEX_INPUT_EDITING = false;
inline const Value TEXT_TRUNCATION = (Integer)TextTruncation::None;

// SHADOW
inline const Value SHADOW_COLOR = GradientColor({0, 0, 0, 1});
inline const Value SHADOW_OFFSET = (FloatVec2){0, 0};
inline const Value SHADOW_OPACITY = 0;
inline const Value SHADOW_RADIUS = 1;

// LAYOUT
inline const Value FLEX_DIRECTION = (Integer)FlexDirection::COLUMN;
inline const Value FLEX_SPACING = SpacingVec2Make(0, 0);
inline const Value FLEX_ALIGN_SELF = (Integer)FlexAlignSelf::AUTO;
inline const Value FLEX_PADDING = (FloatVec4){0, 0, 0, 0};
inline const Value FLEX_MARGIN = (FloatVec4){0, 0, 0, 0};
inline const Value FLEX_ALIGN_ITEMS = (FloatVec2){0, 0};
inline const Value LAYOUT_WITH_CAP_HEIGHT_BASELINE = false;
inline const Value SUBLAYER_STACKING = (Integer)SublayerStacking::FirstOnTop;

// BLUR
inline const Value BLUR_RADIUS = 20.0;
inline const Float BLUR_RADIUS_MIN = 0.0;
inline const Float BLUR_RADIUS_MAX = 80.;
inline const Value BLUR_SCALE = 1;
inline const Value BLUR_SATURATION = 1.8;
inline const Float BLUR_SATURATION_MIN = 0.0;
inline const Float BLUR_SATURATION_MAX = 4.0;

inline const GradientColor SHAPE_COLOR = GradientColor({1, 0, 0, 1});
inline const GradientColor TEXT_STROKE_COLOR = GradientColor({0, 0, 0, 1});
inline const GradientColor STROKE_COLOR = GradientColor({0, 0, 0, 1});
inline const GradientColor TEXT_COLOR = GradientColor({0, 0, 0, 1});
inline const GradientColor TEXT_INPUT_COLOR = GradientColor({1, 1, 1, 1});
inline const GradientColor UNKNOWN_COLOR = GradientColor({0, 0, 0, 0});

inline const GradientColor LAYOUT_PLACEHOLDER_FILL =
    GradientColor({.886, .682, .8, 1.});
inline const GradientColor LAYOUT_PLACEHOLDER_BORDER =
    GradientColor({1., .501, .725, 1.});
inline const Value LAYOUT_PLACEHOLDER_STROKE = 2.;
inline const Value LAYOUT_PLACEHOLDER_OPACITY = 0.65;
inline const Float LAYOUT_PLACEHOLDER_SIZE = 20.;

inline const FloatVec2 TEXT_STYLE_POSITION = FloatVec2{0.0, 0.0};
inline const FloatVec2 TEXT_STYLE_SIZE = FloatVec2{100.0, 100.0};

inline const Float TEXT_STROKE_WIDTH = 0;
inline const Float STROKE_WIDTH = 0;
inline const Float RANGE_START_MIN = 0;
inline const Float RANGE_LENGTH_MIN = 0;
inline const Float TEXT_STYLE_RADIUS = 10.;

inline const bool TRANSPARENCY = false;

namespace Categories {
inline const std::string TRANSFORM = "Transform";
inline const std::string PLAYBACK = "Playback";
inline const std::string TYPOGRAPHY = "Typography";
inline const std::string STROKE = "Stroke";
inline const std::string SHADOW = "Shadow";
inline const std::string LAYOUT = "Layout";
inline const std::string DATA = "Data";
inline const std::string SUBLAYERS = "Sublayers";
inline const std::string FILTERS = "Filters";
inline const std::string CONTENT = "Content";
inline const std::string PERSPECTIVE = "Perspective";
} // namespace Categories

// Perspective Group
inline const Value PERSPECTIVE = 500.0;
inline const Value PERSPECTIVE_ORIGIN = FloatVec3{0.0, 0.0, 0.0};
inline const Value PERSPECTIVE_ROTATION = FloatVec3{0.0, 0.0, 0.0};

namespace ParticleSystem {
inline const Value SIZE_VARIANCE = 0.5;
inline const Value SIZE_DELTA = -0.01;
inline const Value COLOR_END = GradientColor({0, 0, 0, -1});
inline const Value LIFE_TIME = 2.0;
inline const Value BIRTH_RATE = 50.0;
inline const Value VELOCITY = 200;
inline const Value VELOCITY_VARIANCE = 50.0;
inline const Value ANGLE = 90.0;
inline const Value ANGLE_VARIANCE = 45.0;
inline const Value ACCELERATION = FloatVec3{0, 100.0, 0};
inline const GradientColor COLOR_START = GradientColor({1.0, 1.0, 1.0, 1.0});
inline const Value RANDOM_SEED = 0;
} // namespace ParticleSystem
} // namespace diamond::engine::LayerDefaults
