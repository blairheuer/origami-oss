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

#include <optional>

#include <diamond/foundation/touch.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
struct PatchIndexPath;

enum class GesturePhase : short {
  Cancelled = 0,
  Started,
  Recognized,
  Ended,
};

enum class MultipleGestureProcessing : short {
  Allow = 0,
  Discard,
};

struct GestureTouchesState {
  std::optional<Touch> touch = std::nullopt;
  std::optional<Float> timestamp = 0.0;
  FloatVec2 initialPosition = FloatVec2Zero;
  FloatVec2 globalPosition = FloatVec2Zero;
  bool touchMoved = false;

  bool tapped = false;
  GesturePhase longPressed = GesturePhase::Cancelled;
};

/// Call this method continually (evaluate method on patches) to detect touch
/// gestures.
/// @param prevState The previous state.
/// @param layerPath The layer that has the touches.
/// @param touches An array of all the touches from the client state.
/// @param timestamp The current time from the engine.
/// @param gestureOption Whether it should discard a tap event after a long
/// press or keep both of them.
GestureTouchesState processGestureTouch(
    const GestureTouchesState& prevState,
    const PatchIndexPath& layerPath,
    const std::vector<Touch>& touches,
    const Float timestamp,
    const MultipleGestureProcessing gestureOption);
} // namespace diamond::engine
