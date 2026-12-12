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

// An Apple/SwiftUI-style spring animation patch. Unlike `SpringAnimationPatch`
// (a numerical RK4 integrator parameterized by tension/friction), this patch is
// driven by the closed-form `AnalyticSpringSolver` and is parameterized by
// Response + Damping, matching SwiftUI's `.spring(response:
// damping:)`. Because the solver evaluates the exact closed-form
// solution per step, the animation is independent of frame rate / timestep
// size. Retargeting and gesture-velocity handoff work the same way as
// `SpringAnimationPatch`.
class FluidSpringAnimationPatch final
    : public PatchMultiPrototype<FluidSpringAnimationPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_float);

  enum Ports : PortTag {
    Number = 1, // displayed as "Value"; named Number to avoid shadowing the
                // `Value` type in member functions.
    Response = 10,
    Damping = 11,
    GestureActive = 12,
    GestureVelocity = 13,

    Output = 100,
    Settled = 101,
  };

  PATCH_PROTOTYPE_USES_STATE

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::FLUID_SPRING_ANIMATION,
        .name = "Fluid Spring Animation",
        .inputs =
            {
                Port{
                    .name = "Value",
                    .tag = Ports::Number,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData =
                        PortEditorData{
                            .isVariant = true,
                        }},
                Port{
                    .name = "Response",
                    .tag = Ports::Response,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 0.5,
                },
                Port{
                    .name = "Damping",
                    .tag = Ports::Damping,
                    .typeInfo = TypeInfo{Type::FLOAT},
                    .defaultValue = 0.825,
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
                Port{
                    .name = "Settled",
                    .tag = Ports::Settled,
                    .typeInfo = TypeInfo{Type::BOOLEAN},
                    .defaultValue = false,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases = {"Spring", "Fluid", "Bouncy", "Animation"},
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
