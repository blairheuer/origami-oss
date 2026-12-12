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
#include "prototype.h"

namespace diamond::engine {
class SpringAnimationOptimizedPatch final
    : public PatchMultiPrototype<SpringAnimationOptimizedPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_float);

  enum Ports : PortTag {
    Number = 1,
    Mass = 10,
    Tension = 11,
    Friction = 12,
    GestureActive = 13,
    GestureVelocity = 14,

    Output = 100,
  };

  PATCH_PROTOTYPE_USES_STATE

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::SPRING_ANIMATION,
        .name = "Spring Animation",
        .inputs =
            {
                Port{
                    .name = "Number",
                    .tag = Ports::Number,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        }},
                Port{
                    .name = "Mass",
                    .tag = Ports::Mass,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 1.0,
                },
                Port{
                    .name = "Tension",
                    .tag = Ports::Tension,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 130.50,
                },
                Port{
                    .name = "Friction",
                    .tag = Ports::Friction,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 18.85,
                },
                Port{
                    .name = "Gesture Active",
                    .tag = Ports::GestureActive,
                    .typeInfo = TypeInfo{Type::BOOLEAN},
                    .defaultValue = false,
                },
                Port{
                    .name = "Gesture Velocity",
                    .tag = Ports::GestureVelocity,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 0.0,
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::Output,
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
                        .hotkeys = {},
                        .tags = {kEditorDataLibraryInfoTagImportant},
                        .category = kEditorDataLibraryInfoCategoryAnimation,
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const;
};
} // namespace diamond::engine
