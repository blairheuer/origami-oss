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
#include "prototype.h"

namespace diamond::engine {
class TextTransformPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Text = 1,
    Transform = 2,
    Result = 3,
  };

  enum Transform {
    Uppercase,
    Lowercase,
    Capitalize,
  };

  static std::vector<std::string> TransformStrings() {
    return {"Uppercase", "Lowercase", "Capitalize"};
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override {
    return Patch{
        .builtin = Builtin::TEXT_TRANSFORM,
        .name = "Text Transform",
        .inputs =
            {
                Port{
                    .name = "Text",
                    .tag = Ports::Text,
                    .typeInfo = {Type::STRING},
                    .defaultValue = "",
                },
                Port{
                    .name = "Transform",
                    .tag = Ports::Transform,
                    .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                    .defaultValue = Transform::Uppercase,
                    .editorData =
                        PortEditorData{
                            .enumOptions = TransformStrings(),
                        },
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::Result,
                    .typeInfo = {Type::STRING},
                    .defaultValue = false,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .aliases =
                            {"string",
                             "case",
                             "uppercase",
                             "lowercase",
                             "upper",
                             "lower",
                             "capital",
                             "capitalize",
                             "text uppercase",
                             "text lowercase",
                             "text capital",
                             "text capitalize"},
                        .tags = {kEditorDataLibraryInfoTagUnimportant},
                        .category = kEditorDataLibraryInfoCategoryText,
                    },
            },
    };
  }
};
} // namespace diamond::engine
