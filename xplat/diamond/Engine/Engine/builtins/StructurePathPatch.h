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
class StructurePathPatch final
    : public PatchMultiPrototype<StructurePathPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    INPUT = 1,
    PATH = 2,
    RESULT = 10,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopValue = ctx.readLoop(Ports::INPUT);
    const Loop& inputLoopPath = ctx.readLoop(Ports::PATH);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const Value& value = valueAtLoopIndex(inputLoopValue, loopIndex);
      const auto uu = value.asUnstructuredRefOrCopy();
      Unstructured jsonObject = uu.unstructured; // copy;

      const std::string path = valueAtLoopIndex(inputLoopPath, loopIndex);

      filterInPlace(jsonObject, path);

      outputLoop.emplace_back(Value(std::move(jsonObject)).asType(T));
    }

    ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::STRUCTURE_PATH,
        .name = "Value at Path",
        .inputs =
            {
                Port{
                    .name = "Object",
                    .tag = Ports::INPUT,
                    .typeInfo = {Type::UNSTRUCTURED},
                    .defaultValue = Unstructured::empty(),
                    .editorData = PortEditorData{.hiddenValue = false},
                },
                Port{
                    .name = "Path",
                    .tag = Ports::PATH,
                    .typeInfo = {Type::STRING},
                    .defaultValue = Value(""),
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
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryData,
                        .isDefaultVariant =
                            (T == Type::UNSTRUCTURED && S == SubtypeGeneric),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };

 private:
  void filterInPlace(Unstructured& jsonObj, const std::string& path) const;
};
} // namespace diamond::engine
