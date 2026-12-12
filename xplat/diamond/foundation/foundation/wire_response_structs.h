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

#include <memory>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/mouse_cursor_generated.h>
#include <diamond/foundation/render_state.h>
#include <diamond/foundation/render_state_generated.h>
#include <diamond/foundation/render_text_input_generated.h>
#include <diamond/foundation/renderer_browser.h>
#include <diamond/foundation/renderer_text_input.h>
#include <diamond/foundation/resource_generated.h>

namespace diamond::engine {
struct WireGetLayersResponse {
  // Serialized with Flatbuffers
  RendererBrowserInfo info = {};
  RendererTextInputStatus textInput = {};
  int64_t engineFrameNumber = 0;
  DeviceOrientationState deviceOrientationState = {};
  RenderState renderState = {};
  MouseCursorInfo mouseCursorInfo = {};
  std::optional<RenderLayersDiff> renderLayerDiff = std::nullopt;
  // Custom for local responses
  std::shared_ptr<const RenderState> renderStatePtr = nullptr;

  const RenderState& getRenderState(void) const {
    return renderStatePtr ? *(renderStatePtr.get()) : renderState;
  }
};

struct WireEditorGetLayersResponse {
  // Serialized with Flatbuffers
  RenderState renderState = {};
  // Custom for local responses
  std::shared_ptr<const RenderState> renderStatePtr = nullptr;
};

struct WireGetResourceResponse {
  diamond::engine::WireResourceType type =
      diamond::engine::WireResourceType::IMAGE;
  ID opaque = 0;
  UInteger resourceSize = 0;
  diamond::engine::ImageResourceData image;
  diamond::engine::VideoResourceData video;
  diamond::engine::SoundResourceData sound;
  diamond::engine::KeyframesResourceData keyframes;
  diamond::engine::LottieAnimationResourceData lottie;
  diamond::engine::Model3DResourceData model;

  engine::ResourceFile resourceFile() const {
    // TODO(7505856): Should have an interface on resources to avoid having to
    // do this switch to get the file.
    engine::ResourceFile file;
    switch (type) {
      case engine::WireResourceType::IMAGE:
        return image.file;
      case engine::WireResourceType::VIDEO:
        return video.file;
      case engine::WireResourceType::SOUND:
        return sound.file;
      case engine::WireResourceType::KEYFRAMES:
        return keyframes.file;
      case engine::WireResourceType::SPARK_EFFECT:
        return {};
      case engine::WireResourceType::LOTTIE_ANIMATION:
        return lottie.file;
      case engine::WireResourceType::MODEL_3D:
        return model.file;
      case engine::WireResourceType::DATA_FILE:
      case engine::WireResourceType::SCRIPT:
        DEReportCStringWarning("Bad resource file type");
        return {};
    }
  }
};
} // namespace diamond::engine
