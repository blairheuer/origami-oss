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

#include <diamond/foundation/ExecPort.h>
#include <folly/FBVector.h>

namespace diamond::engine {
class EvalPatchInstance;
class EvaluationObserver;

/**
 * EvalPort is the mutable, runtime version of a port. Each running
 * EvalPatchInstance has EvalPorts that can contain state that updates with each
 * frame, such as when they were last modified. Having a pointer from the
 * EvalPort back to the connected EvalPatchInstances also allows us to "push"
 * information to the patch about when an input changes, which allows the patch
 * to efficiently track whether it needs to evaluate.
 */
class EvalPort final {
 public:
  EvalPort(
      const ExecPort* execPort,
      EvalPatchInstance* patch,
      FrameNumber currentFrameNumber);

  /// Initialize with the new execPort but using cached data from the
  /// oldEvalPort
  EvalPort(
      const ExecPort* execPort,
      EvalPatchInstance* patch,
      const EvalPort* oldEvalPort);

  ~EvalPort() = default;

#pragma mark - Properties

  /// Returns the ExecPort
  [[nodiscard]] const ExecPort* execPort(void) const;

  /// The tag is accessed so often we have it here instead of requiring
  /// execPort->tag pointer indirect
  [[nodiscard]] PortTag tag(void) const;

  /// Returns the Patch this port is on
  [[nodiscard]] EvalPatchInstance* patch(void) const;

  /// writesTo are the patches we are connected to (if we are an output port,
  /// then all connections from us to input ports in writesTo)
  [[nodiscard]] const folly::fbvector<EvalPort*>& writesTo(void) const;

  /// Set the patches which we write to (they read from us)
  void setWritesTo(folly::fbvector<EvalPort*> writesTo);

  /// This returns the port we read from, or it will return ourselves if there
  /// is no connection
  [[nodiscard]] const EvalPort* sourcePort(void) const;

  void setRawReadsFrom(EvalPort* readsFrom);

  /// Prefer to use sourcePort(), which never returns null
  [[nodiscard]] const EvalPort* rawReadsFrom(void) const;

  /// Checks if the port is dirty. We do this by comparing the
  /// currentFrameNumber against the last frame we were updated
  [[nodiscard]] bool isDirty(const FrameNumber currentFrameNumber) const;

  /// Notes that this port was dirtied (changed) on this frame
  void markAsDirty(const FrameNumber currentFrameNumber);

  /// Returns the runtime value set or the default value for the port.
  [[nodiscard]] const Loop& readLoop(void) const;

  /// Returns the value for the port at the given loop index.
  [[nodiscard]] const Value& readValue(const LoopIndex loopIndex) const;

  /// Updates the runtime value for the port.
  /// Pass in an EvaluationObserver if the write should be observed.
  /// If you already know the loop has changed, you can skip the equality check.
  void writeLoop(
      Loop loop,
      const FrameNumber frameNumber,
      EvaluationObserver* const evaluationObserver,
      const bool skipEqualityCheck = false);

  /// Resets the port to use the default value. Will do nothing if already the
  /// default or it reads from another port.
  void resetToDefault(
      const FrameNumber frameNumber,
      EvaluationObserver* const evaluationObserver);

  /// Whether we are using the default value directly. Not true if this reads
  /// from somewhere else or has a static value set on it.
  [[nodiscard]] bool usingDefaultValue(void) const;

 private:
  /// Notes that the value on the port changed. Will mark as dirty and inform
  /// patch if needed.
  void valueChanged(const Loop& loop, const FrameNumber currentFrameNumber);

  /// The underlying ExecPort for this port.
  const ExecPort* const execPort_;

  /// The tag for this port.
  const PortTag tag_;

  /// The patch instance that owns this port.
  EvalPatchInstance* const patch_;

  /// The ports to which this port writes.
  folly::fbvector<EvalPort*> writesTo_ = {};

  /// The last frame on which this port had a value change.
  FrameNumber lastDirtiedFrame_;

  /// The runtime loop value set on this port, if any.
  std::optional<Loop> loop_ = std::nullopt;

  // This starts as null and is set later, because we have to create all
  // EvalPorts before we can link them up like this
  const EvalPort* rawReadsFrom_ = nullptr;
};
} // namespace diamond::engine
