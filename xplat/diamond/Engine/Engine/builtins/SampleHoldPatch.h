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
class SampleHoldPatch final : public PatchMultiPrototype<SampleHoldPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    INPUT = 1,
    SAMPLE = 2,
    RESET = 3,
    OUTPUT = 100,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopValue = ctx.readLoop(Ports::INPUT);
    const Loop& inputLoopSample = ctx.readLoop(Ports::SAMPLE);
    const Loop& inputLoopReset = ctx.readLoop(Ports::RESET);

    // This can run without updating the output, so only write when changed.
    bool anyUpdated = false;

    Loop outputLoop = ctx.readOutputLoop(Ports::OUTPUT);
    if (outputLoop.size() != inputLoopCount) {
      outputLoop.resize(inputLoopCount, Value::defaultValue(T));
      anyUpdated = true;
    }

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      if (valueAtLoopIndex(inputLoopSample, loopIndex)) {
        // Write input to output while sampling.
        outputLoop[loopIndex] = valueAtLoopIndex(inputLoopValue, loopIndex);
        anyUpdated = true;
      } else if (
          valueAtLoopIndex(inputLoopReset, loopIndex) &&
          ctx.isDirtyAtLoopIndex(Ports::RESET, loopIndex)) {
        // Write default to output to reset.
        outputLoop[loopIndex] = Value::defaultValue(T);
        anyUpdated = true;
      }
    }

    if (anyUpdated) {
      ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
    }
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::SAMPLE_HOLD,
        .name = "Sample and Hold",
        .inputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::INPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
                Port{
                    .name = "Sample",
                    .tag = Ports::SAMPLE,
                    .typeInfo = TypeInfo{Type::BOOLEAN},
                    .defaultValue = false,
                },
                Port{
                    .name = "Reset",
                    .tag = Ports::RESET,
                    .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                    .defaultValue = false,
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::OUTPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagImportant},
                        .category = kEditorDataLibraryInfoCategoryUtility,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
