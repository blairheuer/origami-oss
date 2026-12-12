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

#include <functional>
#include <memory>
#include <optional>

#include <diamond/core/didentifier_component_mapping.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/array.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Set.h>
#include "EvalContainer.h"
#include "EvalPatchInstance.h"
#include "IEvalBuiltinInstanceLifecycleObserver.h"

namespace diamond::engine {
class ExecBuiltinInstance;
class ExecComponentInstance;
class ExecComponent;
class ExecPatchContainer;
class EvaluationObserver;
class EvalBuiltinInstance;
class EvalContainerInstance;
class EvalContainerRunLoop;
class EvalLayerContainerInstance;
class IStaticValueProvider;
struct ExecPatch;
struct ExecPort;

/// An instance of a container.
class EvalContainerInstance final : public EvalPatchInstance {
 public:
  EvalContainerInstance(
      const std::shared_ptr<const ExecPatchContainer>& main,
      const std::shared_ptr<const ExecComponentInstance>& execComponentInstance,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const compositionStaticValueManager,
      std::optional<PatchIndexPath> parentPatchIndexPath,
      const FrameNumber currentFrame,
      EvalContainerRunLoop* const runLoop);
  ~EvalContainerInstance() override = default;

#pragma mark - Properties

  /// Returns the identifier of this instance.
  [[nodiscard]] PatchID identifier(void) const override;

  /// Returns the identifier of the container, whether the root or a component.
  [[nodiscard]] PatchID containerID(void) const;

  /// Returns nullptr as this is not an EvalBuiltinInstance.
  EvalBuiltinInstance* asBuiltinInstance(void) override;

  /// Returns this as an EvalContainerInstance.
  EvalContainerInstance* asContainerInstance(void) override;

  /// Whether any input ports have changed since the last frame. Could be a
  /// change in type, default value, added/removed/etc.
  bool hasChangedInputs(const FrameNumber frameNumber) const;

  /// Returns the main ExecPatchContainer that this instance references.
  const std::shared_ptr<const ExecPatchContainer>& main(void) const;

  /// Returns the main ExecPatch for this evaluation instance.
  const std::shared_ptr<const ExecPatch>& mainExecPatch(void) const override;

  /// Returns the instance ExecPatch for this evaluation instance.
  const std::shared_ptr<const ExecPatch>& instanceExecPatch(
      void) const override;

  /// Returns the component instance for this evaluation instance.
  const std::shared_ptr<const ExecComponentInstance>& execComponentInstance(
      void) const;

  /// Called when an input is changed because a connection it was hooked up to
  /// changed.
  void inputConnectionValueChanged(
      const EvalPort* input,
      const Loop& loop,
      const FrameNumber frameNumber) override;

  /// Sets the loop count. Calls base implementation and adjust states
  /// Returns whether the loop count changed.
  bool setLoopCount(
      const LoopCount loopCount,
      EvaluationObserver* const evaluationObserver,
      const FrameNumber frameNumber) override;

  /// Overrides the base implementation because this is not necessarily the same
  /// as loopCount() because if the container instance does not
  /// usesInputLoopBehaviors(), then it will only have one loop.
  [[nodiscard]] LoopCount evaluationLoopCount(void) const override;

  /// Returns whether this instance uses any input loop behavior.
  [[nodiscard]] bool usesInputLoopBehaviors(void) const;

  /// Returns the set of layer identifiers that should refer to the root of this
  /// container.
  const folly::F14FastSet<PatchID>& containerRootLayerIDs(void) const;

  /// Returns the EvalContainer for the given loop index. Returns nullptr if
  /// nothing exists for that loopIndex.
  EvalContainer* evalContainer(const LoopIndex loopIndex) const;

  /// Returns the existing number of evalContainers, without resizing them for a
  /// given loop count
  [[nodiscard]] LoopCount existingEvalContainerCount(void) const;

  /// Updates the eval containers to make sure that there are exactly as many as
  /// the loop count, removing or adding them as necessary.
  void ensureEvalContainersForLoopCount(
      const IStaticValueProvider* const compositionStaticValueManager,
      const IExecComponentByReferenceProvider* const
          compositionComponentByReferenceProvider,
      IEvalBuiltinInstanceLifecycleObserver* const
          builtinInstanceLifecycleObserver,
      const FrameNumber currentFrame,
      const bool forceBuildAllEvalContainers = false);

