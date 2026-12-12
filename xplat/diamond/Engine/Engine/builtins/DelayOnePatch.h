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

#include <optional>

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "PatchState.h"
#include "prototype.h"

namespace diamond::engine {
struct DelayOnePatchState final : public PatchState {
 public:
  std::optional<Loop> value_ = std::nullopt;
  bool valueChangedLastFrame_ = false;
};

class DelayOnePatch final : public PatchMultiPrototype<DelayOnePatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    INPUT = 1,
    OUTPUT,
  };

  PATCH_PROTOTYPE_USES_STATE;

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const Loop& inputLoop = ctx.readLoop(Ports::INPUT);

    // Note: This operates on the full loop and just uses the 0th loop for
    // state.
    const LoopIndex loopIndex = 0;

    auto* const state =
        static_cast<DelayOnePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    if (state->value_.has_value()) {
      // If we have a previous value, write it.
      ctx.writeLoop(Ports::OUTPUT, *state->value_);
    } else {
      // If we do not have a previous value, create a loop the same size as
      // the input with the default value.
      Loop outputLoop(inputLoop.size(), Value::defaultValue(T));
      ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));
    }

    state->value_ = inputLoop;
    // This technically checks if the 0th loop index is dirty, but the loop
    // index only matters if the loop count changes and any change in the loop
    // will show all loop indices as dirty, which is what we want here.
    state->valueChangedLastFrame_ =
        ctx.isDirtyAtLoopIndex(Ports::INPUT, loopIndex);

    // If we had a value change, then schedule on next run loop to output.
    if (state->valueChangedLastFrame_) {
      ctx.scheduleOnRunLoopNextFrame();
    }
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::DELAY_1,
        .name = "Delay 1",
        .inputs =
            {
                Port{
                    .tag = INPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs =
            {
                Port{
                    .tag = OUTPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryTime,
                    },
            },
    };
  };
};
} // namespace diamond::engine
