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
#include "../util/shortcutkey_utils.h"
#include "prototype.h"

namespace diamond::engine {
using namespace shortcut;

class OptionPickerPatch final : public PatchMultiPrototype<OptionPickerPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    OPTION = 1,
    VALUE = 2,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const Loop& indexLoop = ctx.readLoop(Ports::OPTION);
    if (indexLoop.size() <= 1) {
      // If the Option port is not looped (or is an empty loop),
      // then we will just write the selected input directly to the output.

      const Integer idx =
          indexLoop.empty() ? 0 : static_cast<Integer>(indexLoop[0]);
      const Loop& output = loopForOptionIndex(ctx, idx);
      ctx.writeLoop(Ports::VALUE, output);
    } else {
      // If the Option port is looped, then we need to grab the corresponding
      // index from the input loop corresponding to each index in the Option
      // port loop.

      const TypeInfo typeInfo{T, S};

      Loop output = {};
      output.reserve(indexLoop.size());

      Integer loopIndex = 0;
      for (const auto& indexValue : indexLoop) {
        const Integer idx = indexValue;
        const Loop& loop = loopForOptionIndex(ctx, idx);
        const Value& value = valueAtLoopIndexCasting(loop, loopIndex, typeInfo);
        output.push_back(value);
        loopIndex++;
      }

      ctx.writeLoop(Ports::VALUE, std::move(output));
    }
  };

  // At compile time, we decide if the Operation supports this this operand type
  // enable_if essentially nerfs the whole declaration if the condition isn't
  // met.
  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    Port typePort = {
        .typeInfo = typeInfo,
        .defaultValue = defaultValue,
        .editorData =
            PortEditorData{
                .passthroughForPortTag = Ports::VALUE,
            },
    };

    return Patch{
        .builtin = Builtin::OPTION_PICKER,
        .name = "Option Picker",
        .inputs =
            {
                Port{
                    .name = "Option",
                    .tag = Ports::OPTION,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = 0,
                },
                typePort,
                typePort,
                typePort,
            },
        .outputs =
            {
                Port{
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"multiplexer", "case", "if"},
                        .hotkeys = {OptionPickerShortcut},
                        .tags = {kEditorDataLibraryInfoTagImportant},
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

 private:
  const Loop& loopForOptionIndex(
      const IPatchEvaluationContext& ctx,
      Integer idx) const;
};
} // namespace diamond::engine
