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

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
class ArrayIndexPatch final : public PatchMultiPrototype<ArrayIndexPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    ARRAY = 1,
    INDEX = 2,
    RESULT = 10,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopValue = ctx.readLoop(Ports::ARRAY);
    const Loop& inputLoopIndex = ctx.readLoop(Ports::INDEX);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const auto& value = valueAtLoopIndex(inputLoopValue, loopIndex);
      const Integer index = valueAtLoopIndex(inputLoopIndex, loopIndex);

      const auto uu = value.asUnstructuredRefOrCopy();
      const Unstructured& un = uu.unstructured;
      switch (un.type()) {
        case Unstructured::Type::ARRAY: {
          const auto& asArray = un.asArray();
          if (index >= 0 && index < asArray.size()) {
            outputLoop.emplace_back(Value(asArray.at((size_t)index)).asType(T));
          } else {
            outputLoop.emplace_back(Unstructured::empty());
          }
          break;
        }

        case Unstructured::Type::MAP: {
          const auto& asMap = un.asMap();
          std::ostringstream key;
          key << index;
          auto it = asMap.find(key.str());
          if (it != asMap.end()) {
            outputLoop.emplace_back(Value(it->second).asType(T));
          } else {
            outputLoop.emplace_back(Unstructured::empty());
          }
          break;
        }

        case Unstructured::Type::UNDEFINED:
        case Unstructured::Type::FLOAT:
        case Unstructured::Type::INTEGER:
        case Unstructured::Type::ID:
        case Unstructured::Type::STRING:
        default:
          outputLoop.emplace_back(Unstructured::empty());
          break;
      }
    }

    ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::ARRAY_INDEX,
        .name = "Value at Index",
        .inputs =
            {
                Port{
                    .name = "Array",
                    .tag = Ports::ARRAY,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Value(Unstructured::Array()),
                },
                Port{
                    .name = "Index",
                    .tag = Ports::INDEX,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = 0,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::RESULT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
            },
        .editorData = (PatchEditorData){
            .libraryInfo = {
                .aliases =
                    {"Object At Index",
                     "Get object in Array",
                     "Get value from Array"},
                .category = kEditorDataLibraryInfoCategoryData,
                .isDefaultVariant =
                    (T == Type::UNSTRUCTURED && S == SubtypeGeneric),
            }}};
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class IndexOfPatch final : public PatchMultiPrototype<IndexOfPatch> {
 public:
  IndexOfPatch(const Builtin builtin = Builtin::INDEX_OF) : builtin_(builtin) {}
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    ARRAY = 1,
    ITEM = 2,
    EXISTS = 10,
    RESULT = 11,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopArray = ctx.readLoop(Ports::ARRAY);
    const Loop& inputLoopItem = ctx.readLoop(Ports::ITEM);

    Loop outputLoopResult;
    Loop outputLoopExists;
    outputLoopResult.reserve(inputLoopCount);
    outputLoopExists.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const auto& value = valueAtLoopIndex(inputLoopArray, loopIndex);

      const auto uu = value.asUnstructuredRefOrCopy();
      const Unstructured& un = uu.unstructured;

      Integer result = -1;
      bool exists = false;

      // If the input is an array, look for item in array.
      if (un.type() == Unstructured::Type::ARRAY) {
        const Unstructured::Array& array = un.asArray();
        const Value item = valueAtLoopIndex(inputLoopItem, loopIndex).asType(T);
        for (Integer idx = 0; idx < array.size(); ++idx) {
          if (Value(array[idx]).asType(T) == item) {
            result = idx;
            exists = true;
            break;
          }
        }
      }

      outputLoopResult.emplace_back(result);
      outputLoopExists.emplace_back(exists);
    }

    ctx.writeLoop(Ports::RESULT, std::move(outputLoopResult));
    ctx.writeLoop(Ports::EXISTS, std::move(outputLoopExists));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = builtin_,
        .name = "Index Of",
        .inputs =
            {
                Port{
                    .name = "Array",
                    .tag = Ports::ARRAY,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = defaultValue,
                },
                Port{
                    .name = "Item",
                    .tag = Ports::ITEM,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Index",
                    .tag = Ports::RESULT,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = Integer(-1),
                },
                Port{
                    .name = "Contains",
                    .tag = Ports::EXISTS,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Index Of", "Contains"},
                        .category = kEditorDataLibraryInfoCategoryData,
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };

 private:
  Builtin builtin_;
};