  /// Returns the static value provider for the given container instance.
  const IStaticValueProvider* const staticValueProvider(
      const IStaticValueProvider* const compositionStaticValueManager) const;

  /// Whether the patch inside this container instance can be looped. This is
  /// not true if this container instance is loopable and the patch is one of
  /// the root layers because that patch could be used in place of the
  /// component, so it cannot be looped inside the container as it could be
  /// looped outside the container, resulting in it being double looped, which
  /// is not a thing and would break everything.
  bool canLoopSubpatch(const PatchID layerID) const;

  /// Whether the sublayer with a given id is a virtual sublayer
  bool isVirtualSublayerID(const PatchID layerID) const;

  /// Call whenever this container instance will be removed to cleanup any
  /// references to this or child instances recursively.
  void callObserverForBuiltinRemovalRecursively(
      IEvalBuiltinInstanceLifecycleObserver* const
          builtinInstanceLifecycleObserver,
      const FrameNumber frameNumber);

  /// Called by EvalLayerContainerInstance to create/remove reference.
  void setEvalLayerContainerInstance(
      EvalLayerContainerInstance* const instance);

#pragma mark - Values

  /// Marks static ports as dirty in this container instance and everything
  /// below recursively.
  void recursivelyMarkChangedStaticPortsAsDirty(
      const folly::F14FastSet<PortID>& portIDs,
      const IStaticValueProvider* const compositionStaticValueManager,
      EvaluationObserver* const evaluationObserver,
      const FrameNumber frameNumber);

#pragma mark - Mutations

  /// Updates the main ExecPatchContainer that this instance references.
  void updateMain(
      const std::shared_ptr<const ExecPatchContainer>& main,
      const FrameNumber frameNumber);

  /// Updates the component instance that this instance references.
  void updateExecComponentInstance(
      const std::shared_ptr<const ExecComponentInstance>& execComponentInstance,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const compositionStaticValueManager,
      const FrameNumber frameNumber,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers);

 protected:
  /// Returns whether this derived patch instance should always be schedule on
  /// the run loop.
  [[nodiscard]] bool alwaysIncludeInEvaluationRunLoopHelper(
      void) const override;

 private:
  /// Calls base implementation and then handle container specific logic.
  void onMainExecPatchUpdated(
      const std::shared_ptr<const ExecPatch>& newMainExecPatch,
      const std::shared_ptr<const ExecPatch>& oldMainExecPatch,
      const FrameNumber frameNumber) override;

  /// Call in subclasses to handle updates to the instance ExecPatch. Always
  /// call parent.
  void onInstanceExecPatchUpdated(
      const std::shared_ptr<const ExecPatch>& newInstanceExecPatch,
      const std::shared_ptr<const ExecPatch>& oldInstanceExecPatch,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const staticValueProvider,
      const FrameNumber frameNumber,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers) override;

  /// Returns a new EvalContainer for this EvalContainerInstance at the given
  /// loopIndex.
  std::unique_ptr<EvalContainer> makeEvalContainerForLoopIndex(
      const LoopIndex loopIndex,
      const IStaticValueProvider* const compositionStaticValueManager,
      const FrameNumber currentFrame);

  /// Override to tell the EvalLayerContainerInstance that ports have changed.
  void didRebuildEvalPorts(const FrameNumber frameNumber) override;

  /// Whether this patch is the root of the evaluator.
  const bool isRootContainerInstance_ = false;

  /// The main ExecPatchContainer for this instance.
  std::shared_ptr<const ExecPatchContainer> mainExecPatchContainer_;

  /// The component instance for this instance.
  std::shared_ptr<const ExecComponentInstance> execComponentInstance_;

  /// The patch index path for the parent, needed to populate EvalContainers.
  const std::optional<PatchIndexPath> parentPatchIndexPath_;

  /// The container for each evaluated loop index for this container instance.
  std::vector<std::unique_ptr<EvalContainer>> evalContainers_;

  /// The set of identifiers that should be considered references to the root of
  /// this container.
  folly::F14FastSet<PatchID> containerRootLayerIDs_;

  /// Computes the set of container root layer ids and stores the result.
  void computeContainerRootLayerIDs(void);

  /// The last frame on which the inputs have changed.
  FrameNumber inputsLastChangedFrame_ = 0;

  /// Reference to the eval layer for this instance.
  EvalLayerContainerInstance* evalLayerContainerInstance_ = nullptr;
};
} // namespace diamond::engine
