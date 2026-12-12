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

#include "MousePatch.h"

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/touch.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
const folly::F14FastSet<PatchObservedEvent>& MousePatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientTouches,
      PatchObservedEvent::ClientMouseData,
  };
  return observedEvents;
}

void MousePatch::evaluate(IPatchEvaluationContext& ctx) const {
  bool leftDown = false;
  bool rightDown = false;
  bool middleDown = false;

  std::optional<FloatVec2> location = std::nullopt;
  if (const auto& touches = ctx.touches(); !touches.empty()) {
    // Has a touch, so consider to be down and use location from touch.
    const auto& touch = std::begin(touches);
    location = touch->location;
    switch (touch->mouseButton) {
      case diamond::engine::MouseButton::Left:
        leftDown = true;
        break;
      case diamond::engine::MouseButton::Right:
        rightDown = true;
        break;
      case diamond::engine::MouseButton::Middle:
        middleDown = true;
        break;
      case diamond::engine::MouseButton::None:
      default:
        break;
    }
  } else if (const auto& mousePosition = ctx.mousePosition();
             mousePosition.has_value()) {
    // No touches, but mouse position, so use location.
    location = mousePosition->location;
  }

  const auto& mouseScrollingDelta = ctx.mouseScrollingDelta();

  // Consider to be "mousing" if we have a mouse location or scrolling data.
  const bool mousing = location.has_value() ||
      !diamond::math::FloatIsZero(mouseScrollingDelta.x) ||
      !diamond::math::FloatIsZero(mouseScrollingDelta.y);

  ctx.writeLoop(Ports::Down, Loop{leftDown});
  ctx.writeLoop(Ports::Right, Loop{rightDown});
  ctx.writeLoop(Ports::Middle, Loop{middleDown});
  ctx.writeLoop(Ports::Location, Loop{location.value_or(FloatVec2Zero)});
  ctx.writeLoop(Ports::ScrollingDelta, Loop{mouseScrollingDelta});

  if (mousing) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch MousePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MOUSE,
      .name = "Mouse",
      .prototype = "builtin.mouse",
      .outputs =
          {
              Port{
                  .name = "Left",
                  .tag = Ports::Down,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Right",
                  .tag = Ports::Right,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Middle",
                  .tag = Ports::Middle,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Position",
                  .tag = Ports::Location,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              Port{
                  .name = "Scroll Velocity",
                  .tag = Ports::ScrollingDelta,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                      .deviceType = kEditorDataLibraryInfoDeviceTypeDesktop,
                  },
          },
  };
}
} // namespace diamond::engine