class ObjectForKeyPatch final : public PatchMultiPrototype<ObjectForKeyPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    MAP = 1,
    KEY = 2,
    RESULT = 10,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopValue = ctx.readLoop(Ports::MAP);
    const Loop& inputLoopKey = ctx.readLoop(Ports::KEY);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const auto& value = valueAtLoopIndex(inputLoopValue, loopIndex);
      const std::string key = valueAtLoopIndex(inputLoopKey, loopIndex);

      const auto uu = value.asUnstructuredRefOrCopy();
      const Unstructured& un = uu.unstructured;
      switch (un.type()) {
        case Unstructured::Type::MAP: {
          const auto& map = un.asMap();

          const auto it = map.find(key);
          if (it != map.end()) {
            outputLoop.emplace_back(Value(it->second).asType(T));
          } else {
            outputLoop.emplace_back(Unstructured::empty());
          }
          break;
        }

        case Unstructured::Type::ARRAY:
        case Unstructured::Type::UNDEFINED:
        case Unstructured::Type::FLOAT:
        case Unstructured::Type::INTEGER:
        case Unstructured::Type::ID:
        case Unstructured::Type::STRING:
        default:
          outputLoop.emplace_back(Unstructured::empty());
          break;
      }
    }

    ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::OBJECT_KEY,
        .name = "Value for Key",
        .inputs =
            {
                Port{
                    .name = "Object",
                    .tag = Ports::MAP,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Value(Unstructured::Map()),
                },
                Port{
                    .name = "Key",
                    .tag = Ports::KEY,
                    .typeInfo = {Type::STRING},
                    .defaultValue = "",
                },
            },
        .outputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::RESULT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
            },
        .editorData = (PatchEditorData){
            .libraryInfo = {
                .aliases = {"Structure Key"},
                .category = kEditorDataLibraryInfoCategoryData,
                .isDefaultVariant =
                    (T == Type::UNSTRUCTURED && S == SubtypeGeneric),
            }}};
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class ArrayCountPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ARRAY = 1,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ArrayAppendPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ARRAY = 1,
    ITEM = 2,
    APPEND = 3,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ArrayJoin final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ARRAY = 1,
    JOIN = 2,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ArrayBuilderPatch final : public PatchMultiPrototype<ArrayBuilderPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    ITEM = 1,
    RESULT = 10,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const size_t inputCount = ctx.inputCount();

    // Build an Array for each loop by going through each input port and
    // appending the value at that loop index to the corresponding Array.
    std::vector<Unstructured::Array> arrays;
    arrays.resize(inputLoopCount);

    for (size_t idx = 0; idx < inputCount; ++idx) {
      const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
      for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
        const Value& originalValue = valueAtLoopIndex(inputLoop, loopIndex);
        const Value convertedValue = originalValue.asType(T);
        const auto uu = convertedValue.asUnstructuredRefOrCopy();
        arrays.at(loopIndex).push_back(uu.unstructured);
      }
    }

    // Transform all the Arrays into the final Value in the output loop.
    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    std::transform(
        arrays.begin(),
        arrays.end(),
        std::back_inserter(outputLoop),
        [](Unstructured::Array& array) -> Value {
          return Unstructured(array);
        });

    ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    return Patch{
        .builtin = Builtin::ARRAY_BUILDER,
        .name = "JSON Array",
        .inputs =
            {
                Port{
                    .typeInfo = TypeInfo{T, S},
                    .defaultValue = Value::defaultValue(T),
                },
            },
        .outputs =
            {
                Port{
                    .name = "Array",
                    .tag = Ports::RESULT,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Value(Unstructured::Array()),
                    .editorData = (PortEditorData){.hiddenValue = true}},
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Array Builder"},
                        .category = kEditorDataLibraryInfoCategoryData,
                    },
                .variableInputCount = {1, kVariablePortCountMaxDefault},
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class ArrayReversePatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ARRAY = 1,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class GetKeysPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    MAP = 1,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ArraySortPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ARRAY = 1,
    ASCENDING = 2,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class JSONObjectPatch final : public PatchMultiPrototype<JSONObjectPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    KEY = 1,
    VALUE = 2,
    OBJECT = 100,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopKey = ctx.readLoop(Ports::KEY);
    const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const std::string key = valueAtLoopIndex(inputLoopKey, loopIndex);

      Unstructured::Map map = Unstructured::Map();
      if (!key.empty()) {
        const auto& value = valueAtLoopIndex(inputLoopValue, loopIndex);
        // If the types don't match we need to make an extra copy to make the
        // conversion via .asType(...)
        const bool sameType = (value.type() == T);
        if (sameType) {
          const auto uu = value.asUnstructuredRefOrCopy();
          map[key] = uu.unstructured; // copy
        } else {
          const auto& valueAsType = value.asType(T);
          auto uu = valueAsType.asUnstructuredRefOrCopy();
          map[key] = uu.unstructured; // copy
        }
      }
      outputLoop.emplace_back(Unstructured(std::move(map)));
    }

    ctx.writeLoop(Ports::OBJECT, std::move(outputLoop));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::JSON_OBJECT,
        .name = "JSON Object",
        .inputs =
            {
                Port{
                    .name = "Key",
                    .tag = Ports::KEY,
                    .typeInfo = {Type::STRING},
                    .defaultValue = "",
                },
                Port{
                    .name = "Value",
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Object",
                    .tag = Ports::OBJECT,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Value(Unstructured::Map())},
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryData,
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class ObjectJoin final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    OBJECT = 1,
    JOIN = 2,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};

