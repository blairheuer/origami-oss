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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/keyboard_type.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
// Engine -> Renderer:
// RendererTextInputStatus resides in render_text_input.fbs

// Renderer -> Engine
struct RendererTextInput {
  PatchIndexPath layerPath;
  int64_t lastChangedFrame = 0;
  std::string text = {};
  bool enterPressed = false;
  double keyboardHeight = 0.0;
  double keyboardProgress = 0.0;
  bool fakeKeyboardTapped = false;

  void clearTransient() {
    enterPressed = false;
    fakeKeyboardTapped = false;
  }

  const bool operator==(const RendererTextInput& other) const {
    return layerPath == other.layerPath &&
        lastChangedFrame == other.lastChangedFrame && text == other.text &&
        enterPressed == other.enterPressed &&
        fakeKeyboardTapped == other.fakeKeyboardTapped &&
        math::FloatsEqual(keyboardHeight, other.keyboardHeight) &&
        math::FloatsEqual(keyboardProgress, other.keyboardProgress);
  }
};
} // namespace diamond::engine
