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

#include "type_info_helpers.h"

#include <diamond/foundation/builtins.h>
#include <diamond/foundation/graph.h>

namespace diamond::engine {

TypeInfo typeInfoForPatch(const Patch& p) {
  // First, check if any input ports indicate type variance
  const auto& inputs = p.inputs;
  for (const auto& input : p.inputs) {
    if (input.isVariant()) {
      return input.typeInfo;
    }
  }

  // Second, check if any output ports indicate type variance
  const auto& outputs = p.outputs;
  for (const auto& output : outputs) {
    if (output.isVariant()) {
      return output.typeInfo;
    }
  }

  if (!inputs.empty() &&
      (p.builtin == Builtin::SAMPLE_HOLD ||
       p.builtin == Builtin::CLASSIC_ANIMATION ||
       p.builtin == Builtin::BOUNCY || p.builtin == Builtin::SOUND_PLAYER)) {
    // Some patches were not initially type-variant, but their type variance is
    // on their first input port, but old copies will not have isVariant
    // specified in editorData.
    return inputs.front().typeInfo;
  } else if (!outputs.empty() && p.builtin == Builtin::MICROPHONE) {
    // Some patches were not initially type-variant, but their type variance is
    // on their first output port, but old copies will not have isVariant
    // specified in editorData.
    return outputs.front().typeInfo;
  } else if (!outputs.empty() && p.hasVariableOutputCount()) {
    // If this patch has output count variance, then default to the last output
    // port.
    return outputs.back().typeInfo;
  } else if (
      !inputs.empty() &&
      (!isLayerBuiltin(p.builtin) || p.hasVariableInputCount())) {
    // If we have inputs and are not a layer or have variable input count, then
    // assume the last input port. We avoid this for layers so that they will
    // all just have the default type of FLOAT and not whatever port was added
    // last.
    return inputs.back().typeInfo;
  }

  // Finally, default to a simple float if we cannot figure it out.
  static TypeInfo simpleFloatTypeInfo = {Type::FLOAT};
  return simpleFloatTypeInfo;
};

std::string typeInfoSubtypeName(
    const TypeInfo& typeInfo,
    const std::string& noSubtypeName) {
  switch (typeInfo.type) {
    case Type::FLOAT:
    case Type::VEC2:
    case Type::VEC3:
    case Type::VEC4:
      return std::string(
          EnumNameSubtypeFloat(static_cast<SubtypeFloat>(typeInfo.subtype)));

    case Type::BOOLEAN:
      return std::string(
          EnumNameSubtypeBool(static_cast<SubtypeBool>(typeInfo.subtype)));

    case Type::INTEGER:
      return std::string(EnumNameSubtypeInteger(
          static_cast<SubtypeInteger>(typeInfo.subtype)));

    case Type::STRING:
      return std::string(
          EnumNameSubtypeString(static_cast<SubtypeString>(typeInfo.subtype)));

    case Type::UNSTRUCTURED:
      return std::string(EnumNameSubtypeUnstructured(
          static_cast<SubtypeUnstructured>(typeInfo.subtype)));

    case Type::PATCH_INDEX_PATH:
      return std::string(EnumNameSubtypePatchIndexPath(
          static_cast<SubtypePatchIndexPath>(typeInfo.subtype)));

    case Type::IMAGE:
    case Type::VIDEO:
    case Type::SOUND:
    case Type::PATH:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::KEYFRAMES:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::SPARK_EFFECT:
    case Type::LAYER_EFFECTS:
    case Type::LOTTIE_ANIMATION:
    case Type::RAW_DATA:
    case Type::MODEL_3D:
    case Type::COLOR:
      return noSubtypeName;
  }
}

} // namespace diamond::engine
