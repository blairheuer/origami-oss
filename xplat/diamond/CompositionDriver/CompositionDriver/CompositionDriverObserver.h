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

#include <memory>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/types.h>

namespace diamond::client {

/// A CompositionDriverObserver will be notified by the CompositionDriver about
/// the timing for displaying frames.
class CompositionDriverObserver {
 public:
  /// When the frame rate on the CompositionDriver has changed.
  /// This will be sent at least once for every new CompositionDriverObsever.
  virtual void onFrameRateChange(const engine::Integer frameRate) = 0;

  /// When every new frame needs to be displayed. The Parameter is the time
  /// ellapsed between the prev frame and this one.
  virtual void onNewFrame(const engine::Float ms) = 0;

  virtual DIdentifier identifier() const {
    return identifier_;
  }

  virtual ~CompositionDriverObserver() = default;

 private:
  DIdentifier identifier_{DIdentifierCreate()};
};
} // namespace diamond::client
