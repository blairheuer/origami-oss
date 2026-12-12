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

#include "KeyboardPatch.h"

#include <diamond/foundation/editor_data.h>
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"

namespace diamond::engine {
const folly::F14FastSet<PatchObservedEvent>& KeyboardPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientKeyboard,
  };
  return observedEvents;
}

inline static bool keyIsDown(
    const std::string& key,
    const std::vector<std::string>& keys) {
  // Check if desired key is down.
  if (!key.empty() && !keys.empty()) {
    const auto iter = std::find(keys.cbegin(), keys.cend(), key);
    return iter != keys.cend();
  }
  return false;
}

void KeyboardPatch::evaluate(IPatchEvaluationContext& ctx) const {
  bool anyDown = false;
  const auto& keys = ctx.keysDown();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopKey = ctx.readLoop(Ports::Key);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const std::string key : inputLoopKey) {
    if (keyIsDown(key, keys)) {
      outputLoop.emplace_back(true);
      anyDown = true;
    } else {
      outputLoop.emplace_back(false);
    }
  }

  ctx.writeLoop(Ports::Down, std::move(outputLoop));

  if (anyDown) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch KeyboardPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::KEYBOARD,
      .name = "Keyboard",
      .prototype = "builtin.keyboard",
      .inputs =
          {
              Port{
                  .name = "Key",
                  .tag = Ports::Key,
                  .typeInfo = {Type::STRING, SubtypeString::Keystroke},
                  .defaultValue = " ",
              },
          },
      .outputs =
          {
              Port{
                  .name = "Down",
                  .tag = Ports::Down,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {shortcut::KeyboardPatchShortcut},
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
}
} // namespace diamond::engine
