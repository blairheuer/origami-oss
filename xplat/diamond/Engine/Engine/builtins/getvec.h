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

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include <diamond/foundation/vector_component_labels.h>
#include "prototype.h"

namespace diamond::engine {
class GetSpacingPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    SPACING = 1,
    X = 100,
    Y = 200,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class GetVec2Patch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    VALUE = 100,
    X = 201,
    Y = 202,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class GetVec3Patch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    VALUE = 100,
    X = 201,
    Y = 202,
    Z = 203,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class GetVec4Patch final : public PatchMultiPrototype<GetVec4Patch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_vec4_type);

  enum Ports : PortTag {
    VALUE = 100,
    X = 201,
    Y = 202,
    Z = 203,
    W = 204,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoop = ctx.readLoop(Ports::VALUE);

    Loop outputLoopX;
    Loop outputLoopY;
    Loop outputLoopZ;
    Loop outputLoopW;
    outputLoopX.reserve(inputLoopCount);
    outputLoopY.reserve(inputLoopCount);
    outputLoopZ.reserve(inputLoopCount);
    outputLoopW.reserve(inputLoopCount);

    for (const FloatVec4 v : inputLoop) {
      outputLoopX.emplace_back(v.x);
      outputLoopY.emplace_back(v.y);
      outputLoopZ.emplace_back(v.z);
      outputLoopW.emplace_back(v.w);
    }

    ctx.writeLoop(Ports::X, std::move(outputLoopX));
    ctx.writeLoop(Ports::Y, std::move(outputLoopY));
    ctx.writeLoop(Ports::Z, std::move(outputLoopZ));
    ctx.writeLoop(Ports::W, std::move(outputLoopW));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    if (T != Type::VEC4) {
      return std::nullopt;
    }

    std::string name;
    {
      const SubtypeFloat subtype = static_cast<SubtypeFloat>(S);
      if (subtype == SubtypeFloat::Position) {
        name = "Point 4D Unpack";
      } else if (subtype == SubtypeFloat::Edges) {
        name = "Edges Unpack";
      } else if (subtype == SubtypeFloat::CornerRadius) {
        name = "Corner Radius Unpack";
      } else {
        return std::nullopt;
      }
    }

    const auto& labels = vectorComponentLabels(T, S);
    if (labels.size() != 4) {
      return std::nullopt;
    }

    const TypeInfo outputTypeInfo = {Type::FLOAT, S};
    const Value outputDefaultValue = Value::defaultValue(Type::FLOAT);

    return {Patch{
        .builtin = Builtin::GET_VEC4,
        .name = name,
        .inputs =
            {
                Port{
                    .tag = Ports::VALUE,
                    .typeInfo = TypeInfo{T, S},
                    .defaultValue = Value::defaultValue(T),
                    .editorData =
                        PortEditorData{
                            .hiddenValue = true,
                            .isVariant = true,
                        },
                },
            },
        .outputs =
            {
                Port{
                    .name = labels.at(0),
                    .tag = Ports::X,
                    .typeInfo = outputTypeInfo,
                    .defaultValue = outputDefaultValue,
                },
                Port{
                    .name = labels.at(1),
                    .tag = Ports::Y,
                    .typeInfo = outputTypeInfo,
                    .defaultValue = outputDefaultValue,
                },
                Port{
                    .name = labels.at(2),
                    .tag = Ports::Z,
                    .typeInfo = outputTypeInfo,
                    .defaultValue = outputDefaultValue,
                },
                Port{
                    .name = labels.at(3),
                    .tag = Ports::W,
                    .typeInfo = outputTypeInfo,
                    .defaultValue = outputDefaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryPoints,
                    },
            },
    }};
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
