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

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "../util/shortcutkey_utils.h"
#include "prototype.h"

namespace diamond::engine {
using namespace shortcut;

template <class Subclass>
class BaseSplitterPatch : public PatchMultiPrototype<Subclass> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_any_type);

  enum Ports : PortTag {
    INPUT = 1,
    RESULT = 2,
  };

  static inline bool canWriteValueAsIs(
      const Type valueType,
      const Type splitterType,
      const Subtype splitterSubtype) {
    // Value type and splitter type are the same, so write as is, except for the
    // color type.
    return (valueType == splitterType && splitterType != Type::COLOR)
        // Value type is a resource, so write it as is.
        || typeIsResource(valueType)
        // NOTE: Unclear why historically, but Paths are passed through as is.
        || valueType == Type::PATH
        // NOTE: Avoid casting PatchIndexPath because our splitter type may be a
        // static Layer which is an Unstructured subtype that has been rewritten
        // as a PatchIndexPath and casting that back to Unstructured will remove
        // any meaning from the value.
        || valueType == Type::PATCH_INDEX_PATH;
  }

  static inline bool valueContainsUnstructuredResource(const Value& value) {
    return value.type() == Type::UNSTRUCTURED &&
        value.asUnstructuredRefOrCopy().unstructured.type() ==
        Unstructured::Type::RESOURCE_REFERENCE;
  }

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    // If the force on write is enabled, just use that and return since it
    // basically is meant to replicate this functionality on all patches.
    if (diamond::engine::preferences::forceTypesOnAllOutputPorts()) {
      ctx.writeLoop(Ports::RESULT, ctx.readLoop(Ports::INPUT));
      return;
    }

    const Loop& loop = ctx.readLoop(INPUT);
    const LoopCount loopCount = loop.size();

    // Iterate through the loop to find the first loop index that must be
    // rewritten.
    LoopIndex loopIndex = 0;
    while (loopIndex < loopCount &&
           canWriteValueAsIs(loop.at(loopIndex).type(), T, S)) {
      loopIndex++;
    }

    // If we made it through the whole loop, then we can pass it through as is.
    if (loopIndex == loopCount) {
      ctx.writeLoop(RESULT, loop);
      return;
    }

    // If we did not make it through the loop, then make a copy and continue
    // where we left off, checking if we need to update and updating if needed.
    const bool valueTypeIsResource = typeIsResource(T);
    const bool valueTypeIsColor = (T == Type::COLOR);
    Loop updatedLoop = loop;
    for (; loopIndex < loopCount; loopIndex++) {
      const Value& value = loop.at(loopIndex);
      if (canWriteValueAsIs(value.type(), T, S)) {
        // Nothing to do for this index
      } else if (
          valueTypeIsResource && !valueContainsUnstructuredResource(value)) {
        // Splitter type is a resource, but value type is not convertible, so
        // write default value for resource type.
        updatedLoop[loopIndex] = Value::defaultValue(T);
      } else if (valueTypeIsColor) {
        // For Type::COLOR, convert to GradientColor.
        updatedLoop[loopIndex] =
            Value(engine::clamp(static_cast<GradientColor>(value), 0., 1.));
      } else {
        // If we get here, then we need to cast the value to the splitter type.
        updatedLoop[loopIndex] = value.asType(T);
      }
    }

    ctx.writeLoop(RESULT, std::move(updatedLoop));
  };

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::SPLITTER,
        .name = "Splitter",
        .inputs =
            {
                Port{
                    .tag = Ports::INPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::RESULT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .hiddenValue = true,
                        },
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .hotkeys = {SplitterShortcut},
                        .tags = {kEditorDataLibraryInfoTagImportant},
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

class SplitterPatch final : public BaseSplitterPatch<SplitterPatch> {};
} // namespace diamond::engine
