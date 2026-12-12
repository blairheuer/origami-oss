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

#include <diamond/core/didentifier_component_mapping.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set-fwd.h>
#include "EvalBuiltinInstance.h"
#include "EvalContainerRunLoop.h"
#include "EvalLayerBuiltinInstance.h"
#include "EvalLayerComponentInstance.h"
#include "IEvalBuiltinInstanceLifecycleObserver.h"

namespace diamond::engine {
class EvalContainerInstance;
class EvalPatchInstance;
class EvalPort;
class ExecBuiltinInstance;
class ExecComponentInstance;
class ExecPatchContainer;
class IStaticValueProvider;
class IExecComponentByReferenceProvider;
struct ExecPatch;
struct ExecPort;

using EvalBuiltinInstanceMap =
    folly::F14FastMap<PatchID, std::unique_ptr<EvalBuiltinInstance>>;
using EvalContainerInstanceMap =
    folly::F14FastMap<PatchID, std::unique_ptr<EvalContainerInstance>>;

/// A container for the evaluation of one patch container for one loop index.
/// There should be at least one of these for every root and component and if
/// a component is looped, there will be one for each loop index.
class EvalContainer final {
 public:
  EvalContainer(
      const FrameNumber currentFrame,
      const std::shared_ptr<const ExecPatch>& mainExecPatch,
      PatchIndexPath patchIndexPath,
      EvalContainerInstance* const containerInstance,
      const IStaticValueProvider* const staticValueProvider);
  ~EvalContainer() = default;

  /// The loop index of this EvalContainer inside its container instance.
  LoopIndex loopIndex(void) const;

  /// The path to this container.
  const PatchIndexPath& patchIndexPath(void) const;

  /// Whether this is the first frame that this container has existed.
  bool isFirstFrameThatThisHasExisted(const FrameNumber currentFrame) const;

#pragma mark - Values

  /// Marks static ports as dirty in this container and everything below
  /// recursively.
  void recursivelyMarkChangedStaticPortsAsDirty(
      const folly::F14FastSet<PortID>& portIDs,
      const EvalContainerInstance* const containerInstance,
      const IStaticValueProvider* const compositionStaticValueManager,
      EvaluationObserver* const evaluationObserver,
      const FrameNumber frameNumber);

#pragma mark - Child Instances

  /// Marks the beginning of updating child instances.
  void beginUpdatingChildInstances(const FrameNumber currentFrame);

  /// Marks the end of updating child instances.
  void endUpdatingChildInstances(
      const folly::F14FastSet<PatchID>& currentSubpatchIDs,
      IEvalBuiltinInstanceLifecycleObserver* const
          builtinInstanceLifecycleObserver,
      const FrameNumber frameNumber);

  /// Once all the child instances are created, this will go to all of them
  /// connect the EvalPorts to each other. This is done last, because EvalPorts
  /// point at other instances.
  void connectChildInstanceEvalPorts(
      const std::shared_ptr<const ExecPatchContainer>& execContainer,
      const EvalContainerInstance* const containerInstance,
      const IStaticValueProvider* const staticValueProvider,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers,
      const FrameNumber frameNumber);

  /// The run loop for this container.
  [[nodiscard]] EvalContainerRunLoop* runLoop(void);

  /// Returns a pointer to the instance for a builtin subpatch; will NOT create
  /// if not found.
  [[nodiscard]] EvalBuiltinInstance* builtinInstanceWithID(
      const PatchID mainID) const;

  /// Returns a pointer to the instance for a builtin subpatch; WILL create if
  /// not found.
  [[nodiscard]] EvalBuiltinInstance* builtinInstanceWithID(
      const PatchID mainID,
      const ExecBuiltinInstance* const builtin,
      const EvalContainerInstance* const containerInstance,
      const EvalContainer* const container,
      const IStaticValueProvider* const staticValueProvider,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers,
      IEvalBuiltinInstanceLifecycleObserver* const
          builtinInstanceLifecycleObserver,
      const FrameNumber currentFrame);

  /// Returns a pointer to the instance for a container subpatch; will NOT
  /// create if not found.
  [[nodiscard]] EvalContainerInstance* patchContainerInstanceWithID(
      const PatchID mainID) const;

  /// Returns a pointer to the instance for a container subpatch; WILL create if
  /// not found.
  [[nodiscard]] EvalContainerInstance* patchContainerInstanceWithID(
      const PatchID mainID,
      const std::shared_ptr<const ExecComponentInstance>& component,
      const std::shared_ptr<const ExecPatchContainer>& mainExecPatchContainer,
      const EvalContainerInstance* const containerInstance,
      const IStaticValueProvider* const compositionStaticValueManager,
      const IExecComponentByReferenceProvider* const
          compositionComponentByReferenceProvider,
      folly::F14FastSet<PatchID>* patchesThatNeedEvalPortPointers,
      const FrameNumber currentFrame);

  /// This searches both builtin subpatches and container subpatches; will NOT
  /// create if not found. If you need the type use the other method instead to
  /// avoid the dynamic cast.
  [[nodiscard]] EvalPatchInstance* childInstanceWithID(
      const PatchID mainID) const;

  /// Calls the provided function on each child instance.
  /// This may not be super efficient, so avoid using in anything that runs on
  /// every frame.
  void eachChildInstance(
      const std::function<void(EvalPatchInstance* const)>& eachFn) const;

  /// For a given execPort, this will find the corresponding EvalPort on one of
  /// this container's subpatches
  [[nodiscard]] EvalPort* childEvalPort(
      const PatchID patchID,
      const PortID portID,
      const bool isInput) const;

