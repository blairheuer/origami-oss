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
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/renderer_haptic.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map-fwd.h>
#include <folly/container/F14Set-fwd.h>
#include <optional>
#include "EvaluatorType.h"
#include "ObservedValuesSnapshot.h"

namespace diamond::engine {
class RendererPatchInfo;
struct Connection;
struct RendererTextInputStatus;
struct PatchIndexPath;
struct WireConsoleMessage;

/// Interface for Evaluators that are passed to RendererBridges.
class IRendererBridgeEvaluator {
 public:
  virtual EvaluatorType evaluatorType(void) const = 0;

  virtual bool paused(void) const = 0;

  /// Performs evaluation for one frame.
  virtual void stepFrame(void) = 0;

  virtual FrameNumber frameNumber(void) const = 0;

  virtual void addCapturedResource(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum,
      const ID resourceID) = 0;

  virtual void setShouldRenderDisabledArtboards(
      bool shouldRenderDisabledArtboards) = 0;

  virtual RenderState sparseRenderStateSinceFrame(
      const FrameNumber frameNumber) const = 0;
  virtual std::shared_ptr<RenderState> sparseRenderStateSinceFramePtr(
      const FrameNumber frameNumber) const = 0;

  virtual const RendererPatchInfo& rendererPatchInfo(void) const = 0;

  virtual DeviceOrientationState getDeviceOrientationState(void) const = 0;

  virtual const RendererTextInputStatus& textInputStatus(void) const = 0;

  /// Returns the set of patches with errors.
  virtual const folly::F14FastSet<PortID>& getErrorPatches() const = 0;

  /// Returns (and consumes) the outstanding console log messages.
  virtual std::vector<WireConsoleMessage> getConsoleLogMessages(void) = 0;

  virtual void setObservedValueContext(
      const ID evaluatorID,
      const PatchIndexPath& instancePath,
      const LoopIndex loopIndex,
      const folly::F14FastSet<PortID>& fullLoopPortIDs) = 0;
  virtual void removeValueObserver(void) = 0;
  virtual void transferObservedValues(
      DValueMap& changedContainer,
      folly::F14FastSet<PortID>& removedContainer,
      folly::F14FastSet<PortID>& loopedPortIDs,
      DLoopMap& fullLoopValues,
      folly::F14FastMap<ID, LoopCount>& patchLoopCounts,
      folly::F14FastMap<ID, LoopCount>& layerLoopCounts,
      std::vector<Connection>& backwardsEdges,
      folly::F14FastMap<PatchID, Float>& evaluationTimes) = 0;

  /// Reads the current values of one container instance once, leaving the value
  /// observer and the console messages alone. nullopt when the request is for
  /// another evaluator or the instance is not running.
  virtual std::optional<ObservedValuesSnapshot> snapshotObservedValues(
      const ID evaluatorID,
      const PatchIndexPath& instancePath,
      const LoopIndex loopIndex,
      const folly::F14FastSet<PortID>& fullLoopPortIDs) const = 0;

  virtual ~IRendererBridgeEvaluator() {}
};
} // namespace diamond::engine
