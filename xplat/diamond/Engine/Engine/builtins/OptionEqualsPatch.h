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
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
class OptionEqualsPatch final : public PatchMultiPrototype<OptionEqualsPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    VALUE = 10,
    MATCHED = 100,
    OPTION = 101,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const size_t inputCount = ctx.inputCount();

    const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

    Loop outputLoopMatched;
    outputLoopMatched.reserve(inputLoopCount);
    Loop outputLoopOption;
    outputLoopOption.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      // Make sure to cast all values to the type of the patch so that
      // comparison happens as this type.
      const Value v = valueAtLoopIndex(inputLoopValue, loopIndex).asType(T);

      // Default to NO match and the option being the number of variable inputs
      bool matched = false;
      Integer matchedOption = inputCount - 1;

      // Start at 1 to skip the Value input
      for (size_t idx = 1; idx < inputCount; idx++) {
        // Check if we are equal to this port value
        const Value thisPortValue =
            valueAtLoopIndex(ctx.readLoopInputAtIndex(idx), loopIndex)
                .asType(T);
        if (v == thisPortValue) {
          matched = true;
          matchedOption = idx - 1;
          break;
        }
      }

      outputLoopMatched.emplace_back(matched);
      outputLoopOption.emplace_back(matchedOption);
    }

    ctx.writeLoop(Ports::MATCHED, std::move(outputLoopMatched));
    ctx.writeLoop(Ports::OPTION, std::move(outputLoopOption));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    Port typePort = {
        .typeInfo = typeInfo,
        .defaultValue = defaultValue,
        .editorData =
            PortEditorData{
                .isVariant = true,
            },
    };

    return Patch{
        .builtin = Builtin::OPTION_EQUALS,
        .name = "Option Equals (Legacy)",
        .inputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
                typePort,
                typePort,
                typePort,
            },
        .outputs =
            {
                Port{
                    .name = "Option",
                    .tag = Ports::OPTION,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = 0,
                },
                Port{
                    .name = "Equals",
                    .tag = Ports::MATCHED,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagDeprecated},
                        .category = kEditorDataLibraryInfoCategoryStates,
                    },
                .variableInputCount = {2, kVariablePortCountMaxDefault},
                .fixedInputCount = 1,
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
