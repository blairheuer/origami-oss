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
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/value.h>
#include "../util/shortcutkey_utils.h"
#include "prototype.h"

namespace diamond::engine {
class BouncyPatch final : public PatchMultiPrototype<BouncyPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_float);

  enum Ports : PortTag {
    VALUE = 1,
    BOUNCINESS = 10,
    SPEED = 11,
    OUTPUT = 100,
  };

  PATCH_PROTOTYPE_USES_STATE;

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::BOUNCY,
        .name = "Pop Animation",
        .inputs =
            {
                Port{
                    .name = "Number",
                    .tag = Ports::VALUE,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        }},
                Port{
                    .name = "Bounciness",
                    .tag = Ports::BOUNCINESS,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 5.0,
                },
                Port{
                    .name = "Speed",
                    .tag = Ports::SPEED,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 10.0,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Progress",
                    .tag = Ports::OUTPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        }},
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Bouncy", "Spring", "Animation"},
                        .hotkeys = {shortcut::PopAnimationShortcut},
                        .tags = {kEditorDataLibraryInfoTagImportant},
                        .category = kEditorDataLibraryInfoCategoryAnimation,
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const;
};
} // namespace diamond::engine
