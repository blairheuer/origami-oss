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

#include <diamond/foundation/client_buttons_generated.h>
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/face_generated.h>
#include <diamond/foundation/game_controller_generated.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/optional_schema_helpers.h>
#include <diamond/foundation/optionals_generated.h>
#include <diamond/foundation/render_browser_generated.h>
#include <diamond/foundation/render_capture_generated.h>
#include <diamond/foundation/render_haptic_generated.h>
#include <diamond/foundation/render_layer_generated.h>
#include <diamond/foundation/render_motion_generated.h>
#include <diamond/foundation/render_sound_generated.h>
#include <diamond/foundation/render_text_input_generated.h>
#include <diamond/foundation/resource_generated.h>
#include <diamond/foundation/timed_asset_info_generated.h>
#include <diamond/foundation/touch_generated.h>
#include <diamond/foundation/type_info_generated.h>
#include <diamond/foundation/unstructured_generated.h>
#include <diamond/foundation/unstructured_schema_helpers.h>
#include <diamond/foundation/value_schema_helpers.h>
#include <diamond/foundation/wire_compositions_generated.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>

// We define the basic serialization / deserialization process here, and when we
// want to expose a specific type function, we just instantiate these

namespace diamond {
template <typename T>
bool serializeHelper(const T& input, size_t& outBytes, unsigned char*& outBuf) {
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, input));

  void* tempBuffer = malloc(builder.GetSize());
  memcpy(tempBuffer, builder.GetBufferPointer(), builder.GetSize());

  outBuf = (unsigned char*)tempBuffer;
  outBytes = builder.GetSize();
  return true;
}

template <typename T, typename C>
bool deserializeHelper(T& output, size_t inBytes, const unsigned char* inBuf) {
  output = unpack(dflatbuffers::GetRoot<C>(inBuf));
  return true;
}
} // namespace diamond
