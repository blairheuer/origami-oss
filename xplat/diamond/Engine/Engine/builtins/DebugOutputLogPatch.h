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
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

#include "prototype.h"

namespace diamond::engine {
class DebugOutputLogPatch final
    : public PatchMultiPrototype<DebugOutputLogPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);
  PATCH_PROTOTYPE_ALWAYS_NEEDS_EVALUATE

  enum Ports : PortTag {
    Enable = 1,
    Value = 2,
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    struct Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::DEBUG_OUTPUT_LOG,
        .name = "Log",
        .inputs =
            {
                Port{
                    .name = "Enable",
                    .tag = Ports::Enable,
                    .typeInfo = TypeInfo{Type::BOOLEAN},
                    .defaultValue = true,
                },
                Port{
                    .name = "Value",
                    .tag = Ports::Value,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs = {},
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Debug Output Log", "Print", "Debug"},
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }

  template <enum Type T, Subtype S>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
    const Loop& inputLoopValue = ctx.readLoop(Ports::Value);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);

      if (!ctx.isDirtyAtLoopIndex(Ports::Value, loopIndex)) {
        continue;
      }

      if (enabled) {
        const struct Value& inputValue =
            valueAtLoopIndex(inputLoopValue, loopIndex);
        std::string text;
        if constexpr (T == Type::BOOLEAN) {
          text = static_cast<Bool>(inputValue) ? "true" : "false";
        } else {
          text = to_string(inputValue);
        }
        ctx.consoleLogValue(
            text,
            EnumNameType(T),
            inputLoopCount > 1 ? static_cast<int64_t>(loopIndex) : -1);
      }
    }
  }
};
} // namespace diamond::engine
