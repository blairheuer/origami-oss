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

#include <algorithm>
#include <random>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "Mutation.h"
#include "prototype.h"

namespace diamond::engine {
template <class Mutation>
class LoopMutationPatch final
    : public PatchMultiPrototype<LoopMutationPatch<Mutation>> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    Input = 100,
    Item = 200,
    Index = 300,
    Operate = 400,

    Output = 1000,
    IndexOutput = 2000,
  };

  LoopMutationPatch(const Builtin builtin, const std::string& name)
      : builtin_(builtin), mutationName_(name), patchName_("Loop " + name) {}

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    const Loop& inputLoopItem = ctx.readLoop(Ports::Item);
    const Loop& inputLoopIndex = ctx.readLoop(Ports::Index);
    const Loop& inputLoopOperate = ctx.readLoop(Ports::Operate);

    // Note: This patch is loop aware and just reads the 0th loop index from
    // some of the inputs, ignoring any looping they may have.
    const LoopIndex loopIndex = 0;

    // If our input loop has changed, then use that for the loop to mutated,
    // otherwise read the output loop to continue mutating that.
    Loop newLoop = ctx.isDirtyAtLoopIndex(Ports::Input, loopIndex)
        ? ctx.readLoop(Ports::Input)
        : ctx.readOutputLoop(Ports::Output);

    Mutation mutation_;
    if (!mutation_.requiresPulse() ||
        (valueAtLoopIndex(inputLoopOperate, loopIndex) &&
         ctx.isDirtyAtLoopIndex(Ports::Operate, loopIndex))) {
      if (mutation_.requiresIndex()) {
        const Integer index = sanitizeUserProvidedLoopIndex(
            newLoop, valueAtLoopIndex(inputLoopIndex, loopIndex));
        mutation_.mutate(newLoop, inputLoopItem, index);
      } else {
        mutation_.mutate(newLoop, inputLoopItem);
      }
    }

    Loop newLoopIndices;
    newLoopIndices.reserve(newLoop.size());
    for (Integer idx = 0; idx < newLoop.size(); idx++) {
      newLoopIndices.emplace_back(idx);
    }

    ctx.writeLoop(Ports::Output, std::move(newLoop));
    ctx.writeLoop(Ports::IndexOutput, std::move(newLoopIndices));
  }

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    Mutation mutation_;

    return Patch{
        .builtin = builtin_,
        .name = patchName_,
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
                Port{
                    .name = "Value",
                    .tag = Ports::Item,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{.hidden = !mutation_.requiresValue()},
                },
                Port{
                    .name = "Index",
                    .tag = Ports::Index,
                    .typeInfo = TypeInfo{Type::INTEGER},
                    .editorData =
                        PortEditorData{.hidden = !mutation_.requiresIndex()},
                },
                Port{
                    .name = mutationName_,
                    .tag = Ports::Operate,
                    .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                    .editorData =
                        PortEditorData{.hidden = !mutation_.requiresPulse()},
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
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }

 private:
  const Builtin builtin_;
  const std::string mutationName_;
  const std::string patchName_;
};

namespace LoopMutations {
// Loop Mutation Operations

// Append - Just insert the items at the end of the loop
struct Append final : public Mutation {
 public:
  void mutate(Loop& input, const Loop& values, Loop::size_type = 0) override {
    input.insert(input.end(), values.begin(), values.end());
  }
};

// Insert item at the specified index
struct Insert final : public Mutation {
 public:
  void mutate(Loop& input, const Loop& values, Loop::size_type index = 0)
      override {
    if (index < input.size()) {
      input.insert(input.begin() + index, values.begin(), values.end());
    } else {
      // Just delegate to the append mutation for out of range index
      Append append;
      append.mutate(input, values);
    }
  }

  bool requiresIndex() override {
    return true;
  }
};

// Removes the last item from the loop
struct Remove final : public Mutation {
 public:
  void mutate(Loop& input, const Loop&, Loop::size_type = 0) override {
    if (!input.empty()) {
      input.pop_back();
    }
  }

  bool requiresValue() override {
    return false;
  }
};

// Removes the item at the specified index
struct Delete final : public Mutation {
 public:
  void mutate(Loop& input, const Loop&, Loop::size_type index = 0) override {
    if (index < input.size()) {
      input.erase(input.begin() + index);
    }
  }

  bool requiresValue() override {
    return false;
  }

  bool requiresIndex() override {
    return true;
  }
};

// Randomly shuffles the items in the loop
struct Shuffle final : public Mutation {
 public:
  void mutate(Loop& input, const Loop&, Loop::size_type = 0) override {
    std::random_device rd;
    std::mt19937 rng(rd());
    std::shuffle(input.begin(), input.end(), rng);
  }

  bool requiresValue() override {
    return false;
  }

  bool requiresIndex() override {
    return false;
  }
};

// Dedupe - remove any values that are considered equal
struct Dedupe final : public Mutation {
 public:
  void mutate(Loop& input, const Loop&, Loop::size_type = 0) override {
    // Just like the best dedupe algorithm of all time - didn't use std::set
    // because we don't have hash functions on Value
    Loop visited;
    for (auto it = input.begin(); it != input.end();) {
      if (std::find(visited.begin(), visited.end(), *it) != visited.end()) {
        // Found, so erase
        it = input.erase(it);
      } else {
        // First time so visit this value
        visited.push_back(*it);
        ++it;
      }
    }
  }

  bool requiresValue() override {
    return false;
  }

  bool requiresPulse() override {
    return false;
  }
};

struct Replace final : public Mutation {
 public:
  void mutate(Loop& input, const Loop& values, Loop::size_type index = 0)
      override {
    if (index < input.size()) {
      input.erase(input.begin() + index);
      input.insert(input.begin() + index, values.begin(), values.end());
    }
  }

  bool requiresValue() override {
    return true;
  }

  bool requiresIndex() override {
    return true;
  }
};
} // namespace LoopMutations
} // namespace diamond::engine
