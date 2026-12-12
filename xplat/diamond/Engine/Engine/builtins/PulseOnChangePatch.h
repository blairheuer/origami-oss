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

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "PatchState.h"
#include "prototype.h"

namespace diamond::engine {
struct PulseOnChangePatchState final : public PatchState {
  std::optional<Value> previousValue = std::nullopt;

  bool valueChanged(const Value& currentValue, const FrameNumber frameNumber) {
    return !previousValue.has_value() || *previousValue != currentValue ||
        currentValue.forcedDirtyOnFrameNumber() == frameNumber;
  }

  // NOTE: This property is just read off the first loop index state
  // to know whether this patch has evaluated before to avoid pulsing
  // on the first appearance.
  bool isFirstEvaluation = true;
};

class PulseOnChangePatch final
    : public PatchMultiPrototype<PulseOnChangePatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    VALUE = 1,
    CHANGED = 100,
  };

  PATCH_PROTOTYPE_USES_STATE;

  /// Uses the state on the first loop index to determine (and set) whether
  /// this patch has been evaluated before.
  inline static bool _isFirstEvaluation(IPatchEvaluationContext& ctx) {
    auto* const firstState =
        static_cast<PulseOnChangePatchState*>(ctx.stateAtLoopIndex(0));
    const bool isFirstEvaluation = firstState->isFirstEvaluation;
    if (isFirstEvaluation) {
      firstState->isFirstEvaluation = false;
    }
    return isFirstEvaluation;
  }

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const FrameNumber frameNumber = ctx.frameNumber();
    const bool isFirstEvaluation = _isFirstEvaluation(ctx);

    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

    Loop outputLoop = ctx.copyOutputLoop(Ports::CHANGED, inputLoopCount);

    // Track if any need turning off to know whether to schedule for next frame.
    bool anyNeedsTurnOff = false;

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      auto* const state = static_cast<PulseOnChangePatchState*>(
          ctx.stateAtLoopIndex(loopIndex));
      const Value& v = valueAtLoopIndex(inputLoopValue, loopIndex);

      // Determine whether changed. Note that we assume not changed on the
      // first evaluation because we have nothing to compare against.
      const bool changed =
          !isFirstEvaluation && state->valueChanged(v, frameNumber);

      // Track current value for next frame.
      state->previousValue = v;

      // Update changed value.
      Value changedValue = changed;
      if (changed) {
        // Force dirty if this was pulsed last frame and we need to make sure
        // it shows up as dirty for the this frame despite having the same on
        // value.
        if (static_cast<bool>(outputLoop.at(loopIndex))) {
          changedValue.setForcedDirtyOnFrameNumber(frameNumber);
        }
        anyNeedsTurnOff = true;
      }

      outputLoop[loopIndex] = std::move(changedValue);
    }

    ctx.writeLoop(Ports::CHANGED, std::move(outputLoop));

    if (anyNeedsTurnOff) {
      ctx.scheduleOnRunLoopNextFrame();
    }
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::PULSE_ON_CHANGE,
        .name = "Pulse on Change",
        .inputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::CHANGED,
                    .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                    .defaultValue = false,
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
