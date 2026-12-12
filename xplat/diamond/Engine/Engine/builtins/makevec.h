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
#include <diamond/foundation/value.h>
#include <diamond/foundation/vector_component_labels.h>
#include "prototype.h"

namespace diamond::engine {
#pragma mark - Spacing

class MakeSpacingPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    X = 1,
    Y = 2,
    SPACING = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark - Vec2

class MakeVec2Patch final : public PatchMultiPrototype<MakeVec2Patch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_vec2_type);

  enum Ports : PortTag {
    X = 1,
    Y = 2,
    VALUE = 3,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopX = ctx.readLoop(Ports::X);
    const Loop& inputLoopY = ctx.readLoop(Ports::Y);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    // We should always write this as a DimensionVec2 now
    // If our inputs are Dimensions then this is fine, if they are Float then it
    // will cast to a Dimension and then when passing back as a FloatVec2 it
    // will cast back
    const auto ensureDimension = [](const Value& v) -> Dimension {
      const auto vType = v.type();
      if (vType == Type::STRING) {
        return DimensionMake((String)v);
      }
      return vType == Type::DIMENSION ? (Dimension)v : DimensionMake((Float)v);
    };

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      DimensionVec2 vector = DimensionVec2(
          ensureDimension(valueAtLoopIndex(inputLoopX, loopIndex)),
          ensureDimension(valueAtLoopIndex(inputLoopY, loopIndex)));
      outputLoop.emplace_back(Value(std::move(vector)));
    }

    ctx.writeLoop(Ports::VALUE, std::move(outputLoop));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    // We need to support this type right now for execution of some legacy size
    // patches but we don't want it to show up as a variant in the editor so
    // just return an empty prototype
    if (typeInfo.type == Type::FLOAT && typeInfo.subtype == SubtypeGeneric) {
      return std::nullopt;
    }

    // Work out the best name for this variant
    bool isDimension = T == Type::DIMENSION_VEC2;
    bool isSize = isDimension ||
        (T == Type::VEC2 && (SubtypeFloat)S == SubtypeFloat::Size);
    const auto& name = isSize ? "Size" : "Point";
    const auto& inputType = isDimension ? Type::DIMENSION : Type::FLOAT;
    const auto& inputSubtype =
        isDimension ? SubtypeFloat::Generic : SubtypeFloat::Position;

    return {Patch{
        .builtin = Builtin::MAKE_VEC2,
        .name = name,
        .inputs =
            {
                Port{
                    .name = isSize ? "W" : "X",
                    .tag = Ports::X,
                    .typeInfo = {inputType, inputSubtype},
                    .defaultValue = 0.0,
                },
                Port{
                    .name = isSize ? "H" : "Y",
                    .tag = Ports::Y,
                    .typeInfo = {inputType, inputSubtype},
                    .defaultValue = 0.0,
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = FloatVec2{0.0, 0.0},
                    .editorData =
                        PortEditorData{
                            .hiddenValue = true,
                            .isVariant = true,
                        },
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

#pragma mark - Vec3

class MakeVec3Patch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    X = 1,
    Y = 2,
    Z = 3,
    VALUE = 4,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

#pragma mark - Vec4

class MakeVec4Patch final : public PatchMultiPrototype<MakeVec4Patch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_vec4_type);

  enum Ports : PortTag {
    X = 1,
    Y = 2,
    Z = 3,
    W = 4,
    VALUE = 5,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const LoopCount inputLoopCount = ctx.loopCount();
    const Loop& inputLoopX = ctx.readLoop(Ports::X);
    const Loop& inputLoopY = ctx.readLoop(Ports::Y);
    const Loop& inputLoopZ = ctx.readLoop(Ports::Z);
    const Loop& inputLoopW = ctx.readLoop(Ports::W);

    Loop outputLoop;
    outputLoop.reserve(inputLoopCount);

    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      outputLoop.emplace_back((FloatVec4){
          .x = (Float)valueAtLoopIndex(inputLoopX, loopIndex),
          .y = (Float)valueAtLoopIndex(inputLoopY, loopIndex),
          .z = (Float)valueAtLoopIndex(inputLoopZ, loopIndex),
          .w = (Float)valueAtLoopIndex(inputLoopW, loopIndex),
      });
    }

    ctx.writeLoop(Ports::VALUE, std::move(outputLoop));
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
        name = "Point 4D";
      } else if (subtype == SubtypeFloat::Edges) {
        name = "Edges";
      } else if (subtype == SubtypeFloat::CornerRadius) {
        name = "Corner Radius";
      } else {
        return std::nullopt;
      }
    }

    const auto& labels = vectorComponentLabels(T, S);
    if (labels.size() != 4) {
      return std::nullopt;
    }

    const TypeInfo inputTypeInfo = {Type::FLOAT, S};
    const Value inputDefaultValue = Value::defaultValue(Type::FLOAT);

    return {Patch{
        .builtin = Builtin::MAKE_VEC4,
        .name = name,
        .inputs =
            {
                Port{
                    .name = labels.at(0),
                    .tag = Ports::X,
                    .typeInfo = inputTypeInfo,
                    .defaultValue = inputDefaultValue,
                },
                Port{
                    .name = labels.at(1),
                    .tag = Ports::Y,
                    .typeInfo = inputTypeInfo,
                    .defaultValue = inputDefaultValue,
                },
                Port{
                    .name = labels.at(2),
                    .tag = Ports::Z,
                    .typeInfo = inputTypeInfo,
                    .defaultValue = inputDefaultValue,
                },
                Port{
                    .name = labels.at(3),
                    .tag = Ports::W,
                    .typeInfo = inputTypeInfo,
                    .defaultValue = inputDefaultValue,
                },
            },
        .outputs =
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
