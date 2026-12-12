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

#include "spread_patches.h"

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void LoopPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Loop& inputLoopCount = ctx.readLoop(Ports::Count);

  // Note: This is not loopable as it creates a loop, so we just read the
  // 0th loop index from the input.
  const LoopIndex loopIndex = 0;

  const Integer count = std::clamp(
      static_cast<Integer>(valueAtLoopIndex(inputLoopCount, loopIndex)),
      Integer(0),
      static_cast<Integer>(LoopMaxCount));

  Loop output;
  output.reserve(count);
  for (Integer i = 0; i < count; i++) {
    output.emplace_back(i);
  }

  ctx.writeLoop(Ports::Output, std::move(output));
}

std::vector<Patch> LoopPatch::prototypePatches() const {
  return {
      Patch{
          .builtin = Builtin::MAKE_LOOP,
          .name = "Loop",
          .inputs =
              {
                  Port{
                      .name = "Count",
                      .tag = Ports::Count,
                      .typeInfo =
                          {
                              Type::INTEGER,
                              SubtypeGeneric,
                              TypeInfo::MinimumValue(Integer(0)),
                              TypeInfo::MaximumValue(Integer(LoopMaxCount)),
                          },
                      .defaultValue = 5,
                  },
              },
          .outputs =
              {
                  Port{
                      .name = "Index",
                      .tag = Ports::Output,
                      .typeInfo =
                          {
                              Type::INTEGER,
                              SubtypeInteger::LoopIndex,
                          },
                      .editorData = PortEditorData{.hiddenValue = true},
                  },
              },
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryLoops,
                      },
              },
      },
  };
}

void ArrayToLoopPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Loop& inputArrays = ctx.readLoop(Ports::Array);

  Loop loop;
  Loop indexes;
  for (const auto& inputArray : inputArrays) {
    const auto uu = inputArray.asUnstructuredRefOrCopy();
    const Unstructured& un = uu.unstructured;
    if (un.type() == Unstructured::Type::ARRAY) {
      const Unstructured::Array& array = un.asArray();
      loop.reserve(loop.size() + array.size());
      indexes.reserve(indexes.size() + array.size());
      for (int j = 0; j < array.size(); j++) {
        loop.emplace_back(Value(array[j]));
        indexes.emplace_back(Value(j));
      }
    }
  }

  ctx.writeLoop(Ports::Output, std::move(loop));
  ctx.writeLoop(Ports::IndexOut, std::move(indexes));
}

std::vector<Patch> ArrayToLoopPatch::prototypePatches() const {
  return {
      Patch{
          .builtin = Builtin::ARRAY_TO_LOOP,
          .name = "Loop Over Array",
          .inputs =
              {
                  Port{
                      .name = "Array",
                      .tag = Ports::Array,
                      .typeInfo = {Type::UNSTRUCTURED},
                      .defaultValue = Value(Unstructured::Array{}),
                  },
              },
          .outputs =
              {
                  Port{
                      .name = "Items",
                      .tag = Ports::Output,
                      .typeInfo = {Type::UNSTRUCTURED},
                      .defaultValue = Value(Unstructured::empty()),
                  },
                  Port{
                      .name = "Index",
                      .tag = Ports::IndexOut,
                      .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
                      .defaultValue = Value(Unstructured::empty()),
                  },
              },
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryLoops,
                      },
              },
      },
  };
}

#pragma mark - Any

void LoopAnyPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Loop& input = ctx.readLoop(Ports::Input);
  const Loop& grouping = ctx.readLoop(Ports::Grouping);

  const TypeInfo boolTypeInfo = {Type::BOOLEAN};
  const TypeInfo integerTypeInfo = {Type::INTEGER};

  Loop output;

  // For each group, check for any true inputs in the defined range, stopping at
  // end of inputs.
  LoopIndex inputIndex = 0;
  for (LoopIndex groupIndex = 0;
       groupIndex < grouping.size() && inputIndex < input.size();
       ++groupIndex) {
    const Integer groupCount =
        valueAtLoopIndexCasting(grouping, groupIndex, integerTypeInfo);

    const LoopIndex groupMaxIndex =
        groupCount == -1 ? input.size() : inputIndex + groupCount;

    // Within the group, keep checking inputs until the group max or end of
    // inputs.
    bool anyInGroup = false;
    for (; inputIndex < input.size() && inputIndex < groupMaxIndex;
         ++inputIndex) {
      if (valueAtLoopIndexCasting(input, inputIndex, boolTypeInfo)) {
        // If a true value is found in group, then jump to end of group.
        anyInGroup = true;
        inputIndex = groupMaxIndex;
        break;
      }
    }
    output.emplace_back(anyInGroup);
  }

  // If the loop was somehow empty, then we won't have checked anything and
  // will have an empty output loop as well. In this case, we want to output
  // a false value since it is still the case that nothing was true.
  if (output.empty()) {
    output.emplace_back(false);
  }

  ctx.writeLoop(Ports::Output, std::move(output));
}

std::vector<Patch> LoopAnyPatch::prototypePatches() const {
  return {
      Patch{
          .builtin = Builtin::LOOP_ANY,
          .name = "Any",
          .inputs =
              {
                  Port{
                      .name = "Loop",
                      .tag = Ports::Input,
                      .typeInfo = {Type::BOOLEAN},
                      .defaultValue = false,
                  },
                  Port{
                      .name = "Grouping",
                      .tag = Ports::Grouping,
                      .typeInfo = {Type::INTEGER},
                      .defaultValue = Integer(-1),
                  },
              },
          .outputs =
              {
                  Port{
                      .tag = Ports::Output,
                      .typeInfo = {Type::BOOLEAN},
                      .defaultValue = false,
                  },
              },
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryLoops,
                      },
              },
      },
  };
}

void LoopCountPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Loop& input = ctx.readLoop(Ports::Input);
  ctx.writeLoop(
      Count,
      {Value(static_cast<Integer>(std::min(input.size(), LoopMaxCount)))});
}

std::vector<Patch> LoopCountPatch::prototypePatches() const {
  return {
      Patch{
          .builtin = Builtin::LOOP_COUNT,
          .name = "Loop Count",
          .inputs =
              {
                  Port{
                      .name = "Loop",
                      .tag = Ports::Input,
                      .typeInfo = {Type::INTEGER},
                      .defaultValue = 0,
                      .editorData = PortEditorData{.hiddenValue = true},
                  },
              },
          .outputs =
              {
                  Port{
                      .tag = Ports::Count,
                      .typeInfo = {Type::INTEGER},
                      .defaultValue = 0,
                  },
              },
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .aliases = {"Length"},
                          .category = kEditorDataLibraryInfoCategoryLoops,
                      },
              },
      },
  };
}
} // namespace diamond::engine
