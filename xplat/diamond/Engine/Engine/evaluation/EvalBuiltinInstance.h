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

#include <diamond/foundation/types.h>
#include <folly/container/F14Set-fwd.h>
#include "../builtins/PatchState.h"
#include "EvalPatchInstance.h"

namespace diamond::engine {
class EvalContainer;
class EvalContainerInstance;
class EvalContainerRunLoop;
class EvalLayerBuiltinInstance;
class EvaluationObserver;
class IStaticValueProvider;
class PatchPrototype;
struct ExecPatch;

/// An instance of a container.
class EvalBuiltinInstance final : public EvalPatchInstance {
 public:
  EvalBuiltinInstance(
      const std::shared_ptr<const ExecPatch>& mainExecPatch,
      const PatchPrototype* const patchPrototype,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const staticValueProvider,
      const FrameNumber currentFrame,
      EvalContainerRunLoop* const runLoop);
  ~EvalBuiltinInstance() override = default;

#pragma mark - Properties

  /// Returns the identifier of this instance.
  [[nodiscard]] PatchID identifier(void) const override;

  /// Returns this as an EvalBuiltinInstance.
  EvalBuiltinInstance* asBuiltinInstance(void) override;

  /// Returns nullptr as this is not an EvalContainerInstance.
  EvalContainerInstance* asContainerInstance(void) override;

  /// Returns the main ExecPatch for this evaluation instance.
  const std::shared_ptr<const ExecPatch>& mainExecPatch(void) const override;

  /// Returns the instance ExecPatch for this evaluation instance.
  const std::shared_ptr<const ExecPatch>& instanceExecPatch(
      void) const override;

  /// The builtin identifier for this builtin instance.
  Builtin builtin(void) const;

  /// Returns the PatchPrototype for this builtin instance.
  [[nodiscard]] const PatchPrototype* const patchPrototype(void) const;

  /// Called when an input is changed because a connection it was hooked up to
  /// changed.
  void inputConnectionValueChanged(
      const EvalPort* input,
      const Loop& loop,
      const FrameNumber frameNumber) override;

  /// Returns whether this provides a DataChannel connection.
  [[nodiscard]] bool providesDataChannelConnection(void) const;

#pragma mark - Observed Events

  /// Enumerates the events observed by this builtin instance.
  void enumerateObservedEvents(
      const std::function<void(const PatchObservedEvent observedEvent)>&
          callback) const;

  /// Returns whether the given event is observed by this patch.
  [[nodiscard]] bool observesEvent(
      const PatchObservedEvent observedEvent) const;

#pragma mark - State

  /// Returns the patch state for the given loop index. If this patch does not
  /// support state, then nullptr will be returned. If it does support state,
  /// then an existing state will be returned or a new one created if that loop
  /// index did not already have state.
  [[nodiscard]] PatchState* patchStateForLoopIndex(
      const LoopIndex loopIndex) const;

  /// Sets the loop count. Calls base implementation and adjust states
  /// Returns whether the loop count changed.
  bool setLoopCount(
      const LoopCount loopCount,
      EvaluationObserver* const evaluationObserver,
      const FrameNumber frameNumber) override;

  /// Resizes the PatchStates if used to match the current loop count.
  void resizePatchStates(void);

#pragma mark - Mutations

  /// Updates the main ExecPatch that this instance references.
  void updateMain(
      const std::shared_ptr<const ExecPatch>& mainExecPatch,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const staticValueProvider,
      const FrameNumber frameNumber,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers);

  /// Called by EvalLayerBuiltinInstance to create/remove pointer.
  void setEvalLayerBuiltinInstance(EvalLayerBuiltinInstance* const instance);

 protected:
  /// Returns whether this derived patch instance should always be schedule on
  /// the run loop.
  [[nodiscard]] bool alwaysIncludeInEvaluationRunLoopHelper(
      void) const override;

 private:
  /// Calls base implementation and then handle builtin specific logic.
  void onMainExecPatchUpdated(
      const std::shared_ptr<const ExecPatch>& newMainExecPatch,
      const std::shared_ptr<const ExecPatch>& oldMainExecPatch,
      const FrameNumber frameNumber) override;

  /// Override to tell the EvalLayerBuiltinInstance that ports have changed.
  void didRebuildEvalPorts(const FrameNumber frameNumber) override;

  /// The main ExecPatch for this instance.
  std::shared_ptr<const ExecPatch> mainExecPatch_;

  /// Stores the patch states for each loop index.
  std::vector<std::unique_ptr<PatchState>> patchStatesByLoopIndex_;

  /// The PatchPrototype for this instance.
  const PatchPrototype* const patchPrototype_;

  /// Pointer to the eval layer for this instance.
  EvalLayerBuiltinInstance* evalLayerBuiltinInstance_ = nullptr;
};
} // namespace diamond::engine
