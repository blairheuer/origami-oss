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
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/type_classes.h>
#include "../util/shortcutkey_utils.h"
#include "prototype.h"

namespace diamond::engine {
using namespace shortcut;

class TransitionPatch final : public PatchMultiPrototype<TransitionPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_interpolable);

  enum Ports : PortTag {
    PROGRESS = 1,
    START = 2,
    END = 3,
    OUTPUT = 100,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    using cppT = typename CppType<T>::type;

    const LoopCount loopCount = ctx.loopCount();

    const Loop& progressLoop = ctx.readLoop(Ports::PROGRESS);
    const Loop& startLoop = ctx.readLoop(Ports::START);
    const Loop& endLoop = ctx.readLoop(Ports::END);

    Loop result;
    result.reserve(loopCount);

    for (LoopIndex loopIdx = 0; loopIdx < loopCount; ++loopIdx) {
      const Float progress = valueAtLoopIndex(progressLoop, loopIdx);
      if (math::FloatIsZero(progress)) {
        // Pass start value directly when progress is 0 to maintain source.
        result.emplace_back(valueAtLoopIndex(startLoop, loopIdx));
      } else if (math::FloatsEqual(progress, Float{1.})) {
        // Pass end value directly when progress is 1 to maintain source.
        result.emplace_back(valueAtLoopIndex(endLoop, loopIdx));
      } else {
        // Interpolate between start and end.
        cppT start = valueAtLoopIndex(startLoop, loopIdx);
        cppT end = valueAtLoopIndex(endLoop, loopIdx);
        if (T == Type::COLOR) {
          start = engine::clamp(start, Float{0.}, Float{1.});
          end = engine::clamp(end, Float{0.}, Float{1.});
        }
        result.emplace_back(
            Value(interpolation::interpolate<cppT>(start, end, progress)));
      }
    }

    ctx.writeLoop(Ports::OUTPUT, std::move(result));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    Value endValue = Value::endTransitionValue(T);

    return Patch{
        .builtin = Builtin::TRANSITION,
        .name = "Transition",
        .inputs =
            {
                Port{
                    .name = "Progress",
                    .tag = Ports::PROGRESS,
                    .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Percent},
                    .defaultValue = Float{0.0},
                },
                Port{
                    .name = "Start",
                    .tag = Ports::START,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .passthroughForPortTag = Ports::OUTPUT,
                        },
                },

                Port{
                    .name = "End",
                    .tag = Ports::END,
                    .typeInfo = typeInfo,
                    .defaultValue = endValue,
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
                        .aliases = {"Interpolate", "Lerp", "Tween"},
                        .hotkeys = {TransitionShortcut},
                        .tags = {kEditorDataLibraryInfoTagImportant},
                        .category = kEditorDataLibraryInfoCategoryAnimation,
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
