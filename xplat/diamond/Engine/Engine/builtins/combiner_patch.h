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
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

// NOTE: Combiner patches will not upgrade because we overwrite the value port
// type info with the type info from the corresponding layer port. We are only
// creating variants based on type but these will vary based on subtype, so no
// matching prototype will be found to upgrade to and the patch will be left
// alone. Additionally, ports like opacity specify a min/max, which while not
// considered, would be overwritten if we added subtype variants here. If/when
// we need these to upgrade, we will need to patch the upgrade system to handle
// it (keeping the min/max) and generate more variants here.

namespace diamond::engine {
class CombinerPatch final : public PatchMultiPrototype<CombinerPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_interpolable);

  enum Ports : PortTag {
    Progress = 1,
    StartValue = 2,
    Value = 3,
    Type = 4,
    Output = 100,
  };

  enum CombinerType : Integer {
    SetTo,
    Offset,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    using cppT = typename CppType<T>::type;

    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopProgress = ctx.readLoop(Ports::Progress);
    const Loop& inputLoopStartValue = ctx.readLoop(Ports::StartValue);
    const Loop& inputLoopValue = ctx.readLoop(Ports::Value);
    const Loop& inputLoopType = ctx.readLoop(Ports::Type);

    Loop outputLoop = ctx.copyOutputLoop(Ports::Output, inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const cppT start = valueAtLoopIndex(inputLoopStartValue, loopIndex);
      const cppT value = valueAtLoopIndex(inputLoopValue, loopIndex);
      const Float progress = valueAtLoopIndex(inputLoopProgress, loopIndex);
      const CombinerType type = static_cast<CombinerType>(
          static_cast<Integer>(valueAtLoopIndex(inputLoopType, loopIndex)));

      switch (type) {
        default:
        case CombinerType::SetTo: {
          outputLoop[loopIndex] =
              interpolation::interpolate<cppT>(start, value, progress);
          break;
        }

        case CombinerType::Offset:
          outputLoop[loopIndex] = offsetValue(start, value, progress);
          break;
      }
    }

    ctx.writeLoop(Ports::Output, std::move(outputLoop));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    struct Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::COMBINER,
        .name = "Layer Property Combiner",
        .inputs =
            {
                Port{
                    .name = "Progress",
                    .tag = Ports::Progress,
                    .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Percent},
                    .defaultValue = 0.0,
                },
                Port{
                    .name = "Value",
                    .tag = Ports::Value,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
                Port{
                    .name = "Type",
                    .tag = Ports::Type,
                    .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                    .defaultValue = CombinerType::SetTo,
                    .editorData =
                        PortEditorData{
                            .hidden = true, // We are hiding Type for now
                            .enumOptions = {"=", "+"},
                        }},
                // This port goes last because type in PatchMultiPrototype is
                // defined by the last port
                Port{
                    .name = "Start Value",
                    .tag = Ports::StartValue,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .hidden = true,
                        }},
            },
        .outputs =
            {
                Port{
                    .tag = Ports::Output,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .hidden = true,
                        }},
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagDeprecated},
                        .category = kEditorDataLibraryInfoCategoryUtility,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };

  template <class T>
  T offsetValue(T start, T value, Float progress) const {
    return start + value * progress;
  }
};

// Fallback for unsupported combiner types
class CombinerBasicPatch final
    : public PatchMultiPrototype<CombinerBasicPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_non_interpolable);

  using Ports = CombinerPatch::Ports;

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopProgress = ctx.readLoop(Ports::Progress);
    const Loop& inputLoopValue = ctx.readLoop(Ports::Value);
    const Loop& inputLoopStartValue = ctx.readLoop(Ports::StartValue);

    Loop outputLoop = ctx.copyOutputLoop(Ports::Output, inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const Float progress = valueAtLoopIndex(inputLoopProgress, loopIndex);
      if (progress >= 0.5) {
        outputLoop[loopIndex] = valueAtLoopIndex(inputLoopValue, loopIndex);
      } else {
        outputLoop[loopIndex] =
            valueAtLoopIndex(inputLoopStartValue, loopIndex);
      }
    }

    ctx.writeLoop(Ports::Output, std::move(outputLoop));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::COMBINER_BASIC,
        .name = "Layer Property Combiner",
        .inputs =
            {
                Port{
                    .name = "Progress",
                    .tag = Ports::Progress,
                    .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Percent},
                    .defaultValue = 0.0,
                },
                Port{
                    .name = "Value",
                    .tag = Ports::Value,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
                // This port goes last because type in PatchMultiPrototype is
                // defined by the last port
                Port{
                    .name = "Start",
                    .tag = Ports::StartValue,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .hidden = true,
                        }},
            },
        .outputs =
            {
                Port{
                    .tag = Ports::Output,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .hidden = true,
                        }},
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagDeprecated},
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
