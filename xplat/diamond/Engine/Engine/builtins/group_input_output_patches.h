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
#include "splitter.h"

namespace diamond::engine {
#pragma mark - Group Input

class GroupInputPatch final : public BaseSplitterPatch<GroupInputPatch> {
 public:
  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::SPLITTER,
        .name = "Input",
        .prototype = "builtin.group.input",
        .inputs =
            {
                Port{
                    .tag = Ports::INPUT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                    .editorData = PortEditorData{.hidden = true},
                },
            },
        .outputs =
            {
                Port{
                    .tag = Ports::RESULT,
                    .typeInfo = typeInfo,
                    .defaultValue = defaultValue,
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagHidden},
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

#pragma mark - Group Output

class GroupOutputPatch final : public BaseSplitterPatch<GroupOutputPatch> {
 public:
  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    TypeInfo typeInfo{T, S};
    Value defaultValue = Value::defaultValue(T);

    return Patch{
        .builtin = Builtin::SPLITTER,
        .name = "Output",
        .prototype = "builtin.group.output",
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
                    .editorData = PortEditorData{.hidden = true},
                },
            },
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .tags = {kEditorDataLibraryInfoTagHidden},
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
} // namespace diamond::engine