class SetObjectForKeyPatch final
    : public PatchMultiPrototype<SetObjectForKeyPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    OBJECT = 1,
    KEY = 2,
    VALUE = 3,
    RESULT = 100,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopObject = ctx.readLoop(Ports::OBJECT);
    const Loop& inputLoopKey = ctx.readLoop(Ports::KEY);
    const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const Value& valueMap = valueAtLoopIndex(inputLoopObject, loopIndex);
      const auto uuMap = valueMap.asUnstructuredRefOrCopy();
      Unstructured::Map map = uuMap.unstructured.asMap(); // Copy

      const std::string key = valueAtLoopIndex(inputLoopKey, loopIndex);
      if (!key.empty()) {
        const Value& valueItem = valueAtLoopIndex(inputLoopValue, loopIndex);
        // If the types don't match we need to make an extra copy to make the
        // conversion via .asType(...)
        const bool sameType = (valueItem.type() == T);
        const auto converted = valueItem.asType(T);
        const auto uuItem = sameType ? valueItem.asUnstructuredRefOrCopy()
                                     : converted.asUnstructuredRefOrCopy();
        map[key] = uuItem.unstructured; // copy
      }
      outputLoop.emplace_back(Unstructured(std::move(map)));
    }

    ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::SET_OBJECT_FOR_KEY,
        .name = "Set Value for Key",
        .inputs =
            {
                Port{
                    .name = "Object",
                    .tag = Ports::OBJECT,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Value(Unstructured::Map()),
                },
                Port{
                    .name = "Key",
                    .tag = Ports::KEY,
                    .typeInfo = {Type::STRING},
                    .defaultValue = "",
                },
                Port{
                    .name = "Value",
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Object",
                    .tag = Ports::RESULT,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Value(Unstructured::Map())},
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryData,
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class SubarrayPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ARRAY = 1,
    LOCATION = 2,
    LENGTH = 3,
    RESULT = 10,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
/*
 * Whatever names you give its input ports become the keys in a dictionary whose
 * values are the input ports' values.
 */
class PortNameDictionaryPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Dictionary = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
