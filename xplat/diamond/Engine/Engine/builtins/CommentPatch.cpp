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

#include "CommentPatch.h"

#include <diamond/foundation/comment_colors.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void CommentPatch::evaluate(IPatchEvaluationContext& /* ctx */) const {}

Patch CommentPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::COMMENT,
      .name = "Comment",
      .prototype = "builtin.comment",
      .inputs =
          {
              Port{
                  .name = "Size",
                  .tag = Ports::Size,
                  .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Size},
                  .defaultValue = (FloatVec2){0, 0},
                  .editorData =
                      PortEditorData{
                          .hidden = true,
                      },
              },
              Port{
                  .name = "Color Enum",
                  .tag = Ports::ColorEnum,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = CommentColor::Gray,
                  .editorData =
                      PortEditorData{
                          .hidden = true,
                          .enumOptions = commentColorNames(),
                      },
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
}
} // namespace diamond::engine
