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

#include "VirtualTouchPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/touch.h>
#include "../util/VirtualTouchUtils.h"

namespace diamond::engine {
void VirtualTouchPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopDown = ctx.readLoop(Ports::Down);
  const Loop& inputLoopPosition = ctx.readLoop(Ports::Position);
  const Loop& inputLoopForce = ctx.readLoop(Ports::Force);

  std::vector<Touch> touches;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const bool touchDown = valueAtLoopIndex(inputLoopDown, loopIndex);
    if (touchDown) {
      touches.emplace_back(generateVirtualTouch(
          ctx,
          // The identifier just needs to be unique and consistent.
          (ID)(ctx.patchIndexPathAtLoopIndex(loopIndex).legacyPatchID() +
               loopIndex),
          valueAtLoopIndex(inputLoopPosition, loopIndex),
          valueAtLoopIndex(inputLoopForce, loopIndex),
          MouseButton::None));
    }
  }

  if (!touches.empty()) {
    ctx.addVirtualTouchesForNextFrame(std::move(touches));

    // Keep scheduled while any touch is down to keep sending.
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch VirtualTouchPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::VIRTUAL_TOUCH,
      .name = "Virtual Touch",
      .prototype = "builtin.virtualTouch",
      .inputs =
          {
              Port{
                  .name = "Down",
                  .tag = Ports::Down,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Position",
                  .tag = Ports::Position,
                  .typeInfo = TypeInfo{Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = FloatVec2Zero,
              },
              Port{
                  .name = "Force",
                  .tag = Ports::Force,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.,
              },
          },
      .outputs = {},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagHidden,
                          },
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};
} // namespace diamond::engine
