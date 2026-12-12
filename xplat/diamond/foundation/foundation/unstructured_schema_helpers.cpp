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

#include "unstructured_schema_helpers.h"

#include <map>
#include <vector>

#include <diamond/foundation/ResourceReference.h>
#include <diamond/foundation/ResourceReference_generated.h>

namespace diamond::engine {
inline diamond::engine::Unstructured __UnPackUnstructured(
    const UnstructuredF* object) {
  switch (object->type()) {
    case UnstructuredType::MAP: {
      diamond::engine::Unstructured::Map map;
      if (const auto* mapVal = object->mapVal()) {
        for (dflatbuffers::uoffset_t i = 0; i < mapVal->size(); i++) {
          if (const MapF* e = mapVal->Get(i)) {
            const auto* key = e->key();
            const auto* value = e->value();
            if (key != nullptr && value != nullptr) {
              map.emplace(key->str(), __UnPackUnstructured(value));
            }
          }
        }
      }
      return map;
    }
    case UnstructuredType::ARRAY: {
      diamond::engine::Unstructured::Array array;
      if (const auto* arrayVal = object->arrayVal()) {
        if (const auto* value = arrayVal->value()) {
          const auto arraySize = value->size();
          array.resize(arraySize);
          for (dflatbuffers::uoffset_t i = 0; i < arraySize; i++) {
            array[i] = __UnPackUnstructured(value->Get(i));
          }
        }
      }
      return array;
    }
    case UnstructuredType::FLOAT:
      return diamond::engine::Unstructured(
          diamond::engine::Float(object->floatVal()));
    case UnstructuredType::INTEGER:
      return diamond::engine::Unstructured(
          diamond::engine::Integer(object->intVal()));
    case UnstructuredType::BOOLEAN:
      return diamond::engine::Unstructured(
          diamond::engine::Bool(object->boolVal()));
    case UnstructuredType::ID:
      return diamond::engine::Unstructured(
          diamond::engine::ID(object->intVal()));
    case UnstructuredType::STRING: {
      std::string result;
      if (const auto* strVal = object->strVal()) {
        result = strVal->str();
      }
      return diamond::engine::Unstructured(result);
    }
    case UnstructuredType::RESOURCE_REFERENCE: {
      if (const auto* resourceVal = object->resourceVal()) {
        return Unstructured(
            Unstructured::Resource{
                resourceVal->type(), resourceVal->identifier()});
      }
      return diamond::engine::Unstructured(ResourceReference{});
    }
    case UnstructuredType::UNDEFINED:
    default:
      return diamond::engine::Unstructured::empty();
  }
}

Unstructured unpack(const UnstructuredF* object) {
  return __UnPackUnstructured(object);
}

inline dflatbuffers::Offset<UnstructuredF> __PackUnstructured(
    dflatbuffers::FlatBufferBuilder& builder,
    const diamond::engine::Unstructured& object) {
  switch (object.type()) {
    case diamond::engine::Unstructured::Type::MAP: {
      diamond::engine::Unstructured::Map objectMap = std::move(object.asMap());

      std::vector<dflatbuffers::Offset<MapF>> mapVector;
      mapVector.reserve(objectMap.size());

      for (const auto& it : objectMap) {
        mapVector.emplace_back(CreateMapF(
            builder,
            builder.CreateString(it.first),
            __PackUnstructured(builder, it.second)));
      }

      auto unstructuredMap = builder.CreateVectorOfSortedTables(&mapVector);
      return CreateUnstructuredF(
          builder, UnstructuredType::MAP, unstructuredMap);
    }
    case diamond::engine::Unstructured::Type::ARRAY: {
      const diamond::engine::Unstructured::Array& objectArray =
          object.asArray();

      std::vector<dflatbuffers::Offset<UnstructuredF>> unstructuredVector;
      unstructuredVector.reserve(objectArray.size());

      for (const auto& value : objectArray) {
        unstructuredVector.emplace_back(__PackUnstructured(builder, value));
      }

      auto unstructuredArray =
          CreateArrayF(builder, builder.CreateVector(unstructuredVector));
      return CreateUnstructuredF(
          builder, UnstructuredType::ARRAY, 0, unstructuredArray);
    }
    case diamond::engine::Unstructured::Type::FLOAT:
      return CreateUnstructuredF(
          builder, UnstructuredType::FLOAT, 0, 0, object.asFloat());
    case diamond::engine::Unstructured::Type::INTEGER:
      return CreateUnstructuredF(
          builder, UnstructuredType::INTEGER, 0, 0, 0, object.asInteger());
    case diamond::engine::Unstructured::Type::BOOLEAN:
      return CreateUnstructuredF(
          builder,
          UnstructuredType::BOOLEAN,
          0,
          0,
          0,
          0,
          0,
          0,
          object.asBool());
    case diamond::engine::Unstructured::Type::ID:
      return CreateUnstructuredF(
          builder, UnstructuredType::ID, 0, 0, 0, object.asId());
    case diamond::engine::Unstructured::Type::STRING: {
      auto string = builder.CreateString(object.asString());
      return CreateUnstructuredF(
          builder, UnstructuredType::STRING, 0, 0, 0, 0, string);
    }
    case diamond::engine::Unstructured::Type::RESOURCE_REFERENCE: {
      const auto& ur = object.asResource();
      auto rti = CreateResourceReferenceF(builder, ur.type, ur.identifier);
      return CreateUnstructuredF(
          builder, UnstructuredType::RESOURCE_REFERENCE, 0, 0, 0, 0, 0, rti);
    }
    case diamond::engine::Unstructured::Type::UNDEFINED:
    default:
      return CreateUnstructuredF(builder);
  }
}

dflatbuffers::Offset<UnstructuredF> pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const Unstructured& object) {
  return __PackUnstructured(builder, object);
}
} // namespace diamond::engine
