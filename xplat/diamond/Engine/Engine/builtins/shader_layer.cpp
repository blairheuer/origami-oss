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

#include "shader_layer.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/layer_ports.h>
#include "../util/layer_port_creation.h"

namespace diamond::engine {

namespace {

// Default SKSL shader code for new Shader Layers
constexpr std::string_view kDefaultShaderCode = R"(// SKSL Shader
// Standard uniforms:
//   iResolution = Layer size in pixels (width, height, 0)

half4 main(float2 fragCoord) {
  // Normalize coordinates to 0-1 range
  float2 uv = fragCoord/iResolution.xy;
  return half4(uv, 0, 1);
}
)";

Port makeHiddenStringPort(
    LayerPorts::LayerPortTag tag,
    const std::string& name,
    std::string_view defaultValue = "") {
  return Port{
      .name = name,
      .tag = tag,
      .typeInfo = TypeInfo(Type::STRING),
      .defaultValue = Value{String{std::string(defaultValue)}},
      .editorData =
          PortEditorData{
              .hidden = true,
          },
  };
}

} // namespace

std::vector<Patch> ShaderLayerPatch::prototypePatches() const {
  Array<Port> inputs;
  if (preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Hidden shader source ports
        makeHiddenStringPort(
            LayerPorts::SHADER_SKSL_SOURCE,
            "_skslShaderSource",
            kDefaultShaderCode),
        makeHiddenStringPort(
            LayerPorts::SHADER_METAL_SOURCE, "_metalShaderSource"),
        makeHiddenStringPort(LayerPorts::SHADER_UNIFORMS, "_shaderUniforms"),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Hidden shader source ports
        makeHiddenStringPort(
            LayerPorts::SHADER_SKSL_SOURCE,
            "_skslShaderSource",
            kDefaultShaderCode),
        makeHiddenStringPort(
            LayerPorts::SHADER_METAL_SOURCE, "_metalShaderSource"),
        makeHiddenStringPort(LayerPorts::SHADER_UNIFORMS, "_shaderUniforms"),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::SHADER_LAYER,
          .name = "Shader",
          .prototype = "builtin.layer.shader",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryBasics,
                      }},
      },
  };
}

} // namespace diamond::engine
