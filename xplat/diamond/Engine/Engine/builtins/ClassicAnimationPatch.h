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

#include <diamond/foundation/easing_functions.h>
#include <diamond/foundation/editor_data.h>
#include "../util/shortcutkey_utils.h"
#include "prototype.h"

namespace diamond::engine {
class ClassicAnimationPatch final
    : public PatchMultiPrototype<ClassicAnimationPatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_float);

  enum Ports : PortTag {
    Number = 1,
    Duration = 2,
    Curve = 3,
    Progress = 10,
  };

  PATCH_PROTOTYPE_USES_STATE;

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);
    return Patch{
        .builtin = Builtin::CLASSIC_ANIMATION,
        .name = "Classic Animation",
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
                    .name = "Duration",
                    .tag = Ports::Duration,
                    .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Duration},
                    .defaultValue = 0.4,
                },
                Port{
                    .name = "Curve",
                    .tag = Ports::Curve,
                    .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                    .defaultValue = EasingFunction::Linear,
                    .editorData =
                        PortEditorData{
                            .enumOptions = easingFunctionNames(),
                        },
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::Progress,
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
                        .hotkeys = {shortcut::ClassicAnimationShortcut},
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

 private:
  std::vector<std::string> getCurveEnumOptions();
};
} // namespace diamond::engine
