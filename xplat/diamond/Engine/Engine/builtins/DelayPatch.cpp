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

#include "DelayPatch.h"

namespace diamond::engine {
std::unique_ptr<PatchState> DelayPatch::initialState() const {
  return std::make_unique<DelayPatchState>();
};

std::vector<std::string> DelayPatch::getDelayWhenEnumOptions() const {
  // NOTE: Make sure that this lines up with the order defined in Curves.
  return {
      "Always", // DelayWhen::Always
      "When Increasing", // DelayWhen::Increasing
      "When Decreasing", // DelayWhen::Descreasing
  };
}
} // namespace diamond::engine
