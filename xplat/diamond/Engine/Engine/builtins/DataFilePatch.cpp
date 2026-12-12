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

#include "DataFilePatch.h"

#include <sstream>

#include <diamond/foundation/DataFileResource.h>
#include <diamond/foundation/editor_data.h>
#include "PatchState.h"

namespace diamond::engine {
void DataFilePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();

  // Note: The resource that this refers to could be a "live" file, but we never
  // update resources directly, but rather "replace" them with new resources.
  // When this replace happens, the input that has the resource identifier will
  // be updated and become dirty, so we only need to run this when inputs
  // change.
  const Loop& inputLoopResource = ctx.readLoop(Ports::Resource);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  // This is probably not loopable, but this is implemented in a loop-aware way
  // to be flexible.
  for (const ID rid : inputLoopResource) {
    if (rid != IDInvalid) {
      // Update based on the resource.
      const auto& resource = ctx.getResource(rid);
      if (resourceIsDataFile(resource)) {
        outputLoop.emplace_back(resourceAsDataFile(resource)->parsed());
        continue;
      }
    }

    outputLoop.emplace_back(Unstructured::empty());
  }

  ctx.writeLoop(Ports::Contents, std::move(outputLoop));
}

Patch DataFilePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DATA_FILE,
      .name = "JSON File",
      .prototype = "builtin.dataFile",
      .inputs =
          {
              Port{
                  .tag = Ports::Resource,
                  .typeInfo = {Type::DATAFILE},
                  .defaultValue = 0,
                  .editorData = PortEditorData{.hidden = true},
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::Contents,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured::empty(),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagHidden},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};
} // namespace diamond::engine
