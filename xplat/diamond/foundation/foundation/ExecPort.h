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
#include <diamond/foundation/defs.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/port_loop_behavior_generated.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>
#include <folly/FBVector.h>

namespace diamond::engine {
// Information from Ports used during evaluation, plus
// evaluation-specific state.
struct ExecPort {
 public:
#if DEBUG
  Port debugPort;
#endif

 private:
  const PortID identifier_ = 0;
  const PortTag tag_ = 0;
  const bool isVariant_ = false;
  const bool isInput_ = false;
  bool isDelayed_ = false;
  const TypeInfo typeInfo_ = {};
  const Loop defaultValue_ = {};
  const PatchID patchID_ = 0;
  const PortID virtualPortID_ = 0;

 public:
  ExecPort() = default;
  explicit ExecPort(
      const Port& p,
      const bool isInput_,
      const PatchKind patchKind,
      const PatchID patchID,
      const bool patchUsesInputLoopBehaviors = false);

  ExecPort(const ExecPort&) = delete;
  ExecPort& operator=(const ExecPort&) = delete;
  ExecPort(ExecPort&&) = default;
  ExecPort& operator=(ExecPort&&) = delete;

  bool operator==(const ExecPort&) const;

  /// Returns the identifier for the port.
  [[nodiscard]] PortID identifier(void) const;

  /// Returns the tag for the port.
  [[nodiscard]] PortTag tag(void) const;

  /// Returns whether this port is a variant port (that is it determines the
  /// type of the patch).
  [[nodiscard]] bool isVariant(void) const;

  /// Returns whether this is an input (or an output if false).
  [[nodiscard]] bool isInput(void) const;

  /// Returns the TypeInfo for the port.
  [[nodiscard]] const TypeInfo& typeInfo(void) const;

  /// Returns the default value for the port.
  [[nodiscard]] const Loop& defaultValue(void) const;

  /// Returns the identifier of the patch that this is on.
  [[nodiscard]] PatchID patchID(void) const;

  /// Returns the identifier of the virtual port that this corresponds to, if
  /// any.
  [[nodiscard]] PortID virtualPortID(void) const;

  /// Marks this port as delayed.
  void markAsDelayed(void);

  /// Whether this port should have a static value.
  bool hasStaticValue(void) const;

  /// Whether this port type is for a layer value.
  bool isLayerValuePort(void) const;

  /// The loop behavior for this port.
  PortLoopBehavior loopBehavior(void) const;

  /// Whether the port uses the input loop behavior.
  /// Used to know how to copy values into components.
  bool usesInputLoopBehavior(void) const;

  /// Whether this port loops the patch.
  bool doesLoopPatch(void) const;

  /// Sets the readsFrom port and caches its identifier for later use, even
  /// if the pointer goes away.
  void setRawReadsFrom(ExecPort* readsFrom);

  /// Returns the raw reads from pointer which may point to bad memory. Only
  /// use this if you know that the reads from also still exists in this frame.
  ExecPort* rawReadsFrom(void) const;

  /// Returns the identifier of the readsFrom port. This is safe to call even if
  /// the port may no longer exist, since it is stored when the pointer was set.
  PortID readsFromID(void) const;

  /// Returns the source port for this port, which is itself or the port that it
  /// reads from, if any.
  const ExecPort* sourcePort(void) const;

  /// The ports to which this port writes, if any.
  const folly::fbvector<ExecPort*>& writesTo(void) const;

  /// Adds a port to the ports to which this port writes.
  void addWritesToPort(ExecPort* p);

  /// Sets the ports to which this port writes.
  void setWritesToPorts(const folly::fbvector<ExecPort*>& writesTo);

  /// Whether the port is handled by a virtual sublayer.
  bool isHandledByVirtualSublayer(void) const;

  /// Sets whether the port is handled by a virtual sublayer. Affects whether
  /// the port is considered static and whether it affects looping.
  void setIsHandledByVirtualSublayer(const bool IsHandledByVirtualSublayer);

 private:
  /// The raw pointer to the port that this port reads from.
  ExecPort* rawReadsFrom_ = nullptr;

  /// The cached identifier from the readsFrom pointer.
  PortID readsFromID_ = IDInvalid;

  /// The ports to which this port writes, if any.
  folly::fbvector<ExecPort*> writesTo_;

  /// The loop behavior of this port.
  const PortLoopBehavior loopBehavior_ = PortLoopBehavior::Default;

  /// Whether the patch that owns this uses input loop behaviors. We need this
  /// to know whether our loop behavior affects whether we loop the patch for
  /// components that predate loopable components as all ports previously would
  /// loop the component.
  const bool patchUsesInputLoopBehaviors_ = false;
};
} // namespace diamond::engine
