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

#include "TouchesPatch.h"

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/touch.h>
#include <folly/container/F14Set.h>
#include "PatchState.h"

namespace diamond::engine {
const folly::F14FastSet<PatchObservedEvent>& TouchesPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientTouches,
  };
  return observedEvents;
}

void TouchesPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto& touches = ctx.touches();
  const bool hasTouches = !touches.empty();

  Unstructured::Array touchArr = {};
  touchArr.reserve(touches.size());
  for (const auto& t : touches) {
    touchArr.emplace_back(t.asUnstructured());
  }
  ctx.writeLoop(Ports::Touches, Loop{Unstructured(std::move(touchArr))});

  // Schedule to potentially clear touches on next frame.
  if (hasTouches) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch TouchesPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TOUCHES,
      .name = "Touches",
      .prototype = "builtin.touches",
      .outputs =
          {
              Port{
                  .name = "Touches",
                  .tag = Touches,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured(Unstructured::Array()),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
}
} // namespace diamond::engine
