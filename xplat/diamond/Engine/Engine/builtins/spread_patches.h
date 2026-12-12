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
#include "prototype.h"

namespace diamond::engine {
// This is the one that starts everything off, just a basic for loop
class LoopPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Count = 1,
    Output = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class ArrayToLoopPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Array = 1,
    Output = 100,
    IndexOut = 101,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class LoopToArrayPatch final : public PatchMultiPrototype<LoopToArrayPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_json_compatible);

  enum Ports : PortTag {
    Loop = 100,
    Array = 1000,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const diamond::engine::Loop& inputLoop = ctx.readLoop(Loop);
    Unstructured::Array arr;
    arr.reserve(inputLoop.size());
    for (const auto& v : inputLoop) {
      arr.emplace_back(v);
    }
    ctx.writeLoop(Array, {Value(Unstructured(std::move(arr)))});
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::LOOP_TO_ARRAY,
        .name = "Loop to Array",
        .inputs =
            {
                Port{
                    .name = "Loop",
                    .tag = Ports::Loop,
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
                    .name = "Array",
                    .tag = Ports::Array,
                    .typeInfo =
                        {
                            Type::UNSTRUCTURED,
                        },
                    .defaultValue = Value(Unstructured::Array()),
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryLoops,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

// TODO: unify with math patches (accumulators)
class LoopRunningTotalPatch final
    : public PatchMultiPrototype<LoopRunningTotalPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_ifv);

  enum Ports : PortTag {
    Input = 100,
    Sum = 1000,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    using cppT = typename CppType<T>::type;
    const Loop& inputLoop = ctx.readLoop(Input);

    if (inputLoop.empty()) {
      ctx.writeLoop(Sum, {cppT()});
    } else {
      Loop outLoop;
      outLoop.reserve(inputLoop.size());

      cppT accum{};
      for (const auto& input : inputLoop) {
        outLoop.emplace_back(accum);
        accum = accum + cppT(input);
      }
      ctx.writeLoop(Sum, std::move(outLoop));
    }
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::LOOP_RUNNING_TOTAL,
        .name = "Running Total",
        .inputs =
            {
                Port{
                    .name = "Input",
                    .tag = Ports::Input,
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
                    .tag = Ports::Sum,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryLoops,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class LoopSumPatch final : public PatchMultiPrototype<LoopSumPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_addable);

  enum Ports : PortTag {
    Input = 100,
    Sum = 1000,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    using cppT = typename CppType<T>::type;
    const Loop& inputLoop = ctx.readLoop(Ports::Input);

    cppT sum = cppT();
    for (const auto& input : inputLoop) {
      sum += cppT(input);
    }
    ctx.writeLoop(Ports::Sum, Loop{Value(std::move(sum))});
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::LOOP_SUM,
        .name = "Loop Sum",
        .inputs =
            {
                Port{
                    .tag = Ports::Input,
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
                    .name = "Sum",
                    .tag = Ports::Sum,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryLoops,
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }
};

/**
 Loop Filter adds Count copies of each item in the input loop to the output loop
 If the Count is 0, the item is filtered out. If count is 1 then the item is
 kept. A count > 1 will repeat the item.
 */
class LoopFilterPatch final : public PatchMultiPrototype<LoopFilterPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    Input = 100,
    Include = 200,
    Output = 1000,
    IndexOutput = 2000,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    TypeInfo typeInfo{T, S};

    const Loop& values = ctx.readLoop(Ports::Input);
    const Loop& select = ctx.readLoop(Ports::Include);

    Loop output;
    Loop outputIndices;
    Integer index = 0;
    for (int i = 0; i < values.size(); i++) {
      Integer count = valueAtLoopIndexCasting(select, i, typeInfo);
      for (int j = 0; j < count; j++) {
        output.emplace_back(values[i]);
        outputIndices.emplace_back(Value(index));
        index++;
      }
    }

    ctx.writeLoop(Ports::Output, output);
    ctx.writeLoop(Ports::IndexOutput, outputIndices);
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::LOOP_FILTER,
        .name = "Loop Filter",
        .inputs =
            {
                Port{
                    .name = "Input",
                    .tag = Ports::Input,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
                Port{
                    .name = "Include",
                    .tag = Ports::Include,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = Integer(1),
                },
            },
        .outputs =
            {
                Port{
                    .name = "Loop",
                    .tag = Ports::Output,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
                Port{
                    .name = "Index",
                    .tag = Ports::IndexOutput,
                    .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Loop repeat"},
                        .category = kEditorDataLibraryInfoCategoryLoops,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

class LoopSelectPatch final : public PatchMultiPrototype<LoopSelectPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    Input = 100,
    Indexes = 200,
    Output = 1000,
    IndexOutput = 2000,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    TypeInfo typeInfo{T, S};

    const Loop& values = ctx.readLoop(Ports::Input);
    const Loop& indexes = ctx.readLoop(Ports::Indexes);

    const size_t count = indexes.size();

    Loop output;
    output.reserve(count);
    Loop outputIndices;
    outputIndices.reserve(count);

    for (Integer i = 0; i < count; i++) {
      const Integer idx = sanitizeUserProvidedLoopIndex(values, indexes[i]);
      const Value& value = valueAtLoopIndexCasting(values, idx, typeInfo);
      output.push_back(value);
      outputIndices.push_back(Value(i));
    }

    ctx.writeLoop(Ports::Output, std::move(output));
    ctx.writeLoop(Ports::IndexOutput, std::move(outputIndices));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::LOOP_SELECT,
        .name = "Loop Select",
        .inputs =
            {
                Port{
                    .name = "Input",
                    .tag = Ports::Input,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        },
                },
                Port{
                    .name = "Index Loop",
                    .tag = Ports::Indexes,
                    .typeInfo = {Type::INTEGER},
                    .defaultValue = Integer(0),
                },
            },
        .outputs =
            {
                Port{
                    .name = "Loop",
                    .tag = Ports::Output,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
                Port{
                    .name = "Index",
                    .tag = Ports::IndexOutput,
                    .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryLoops,
                    },
            },
    };
  };

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};

// TODO: unify with bool patches (accumulators)

class LoopAnyPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Input = 100,
    Grouping = 110,
    Output = 1000,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class LoopCountPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Input = 100,
    Count = 1000,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class LoopReversePatch final : public PatchMultiPrototype<LoopReversePatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    Input = 100,
    Reversed = 1000,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    TypeInfo typeInfo{T, S};

    Loop loop = ctx.readLoop(Ports::Input);
    std::reverse(loop.begin(), loop.end());
    ctx.writeLoop(Ports::Reversed, loop);
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::LOOP_REVERSE,
        .name = "Loop Reverse",
        .inputs =
            {
                Port{
                    .name = "Loop",
                    .tag = Ports::Input,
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
                    .tag = Ports::Reversed,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryLoops,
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