  /*
   Ports for a component instance live on the outside (in the parent container
   as an EvalContainerInstance) *and* on the inside, where each EvalContainer
   can see the inputs / outputs but using the main IDs instead of instance IDs.
   We need EvalPorts to read and write values on the inside, but there isn't a
   great place to put them. We create this dummy EvalPatchInstance just to hold
   those ports on the inside. This causes some edge cases - the inputs of this
   dummy placeholder are connected to other inputs, and the outputs are written
   to from other outputs.
   */
  [[nodiscard]] EvalBuiltinInstance* containerInputOutputPlaceholder(
      void) const;

  /// Call whenever this container will be removed to cleanup any references
  /// to this or child instances recursively.
  void callObserverForBuiltinRemovalRecursively(
      IEvalBuiltinInstanceLifecycleObserver* const
          builtinInstanceLifecycleObserver,
      const FrameNumber frameNumber);

#pragma mark - Child Eval Layers

  /// Marks the beginning of updating child eval layers.
  void beginUpdatingChildEvalLayers(void);

  /// Marks the end of updating child eval layers.
  void endUpdatingChildEvalLayers(
      const folly::F14FastSet<PatchID>& currentEvalLayerIDs);

  /// Returns a pointer to the eval builtin instance layer for the layer
  /// identifier; will NOT create if not found.
  [[nodiscard]] EvalLayerBuiltinInstance* evalLayerBuiltinInstanceWithID(
      const PatchID mainID);

  /// Returns a pointer to the eval builtin instance layer for the layer
  /// identifier; WILL create if not found.
  [[nodiscard]] EvalLayerBuiltinInstance*
  ensureEvalLayerBuiltinInstanceWithInstance(
      EvalBuiltinInstance* const builtinInstance,
      const FrameNumber currentFrame);

  /// Returns a pointer to the eval container instance layer for the layer
  /// identifier; will NOT create if not found.
  [[nodiscard]] EvalLayerComponentInstance* evalLayerComponentInstanceWithID(
      const PatchID mainID);

  /// Returns a pointer to the eval container instance layer for the layer
  /// identifier; WILL create if not found.
  [[nodiscard]] EvalLayerComponentInstance*
  ensureEvalLayerComponentInstanceWithInstance(
      EvalContainerInstance* const containerInstance,
      const FrameNumber currentFrame);

#pragma mark - Delayed Ports

  /// Returns a map of delayed source ports to their delayed ports in this
  /// container.
  const folly::F14FastMap<const EvalPort*, folly::fbvector<EvalPort*>>&
  delayedSourcePortToPorts(void) const;

  /// Records a delayed write that should be written at the start of the next
  /// frame. Used to make sure that virtual port writes are written at the start
  /// of the next frame so any dirty checks are valid.
  void recordDelayedWrite(EvalPort* writeToPort, Loop loop);

  /// Flushes all the delayed writes, if any.
  void flushDelayedWrites(
      const FrameNumber frameNumber,
      EvaluationObserver* const evaluationObserver);

  /// Whether this container has any delayed writes, whether from delayed ports
  /// that are dirty or manually recorded delayed writes.
  bool hasDelayedWrites(const FrameNumber frameNumber) const;

 private:
  /// The path to this container.
  const PatchIndexPath patchIndexPath_;

  /// All the child container instances.
  EvalContainerInstanceMap childContainerInstances_;

  /// All the child builtin instances.
  EvalBuiltinInstanceMap childBuiltinInstances_;

  /// This is a special fake instance which exists just to hold the EvalPorts
  /// that enter and exit this container. If we are a root container there will
  /// be no inputs/outputs, but if we are a component container then this will
  /// have the PatchID and input/output IDs as seen from inside the component.
  /// The values for these Inputs/Outputs are copied by the Evaluator when
  /// entering or exiting this component.
  const std::unique_ptr<EvalBuiltinInstance> containerInputOutputPlaceholder_;

  /// Marks that we processed a child instance, updating the linked list.
  void processedChildInstance(EvalPatchInstance* const instance);

  /// Prunes any child instances that are not in the set of subpatch ids.
  void pruneChildInstances(
      const folly::F14FastSet<PatchID>& subpatchIDs,
      IEvalBuiltinInstanceLifecycleObserver* const
          builtinInstanceLifecycleObserver,
      const FrameNumber frameNumber);

  /// Whether we are currently updating child instances.
  bool updatingChildInstances_ = false;

  /// Map of delayed source ports to their delayed ports in this container.
  folly::F14FastMap<const EvalPort*, folly::fbvector<EvalPort*>>
      delayedSourcePortToPorts_;

  /// Map of delayed port ids to their source port id. We track this separately
  /// as the instances in the map can go away and we need to know when a port
  /// becomes delayed.
  folly::F14FastMap<ID, ID> previouslyDelayedPortIDsToSourcePortID_;

  /// This tracks any write that was delayed and should be written at the start
  /// of the next frame.
  struct DelayedWrite_ {
    PatchID patchID;
    PortID portID;
    Loop loop;
  };
  std::vector<DelayedWrite_> delayedWrites_;

  /// The run loop for this container.
  EvalContainerRunLoop runLoop_;

  /// The first frame on which this existed. Useful if this was created due to a
  /// loop changing size and needing to make sure we do things to newly created
  /// containers.
  const FrameNumber firstFrameThatThisHasExisted_ = 0;

  /// Whether we are currently updating child eval layers.
  bool updatingChildEvalLayers_ = false;

  /// All the child eval layer builtin instances for this container.
  folly::F14NodeMap<PatchID, EvalLayerBuiltinInstance>
      childEvalLayerBuiltinInstances_;
  // All the child eval layer component instances for this container.
  folly::F14NodeMap<PatchID, EvalLayerComponentInstance>
      childEvalLayerComponentInstances_;
};
} // namespace diamond::engine
