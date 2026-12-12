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

#include "TouchGestureHelpers.h"

namespace diamond::engine {
const Float tapThresholdDistance = 4.0;
const Float longPressThresholdTime = 0.5;

GestureTouchesState processGestureTouch(
    const GestureTouchesState& prevState,
    const PatchIndexPath& layerPath,
    const std::vector<Touch>& touches,
    const Float timestamp,
    const MultipleGestureProcessing gestureOption) {
  bool tapped = false;
  bool touchMoved = false;
  GestureTouchesState newState = prevState;

  std::optional<Touch> currentTouch = std::nullopt;
  for (const auto& t : touches) {
    // Match either no layer selected or if the touch considers it a hit.
    if (layerPath.empty() || t.doesHit(layerPath)) {
      currentTouch = t;
      break;
    }
  }

  if (currentTouch.has_value()) {
    if (prevState.longPressed == GesturePhase::Cancelled) {
      newState.timestamp = timestamp;
      newState.longPressed = GesturePhase::Started;
    }
  }

  const auto& prevTouch = prevState.touch;
  if ((currentTouch.has_value() ? currentTouch->identifier : IDInvalid) !=
      (prevTouch.has_value() ? prevTouch->identifier : IDInvalid)) {
    // If the identifier changed (if either optional is ::none, consider the id
    // 0)
    if (prevTouch) {
      tapped = !prevState.touchMoved;
    }

    // Store the initial position only once when we first get this touch
    if (currentTouch) {
      newState.initialPosition = currentTouch->layerLocation;
      newState.globalPosition = currentTouch->location;
      touchMoved = false;
    }
  } else if (
      currentTouch && prevTouch &&
      currentTouch->identifier == prevTouch->identifier) {
    // If the identifier is the same as last frame
    touchMoved = prevState.touchMoved ||
        length(prevState.globalPosition - currentTouch->location) >
            tapThresholdDistance;
  } else {
    // no touch?
    touchMoved = false;
    tapped = false;
  }

  if (currentTouch.has_value() && prevTouch.has_value() &&
      prevState.timestamp.has_value() &&
      prevState.longPressed == GesturePhase::Started && !touchMoved) {
    const Float deltaTime = timestamp - prevState.timestamp.value();
    if (deltaTime > longPressThresholdTime) {
      newState.longPressed = GesturePhase::Recognized;
    }
  }

  if (prevState.longPressed == GesturePhase::Recognized) {
    newState.longPressed = GesturePhase::Ended;
  }

  // Probably don't need this
  if (tapped && prevState.longPressed != GesturePhase::Ended) {
    newState.longPressed = GesturePhase::Cancelled;
  }

  if (!currentTouch.has_value()) {
    newState.longPressed = GesturePhase::Cancelled;
  }

  const bool shouldAllowMultipleGestures =
      gestureOption == MultipleGestureProcessing::Allow;
  if (!shouldAllowMultipleGestures &&
      ((prevState.longPressed == GesturePhase::Ended) ||
       (prevState.longPressed == GesturePhase::Recognized))) {
    tapped = false;
  }

  newState.touchMoved = touchMoved;
  newState.touch = std::move(currentTouch);
  newState.tapped = tapped;

  return newState;
}
} // namespace diamond::engine
