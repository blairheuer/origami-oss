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

#include <map>
#include <vector>

#include <diamond/foundation/RawData_flatbuffers.h>
#include <diamond/foundation/dimension_generated.h>
#include <diamond/foundation/gradient_color_generated.h>
#include <diamond/foundation/path.h>
#include <diamond/foundation/path_generated.h>
#include <diamond/foundation/text_attributes.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/types_generated.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/unstructured_generated.h>
#include <diamond/foundation/unstructured_schema_helpers.h>
#include <diamond/foundation/value.h>
#include <diamond/foundation/value_generated.h>
#include <diamond/utils/dflags.h>

namespace diamond::engine {
inline dflatbuffers::Offset<diamond::engine::ValueF> pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const diamond::engine::Value& object) {
  const auto valueType = object.type();
  switch (valueType) {
    case diamond::engine::Type::FLOAT:
      return CreateValueF(
          builder,
          valueType,
          diamond::engine::Float(object),
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    case diamond::engine::Type::VEC2: {
      const diamond::engine::FloatVec2 tmp = object;
      const auto vec2 = FloatVec2F(tmp.x, tmp.y);
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          &vec2,
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::VEC3: {
      const diamond::engine::FloatVec3 tmp = object;
      const auto vec3 = FloatVec3F(tmp.x, tmp.y, tmp.z);
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          &vec3,
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::VEC4: {
      const diamond::engine::FloatVec4 tmp = object;
      const auto vec4 = FloatVec4F(tmp.x, tmp.y, tmp.z, tmp.w);
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          &vec4,
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::BOOLEAN:
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          diamond::engine::Bool(object),
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    case diamond::engine::Type::INTEGER:
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          diamond::engine::Integer(object),
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());

    // These types are all resource IDs.
    case diamond::engine::Type::IMAGE:
    case diamond::engine::Type::VIDEO:
    case diamond::engine::Type::SOUND:
    case diamond::engine::Type::DATAFILE:
    case diamond::engine::Type::SCRIPT:
    case diamond::engine::Type::KEYFRAMES:
    case diamond::engine::Type::PHOTO_LIBRARY_ASSET:
    case diamond::engine::Type::SPARK_EFFECT:
    case diamond::engine::Type::LOTTIE_ANIMATION:
    case diamond::engine::Type::MODEL_3D:
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          diamond::engine::ID(object),
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());

    case diamond::engine::Type::STRING: {
      const auto string = builder.CreateString(diamond::engine::String(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          string,
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::PATH: {
      const auto path = pack(builder, diamond::engine::Path(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          path,
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::UNSTRUCTURED: {
      const auto unstructured =
          pack(builder, diamond::engine::Unstructured(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          unstructured,
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::DIMENSION: {
      const auto dimension = pack(builder, diamond::engine::Dimension(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          dimension,
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::DIMENSION_VEC2: {
      const auto dimensionVec2 =
          pack(builder, diamond::engine::DimensionVec2(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          dimensionVec2,
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::TEXT_ATTRIBUTES: {
      const auto textAttributes =
          pack(builder, diamond::engine::TextAttributes(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          textAttributes,
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::SPACING: {
      const auto spacing = pack(builder, diamond::engine::Spacing(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          spacing,
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::SPACING_VEC2: {
      const auto spacingVec2 =
          pack(builder, diamond::engine::SpacingVec2(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          spacingVec2,
          0, // PatchIndexPath
          object.sourcePortID());
    }
    case diamond::engine::Type::PATCH_INDEX_PATH: {
      const auto patchIndexPath =
          pack(builder, diamond::engine::PatchIndexPath(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          patchIndexPath);
    }
    case diamond::engine::Type::LAYER_EFFECTS: {
      const auto layerEffects =
          pack(builder, diamond::engine::LayerEffects(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath,
          object.sourcePortID(),
          layerEffects);
    }
    case diamond::engine::Type::RAW_DATA: {
      const auto rawData = pack(builder, diamond::engine::RawData(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID(),
          0, // LayerEffects
          rawData // RawData
      );
    }
    case diamond::engine::Type::COLOR: {
      const auto color = pack(builder, diamond::engine::GradientColor(object));
      return CreateValueF(
          builder,
          valueType,
          0, // Float
          0, // FloatVec2
          0, // FloatVec3
          0, // FloatVec4
          0, // Bool
          0, // Integer/ID
          0, // String
          0, // Path
          0, // Unstructured
          0, // Dimension
          0, // DimensionVec2
          0, // TextAttributes
          0, // Spacing
          0, // SpacingVec2
          0, // PatchIndexPath
          object.sourcePortID(),
          0, // LayerEffects
          0, // RawData
          color // GradientColor
      );
    }
    default: {
      return CreateValueF(builder, valueType); // Use default values.
    }
  }
}

/// Unpacks the value, used below inside unpack() to get the Value and then add
/// common data to it.
inline diamond::engine::Value unpackHelper(const ValueF* object) {
  switch (object->type()) {
    case Type::VEC2: {
      if (const auto* float2Val = object->float2Val()) {
        return diamond::engine::Value((diamond::engine::FloatVec2){
            float2Val->x(),
            float2Val->y(),
        });
      }
      return diamond::engine::Value(diamond::engine::FloatVec2Zero);
    }
    case Type::VEC3: {
      if (const auto* float3Val = object->float3Val()) {
        return diamond::engine::Value((diamond::engine::FloatVec3){
            float3Val->x(),
            float3Val->y(),
            float3Val->z(),
        });
      }
      return diamond::engine::Value(diamond::engine::FloatVec3Zero);
    }
    case Type::VEC4: {
      if (const auto* float4Val = object->float4Val()) {
        return diamond::engine::Value((diamond::engine::FloatVec4){
            float4Val->x(),
            float4Val->y(),
            float4Val->z(),
            float4Val->w(),
        });
      }
      return diamond::engine::Value(diamond::engine::FloatVec4Zero);
    }
    case Type::BOOLEAN:
      return diamond::engine::Value((diamond::engine::Bool)object->boolVal());
    case Type::INTEGER:
      return diamond::engine::Value((diamond::engine::Integer)object->intVal());
    case Type::IMAGE:
      return diamond::engine::Value::Image(object->intVal());
    case Type::DATAFILE:
      return diamond::engine::Value::DataFile(object->intVal());
    case Type::SCRIPT:
      return diamond::engine::Value::Script(object->intVal());
    case Type::VIDEO:
      return diamond::engine::Value::Video(object->intVal());
    case Type::SOUND:
      return diamond::engine::Value::Sound(object->intVal());
    case Type::MODEL_3D:
      return diamond::engine::Value::Model3D(object->intVal());
    case Type::KEYFRAMES:
      return diamond::engine::Value::Keyframes(object->intVal());
    case Type::PHOTO_LIBRARY_ASSET:
      return diamond::engine::Value::PhotoLibraryAsset(object->intVal());
    case Type::SPARK_EFFECT:
      return diamond::engine::Value::SparkEffect(object->intVal());
    case Type::LOTTIE_ANIMATION:
      return diamond::engine::Value::LottieAnimation(object->intVal());
    case Type::PATH:
      return unpack(object->pathVal());
    case Type::STRING: {
      if (const auto* strVal = object->strVal()) {
        return diamond::engine::Value((diamond::engine::String)strVal->str());
      }
      return diamond::engine::Value("");
    }
    case Type::UNSTRUCTURED:
      return unpack(object->unstructuredVal());
    case Type::DIMENSION:
      return unpack(object->dimensionVal());
    case Type::DIMENSION_VEC2:
      return unpack(object->dimensionVec2Val());
    case Type::TEXT_ATTRIBUTES:
      return unpack(object->textAttributesVal());
    case Type::LAYER_EFFECTS:
      if (const auto* layerEffectsVal = object->layerEffectsVal()) {
        return unpack(layerEffectsVal);
      }
      return diamond::engine::Value(LayerEffects());
    case Type::SPACING:
      return unpack(object->spacingVal());
    case Type::SPACING_VEC2:
      // TODO: We had a bug where we would save PATCH_INDEX_PATH as a
      // SPACING_VEC2, so check if this has that data and return as that to
      // auto-fix comps. Remove this after a couple months.
      if (object->patchIndexPathVal()) {
        return diamond::engine::Value(unpack(object->patchIndexPathVal()));
      }
      return unpack(object->spacingVec2Val());
    case Type::PATCH_INDEX_PATH:
      return diamond::engine::Value(unpack(object->patchIndexPathVal()));
    case Type::FLOAT:
      return diamond::engine::Value(diamond::engine::Float(object->floatVal()));
    case Type::RAW_DATA:
      return diamond::engine::Value(unpack(object->rawDataVal()));
    case Type::COLOR:
      if (object->gradientColorVal()) {
        return diamond::engine::Value(unpack(object->gradientColorVal()));
      }
      return diamond::engine::Value(GradientColor());
    default:
      // Ensures to return a value, the switch statement could have new value
      // types if you're attempting to open a newer file format.
      return diamond::engine::Value(diamond::engine::Float(object->floatVal()));
  }
}

inline diamond::engine::Value unpack(const ValueF* object) {
  auto value = unpackHelper(object);
  if (diamond::flags::trackValueSourcePorts()) {
    value.setSourcePortIDIfNotSet(object->sourcePortID());
  }
  return value;
}
} // namespace diamond::engine
