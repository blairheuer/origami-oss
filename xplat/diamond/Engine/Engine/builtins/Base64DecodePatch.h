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
#include <diamond/foundation/type_classes.h>
#include "prototype.h"

namespace diamond::engine {
class Base64DecodePatch final : public PatchMultiPrototype<Base64DecodePatch> {
 public:
  SUPPORTS_TYPE_VARIANCE(is_base64_decode);

  enum Ports : PortTag {
    Base64String = 1001,
    Queue = 1002,

    Loading = 2000,
    Output = 2001,
  };

  PATCH_PROTOTYPE_USES_STATE;

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const;

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::BASE64_DECODE,
        .name = "Decode",
        .inputs =
            {
                Port{
                    .name = "Text",
                    .tag = Ports::Base64String,
                    .typeInfo = {Type::STRING},
                    .defaultValue = "",
                },
                Port{
                    .name = "Queue",
                    .tag = Ports::Queue,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },
            },
        .outputs =
            {
                Port{
                    .name = "Loading",
                    .tag = Ports::Loading,
                    .typeInfo = {Type::BOOLEAN},
                    .defaultValue = false,
                },
                Port{
                    .name = portNameForTypeInfo(typeInfo, false),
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
                        .tags = {kEditorDataLibraryInfoTagUnimportant},
                        .category = kEditorDataLibraryInfoCategoryData,
                        .isDefaultVariant = (T == Type::IMAGE),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  };
};
} // namespace diamond::engine
