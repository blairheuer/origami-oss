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

#include <deque>
#include <tuple>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"
#include "prototype.h"

namespace diamond::engine {
using namespace shortcut;

struct DelayPair {
  Float time;
  Value value;
};

struct DelayPatchState final : public PatchState {
 public:
  std::deque<DelayPair> delayQueue_ = {};
};

class DelayPatch final : public PatchMultiPrototype<DelayPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    INPUT = 1,
    DURATION = 2,
    STYLE = 3,
    OUTPUT = 100,
  };

  // NOTE: Make sure that names are defined in order in getDelayWhenEnumOptions.
  enum DelayStyle : Integer {
    Always = 0,
    Increasing,
    Decreasing,
  };

  PATCH_PROTOTYPE_USES_STATE;

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const Float now = ctx.frameTime();

    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopValue = ctx.readLoop(Ports::INPUT);
    const Loop& inputLoopDuration = ctx.readLoop(Ports::DURATION);
    const Loop& inputLoopStyle = ctx.readLoop(Ports::STYLE);

    Loop outputLoop = ctx.copyOutputLoop(Ports::OUTPUT, inputLoopCount);

    bool anyDelayedValues = false;

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      auto* const state =
          static_cast<DelayPatchState*>(ctx.stateAtLoopIndex(loopIndex));
      std::deque<DelayPair>& delayQueue = state->delayQueue_;

      // If input is dirty, then we should enqueue it if it is different from
      // the last item already in the queue.
      if (ctx.isDirtyAtLoopIndex(Ports::INPUT, loopIndex)) {
        const Value& input = valueAtLoopIndex(inputLoopValue, loopIndex);
        if (shouldDelay<T, S>(input, inputLoopStyle, outputLoop, loopIndex)) {
          delayQueue.emplace_back(DelayPair{now, input});
        } else {
          delayQueue.clear();
          outputLoop[loopIndex] = input;
        }
      }

      // Since these are put into the queue in order, just check whether delay
      // has passed for oldest item in queue. This also ensures that multiple
      // values will always be passed along as output at least once.
      if (!delayQueue.empty()) {
        const Float duration = valueAtLoopIndex(inputLoopDuration, loopIndex);
        DelayPair& oldestDelayPair = delayQueue.front();
        if (oldestDelayPair.time + duration <= now) {
          outputLoop[loopIndex] = std::move(oldestDelayPair.value);
          delayQueue.pop_front();
        }
      }

      if (!anyDelayedValues && !delayQueue.empty()) {
        anyDelayedValues = true;
      }
    }

    ctx.writeLoop(Ports::OUTPUT, std::move(outputLoop));

    // If we still have delayed values, then schedule on next frame.
    if (anyDelayedValues) {
      ctx.scheduleOnRunLoopNextFrame();
    }
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::DELAY,
        .name = "Delay",
        .inputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::INPUT,
                    .typeInfo = typeInfo,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        }},
                Port{
                    .name = "Duration",
                    .tag = Ports::DURATION,
                    .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Duration},
                    .defaultValue = 1.0,
                },
                Port{
                    .name = "Style",
                    .tag = Ports::STYLE,
                    .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                    .defaultValue = DelayStyle::Always,
                    .editorData =
                        PortEditorData{
                            .enumOptions = getDelayWhenEnumOptions(),
                        },
                },
            },
        .outputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::OUTPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .hotkeys = {DelayShortcut},
                        .category = kEditorDataLibraryInfoCategoryTime,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };

 private:
  std::vector<std::string> getDelayWhenEnumOptions() const;

  template <enum Type T, Subtype S>
  bool shouldDelay(
      const Value& currentValue,
      const Loop& inputLoopStyle,
      const Loop& outputLoop,
      const LoopIndex loopIndex) const {
    // If we have a new value and want to always delay, then we should delay
    // here.
    const enum DelayStyle style = static_cast<enum DelayStyle>(
        static_cast<Integer>(valueAtLoopIndex(inputLoopStyle, loopIndex)));
    if (style == DelayStyle::Always) {
      return true;
    }

    // We don't know how to do inequality checks on non-float, non-integer,
    // non-boolean values, so we just delay.
    const auto type = currentValue.type();
    if (type != Type::FLOAT && type != Type::INTEGER && type != Type::BOOLEAN) {
      return true;
    }

    const Value& previousValue = valueAtLoopIndex(outputLoop, loopIndex);
    if (style == DelayStyle::Increasing) {
      return Float(currentValue) > Float(previousValue);
    } else { // DelayStyle::Decreasing
      return Float(currentValue) < Float(previousValue);
    }
  }
};
} // namespace diamond::engine
