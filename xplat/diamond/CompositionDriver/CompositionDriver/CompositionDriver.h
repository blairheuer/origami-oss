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

#include "CompositionDriverObserver.h"

#include <memory>

#include <diamond/foundation/types.h>

namespace diamond::client {

/// A CompositionDriver is a class that coordinates the time of frame rendering.
/// That is synchronized (when possible) with the display refresh rate.
class CompositionDriver final {
 public:
  explicit CompositionDriver();

  /// Sets the preferred frame rate for the choreographer.
  /// Doesn't necessarily mean that is able to run at the specified frame rate.
  void setFrameRate(const engine::Integer frameRate);

  /// Returns the current frame at which is trying to run.
  engine::Integer frameRate() const;

  void addObserver(std::weak_ptr<CompositionDriverObserver> observer);

  void removeObserver(std::weak_ptr<CompositionDriverObserver> observer);

 private:
  struct CompositionDriverImpl;
  // Needs to be shared_ptr because sometimes used as a weak_ptr.
  std::shared_ptr<CompositionDriverImpl> pImpl_;
};
} // namespace diamond::client
