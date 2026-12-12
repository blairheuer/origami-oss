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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
class LoopBuilderPatch final : public PatchMultiPrototype<LoopBuilderPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    Input = 1,
    Index = 100,
    Result = 101,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const auto size = ctx.inputCount();

    Loop loop;
    loop.reserve(size);
    Loop indexLoop;
    indexLoop.reserve(size);

    // Note: This ignores any loops on the inputs and just grabs the 0th loop
    // index.
    const LoopIndex loopIndex = 0;

    for (size_t idx = 0; idx < size; idx++) {
      const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
      loop.emplace_back(valueAtLoopIndex(inputLoop, loopIndex));
      indexLoop.emplace_back((Integer)idx);
    }

    ctx.writeLoop(Ports::Result, std::move(loop));
    ctx.writeLoop(Ports::Index, std::move(indexLoop));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    Port typePort = {
        .typeInfo = typeInfo,
        .defaultValue = defaultValue,
    };

    return Patch{
        .builtin = Builtin::LOOP_BUILDER,
        .name = "Loop Builder",
        .inputs =
            {
                typePort,
                typePort,
                typePort,
                typePort,
                typePort,
            },
        .outputs =
            {
                Port{
                    .name = portNameForTypeInfo(typeInfo, true).c_str(),
                    .tag = Ports::Result,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
                Port{
                    .name = "Index",
                    .tag = Ports::Index,
                    .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagImportant},
                        .category = kEditorDataLibraryInfoCategoryLoops,
                    },
                .variableInputCount =
                    {1,
                     kVariablePortCountMaxDefault}, // LoopMaxCount is a little
                                                    // insane here so let's
                                                    // stick with 100 for now
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
