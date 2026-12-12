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

#include "type_info.h"

namespace diamond::engine {
TypeInfo::TypeInfo(
    const Type type,
    const Subtype subtype,
    const MinimumValue minimumValue,
    const MaximumValue maximumValue,
    const AutoSentinelValue autoSentinelValue,
    std::vector<uint8_t> dependencyVec)
    : type(type),
      subtype(subtype),
      minimumValue(std::move(minimumValue.value)),
      maximumValue(std::move(maximumValue.value)),
      autoSentinelValue(std::move(autoSentinelValue.value)),
      dependencyVector(std::move(dependencyVec)) {}

#pragma mark - Equality

bool TypeInfo::operator==(const TypeInfo& other) const {
  return type == other.type && subtype == other.subtype &&
      minimumValue == other.minimumValue &&
      maximumValue == other.maximumValue &&
      autoSentinelValue == other.autoSentinelValue &&
      dependencyVector == other.dependencyVector;
}

bool TypeInfo::operator!=(const TypeInfo& other) const {
  return !(*this == other);
}

#pragma mark - Helpers

/// Helper to grab the minimum or maximum value to use for the specified type,
/// if it needs to be used.
template <typename T>
static const std::optional<Value>& _castValueToTypeHelper(
    const Type type,
    const Value& value,
    const TypeInfo& typeInfo) {
  static const std::optional<Value> nullResult = std::nullopt;
  if (typeInfo.type == type) {
    if (const auto& minimumValue = typeInfo.minimumValue;
        minimumValue.has_value() && T(value) < T(*minimumValue)) {
      return minimumValue;
    } else if (const auto& maximumValue = typeInfo.maximumValue;
               maximumValue.has_value() && T(value) > T(*maximumValue)) {
      return maximumValue;
    }
  }
  return nullResult;
}

bool shouldCastValueToType(const Value& value, const TypeInfo& typeInfo) {
  if (const auto& floatResult =
          _castValueToTypeHelper<Float>(Type::FLOAT, value, typeInfo);
      floatResult.has_value()) {
    return true;
  } else if (const auto& integerResult = _castValueToTypeHelper<Integer>(
                 Type::INTEGER, value, typeInfo);
             integerResult.has_value()) {
    return true;
  }
  return false;
}

const Value& castValueToType(const Value& value, const TypeInfo& typeInfo) {
  if (const auto& floatResult =
          _castValueToTypeHelper<Float>(Type::FLOAT, value, typeInfo);
      floatResult.has_value()) {
    return floatResult.value();
  } else if (const auto& integerResult = _castValueToTypeHelper<Integer>(
                 Type::INTEGER, value, typeInfo);
             integerResult.has_value()) {
    return integerResult.value();
  }
  return value;
}

std::string portNameForTypeInfo(const TypeInfo& typeInfo, const bool looped) {
  switch (typeInfo.type) {
    case Type::INTEGER:
      return looped ? "Numbers" : "Number";
    case Type::FLOAT:
      return looped ? "Numbers" : "Number";
    case Type::VEC2:
      return looped ? "Positions" : "Position";
    case Type::VEC3:
      return looped ? "3D Points" : "Point 3D";
    case Type::VEC4:
      if (typeInfo.subtype == to_underlying(SubtypeFloat::Edges)) {
        return "Edges";
      } else if (
          typeInfo.subtype == to_underlying(SubtypeFloat::CornerRadius)) {
        return "Corner Radius";
      } else {
        return looped ? "4D Points" : "Point 4D";
      }
    case Type::BOOLEAN:
      if (typeInfo.subtype == to_underlying(SubtypeBool::Pulse)) {
        return looped ? "Pulses" : "Pulse";
      } else {
        return looped ? "Booleans" : "Boolean";
      }
    case Type::IMAGE:
      return looped ? "Images" : "Image";
    case Type::DATAFILE:
      return looped ? "Data files" : "Data file";
    case Type::SCRIPT:
      return looped ? "Scripts" : "Script";
    case Type::VIDEO:
      return looped ? "Videos" : "Video";
    case Type::SOUND:
      return looped ? "Sounds" : "Sound";
    case Type::KEYFRAMES:
      return looped ? "Keyframes" : "Keyframie";
    case Type::PHOTO_LIBRARY_ASSET:
      return looped ? "Photo library assets" : "Photo library asset";
    case Type::SPARK_EFFECT:
      return looped ? "Spark Effects" : "Spark Effect";
    case Type::LOTTIE_ANIMATION:
      return looped ? "Lottie Animations" : "Lottie Animation";
    case Type::LAYER_EFFECTS:
      return "Layer Effects";
    case Type::PATH:
      return looped ? "Paths" : "Path";
    case Type::PATCH_INDEX_PATH:
      if (typeInfo.subtype ==
          to_underlying(SubtypePatchIndexPath::Connection)) {
        return looped ? "Connections" : "Connection";
      } else {
        return looped ? "Patches" : "Patch";
      }
    case Type::STRING:
      return looped ? "Texts" : "Text";
    case Type::UNSTRUCTURED:
      if (typeInfo.subtype == to_underlying(SubtypeUnstructured::LayerID)) {
        return looped ? "Layers" : "Layer";
      } else {
        return "JSON";
      }
    case Type::DIMENSION:
      return looped ? "Sizes" : "Size";
    case Type::DIMENSION_VEC2:
      return looped ? "Size Axes" : "Size Axis";
    case Type::SPACING:
      return looped ? "Spacings" : "Spacing";
    case Type::SPACING_VEC2:
      return looped ? "Space Axes" : "Space Axis";
    case Type::TEXT_ATTRIBUTES:
      return "Text Attributes";
    case Type::RAW_DATA:
      return "Raw Data";
    case Type::MODEL_3D:
      return looped ? "3D Models" : "3D Model";
    case Type::COLOR:
      return looped ? "Colors" : "Color";
  }
}

const TypeInfo& nullTypeInfo(void) {
  static const TypeInfo s;
  return s;
}

template <typename T>
static Float _resolveSingleComponentFromDependencyVector(
    const T& floatVec,
    const uint8_t component,
    const TypeInfo& typeInfo) {
  const auto& dependencyVector = typeInfo.dependencyVector;
  const Float sentinel = *(typeInfo.autoSentinelValue);
  const Float val = floatVec.valueForComponent(component);

  // If this component depends on another component, then return the
  // value for that component instead.
  if (dependencyVector.size() > component &&
      dependencyVector[component] != component &&
      diamond::math::FloatsEqual(sentinel, val)) {
    return _resolveSingleComponentFromDependencyVector(
        floatVec, dependencyVector[component], typeInfo);
  }

  return val;
}

Value resolveVectorDependency(const Value& val, const TypeInfo& typeInfo) {
  const auto& dependencyVector = typeInfo.dependencyVector;
  if (dependencyVector.size() == 4) {
    const FloatVec4 floatVec = val;
    return Value(
        FloatVec4{
            _resolveSingleComponentFromDependencyVector(floatVec, 0, typeInfo),
            _resolveSingleComponentFromDependencyVector(floatVec, 1, typeInfo),
            _resolveSingleComponentFromDependencyVector(floatVec, 2, typeInfo),
            _resolveSingleComponentFromDependencyVector(floatVec, 3, typeInfo),
        });
  } else if (dependencyVector.size() == 3) {
    const FloatVec3 floatVec = val;
    return Value(
        FloatVec3{
            _resolveSingleComponentFromDependencyVector(floatVec, 0, typeInfo),
            _resolveSingleComponentFromDependencyVector(floatVec, 1, typeInfo),
            _resolveSingleComponentFromDependencyVector(
                floatVec, 2, typeInfo)});
  } else if (dependencyVector.size() == 2) {
    const FloatVec2 floatVec = val;
    return Value(
        FloatVec2{
            _resolveSingleComponentFromDependencyVector(floatVec, 0, typeInfo),
            _resolveSingleComponentFromDependencyVector(
                floatVec, 1, typeInfo)});
  }
  return val;
}

} // namespace diamond::engine
