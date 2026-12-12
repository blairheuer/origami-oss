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

namespace diamond::engine {
struct PatchIndexPath;

/// This can answer whether the layer with the given PatchIndexPath
/// has been marked as interactive.
class ILayerIsInteractiveProvider {
 public:
  /// Returns whether hoverable layers have changed on this frame.
  virtual bool interactiveLayersChanged(
      const FrameNumber frameNumber) const = 0;

  /// Returns whether the layer is marked interactive.
  virtual bool layerIsInteractive(const PatchIndexPath& layerPath) const = 0;

  virtual ~ILayerIsInteractiveProvider() {}
};
} // namespace diamond::engine
