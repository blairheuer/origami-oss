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
class OptionSenderPatch final : public PatchMultiPrototype<OptionSenderPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    Index = 1,
    Input = 2,
    Reset = 3,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const Loop& indexLoop = ctx.readLoop(Ports::Index);
    const Loop& inputValue = ctx.readLoop(Ports::Input);
    const Loop& resetValue = ctx.readLoop(Ports::Reset);

    const size_t outputCount = ctx.outputCount();

    if (indexLoop.size() == 1) {
      // If the Option port is not looped, then we will just write the
      // input/reset loops directly to outputs.

      const Integer index = (Integer)indexLoop[0];

      for (size_t currentIndex = 0; currentIndex < outputCount;
           currentIndex++) {
        ctx.writeLoopOutputAtIndex(
            currentIndex, currentIndex == index ? inputValue : resetValue);
      }
    } else {
      // If the Option port is looped, then things get a bit more complicated.
      // For each output, we need to grab the corresponding value from
      // input/reset based on the index specified in the index loop.

      const TypeInfo typeInfo{T, S};
      for (size_t currentIndex = 0; currentIndex < outputCount;
           currentIndex++) {
        Loop output = {};
        output.reserve(indexLoop.size());
        for (const auto& indexValue : indexLoop) {
          const Integer loopIndex = indexValue;

          Value v;
          if (currentIndex == loopIndex) {
            v = valueAtLoopIndexCasting(inputValue, loopIndex, typeInfo);
          } else {
            v = valueAtLoopIndexCasting(resetValue, loopIndex, typeInfo);
          }
          output.push_back(std::move(v));
        }
        ctx.writeLoopOutputAtIndex(currentIndex, std::move(output));
      }
    }
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo = {T, S};
    Value defaultValue = Value::defaultValue(T);

    Port typePort = {
        .typeInfo = typeInfo,
        .defaultValue = defaultValue,
    };

    return Patch{
        .builtin = Builtin::OPTION_SENDER,
        .name = "Option Sender",
        .inputs =
            {
                Port{
                    .name = "Option",
                    .tag = Ports::Index,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = 0,
                },
                Port{
                    .name = "Value",
                    .tag = Ports::Input,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
                Port{
                    .name = "Default",
                    .tag = Ports::Reset,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs =
            {
                typePort,
                typePort,
                typePort,
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Demultiplexer"},
                        .tags = {kEditorDataLibraryInfoTagImportant},
                        .category = kEditorDataLibraryInfoCategoryStates,
                    },
                .variableOutputCount = {2, 32},
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
