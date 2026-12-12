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
#include <diamond/foundation/types.h>

namespace diamond::engine {
struct SgEmgGestureState {
  Bool is_pinching = false;

  // The below values can only be non zero if is_pinching is true
  // This is because the OS doesn't not send position or orientation
  // when the user is has not pinched
  FloatVec2 raw_position = {0.0, 0.0};
  Float raw_wrist_orientation = 0.0;
  std::optional<Float> wrist_roll_percentage = std::nullopt;
  std::optional<FloatVec2> pan_position = std::nullopt;
};
} // namespace diamond::engine
