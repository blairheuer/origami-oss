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

#include <vector>

#include <diamond/foundation/DataChannelMap.h>
#include <diamond/foundation/LoopBasedVector.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/PatchObservedEvent_generated.h>
#include <diamond/foundation/device_info_generated.h>
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/photo_library_generated.h>
#include <diamond/foundation/render_text_input_generated.h>
#include <diamond/foundation/renderer_text_input.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "../renderer/ILayerIsHoverableProvider.h"
#include "../renderer/ILayerIsInteractiveProvider.h"
#include "IEvalBuiltinInstanceLifecycleObserver.h"

namespace diamond::engine {
class EvalBuiltinInstance;
class EvalContainer;
class IRenderStateProvider;
struct ClientState;
struct Touch;

/// Manages observing events related to layers, such as loop count changes,
/// touches, and hovers, for patch instances that need to respond to those
/// changes, such as Interaction patches.
class EvalEventManager final : public IEvalBuiltinInstanceLifecycleObserver,
                               public ILayerIsHoverableProvider,
                               public ILayerIsInteractiveProvider {
 public:
  /// Call to reset all state.
  void reset(void);

  /// Returns whether any builtin observes the given event.
  bool anyBuiltinObservesEvent(const PatchObservedEvent observedEvent) const;

#pragma mark - IEvalBuiltinInstanceLifecycleObserver

  /// Call whenever a builtin instance is added to update state.
  void onBuiltinInstanceAdded(
      EvalBuiltinInstance* const instance,
      const EvalContainer* const container,
      const FrameNumber frameNumber) override;

  /// Call whenever a builtin instance is removed to update state.
  void onBuiltinInstanceRemoved(
      EvalBuiltinInstance* const instance,
      const EvalContainer* const container,
      const FrameNumber frameNumber) override;

#pragma mark - ILayerIsInteractiveProvider

  bool interactiveLayersChanged(const FrameNumber frameNumber) const override;
  bool layerIsInteractive(const PatchIndexPath& layerPath) const override;

#pragma mark - ILayerIsHoverableProvider

  bool hoverableLayersChanged(const FrameNumber frameNumber) const override;
  bool layerIsHoverable(const PatchIndexPath& layerPath) const override;

#pragma mark - Layer Looping

  /// Associates a patch instance with a layer path that loops it so that we can
  /// adjust whenever the loop count may change. Note: We currently only
  /// associate with one layer,  but this is designed so that we could track
  /// multiple layers if that ever was needed, such as if we followed all the
  /// actual sublayers referred to by a virtual sublayer.
  void associatePatchInstanceWithLoopingLayerPath(
      EvalBuiltinInstance* const patchInstance,
      const PatchIndexPath& layerPath);

  /// Clears all layer paths that loop a patch instance.
  void clearPatchInstanceLoopingLayerPaths(
      EvalBuiltinInstance* const patchInstance);

#pragma mark - Render State Changes

  /// Called at the start of each frame to allow this to respond to render state
  /// changes.
  void updateWithRenderStateProvider(
      const IRenderStateProvider* const renderStateProvider,
      const FrameNumber frameNumber);

#pragma mark - Client State Changes

  /// Called at the start of each frame to allow this to respond to client state
  /// changes.
  void updateWithClientState(
      const ClientState* const clientState,
      const FrameNumber frameNumber);

  /// We have to track the value of some client state to know if it changed. Put
  /// them here.
  DeviceOrientation lastClientStateDeviceOrientation_ =
      DeviceOrientation::DevicePortrait;
  DeviceAppearance lastClientStateDeviceAppearance_ =
      DeviceAppearance::Undefined;
  bool lastClientStateBrowserBackButton_ = false;
  bool lastClientStateBrowserForwardButton_ = false;
  bool lastClientStateGameControllerConnected_ = false;
  PhotoLibrary lastClientPhotoLibrary_ = {.authorized = false};
  std::optional<RendererTextInput> lastClientTextInput_ = std::nullopt;
  MapViewOutputMap lastClientMapViewOutputs_ = {};

#pragma mark - Text Input Status Changes

  /// Called at the start of each frame to allow this to respond to text input
  /// status changes.
  void updateWithTextInputStatus(
      const RendererTextInputStatus& textInputStatus,
      const FrameNumber frameNumber);

  RendererTextInputStatus lastTextInputStatus_ = {};

#pragma mark - Config Changes

  /// Called at the start of each frame to allow this to respond to config
  /// changes.
  void updateWithConfig(
      const FrameNumber configLastChangedFrameNumber,
      const FrameNumber frameNumber);

#pragma mark - Observed Events

  /// Sets the layer path as observed for this patch instance loop index. The
  /// type of observation depends on the which layer path event the
  /// EvalBuiltinInstance observes. This WILL clear any existing observations!
  void setObservedLayerPathForPatchInstanceLoopIndex(
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex,
      const PatchIndexPath& layerPath,
      const FrameNumber frameNumber);

  /// Adds the layer path as an observed for this patch instance loop index. The
  /// type of observation depends on the which layer path event the
  /// EvalBuiltinInstance observes. This will NOT clear any existing
  /// observations, but add to them!
  void addObservedLayerPathForPatchInstanceLoopIndex(
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex,
      const PatchIndexPath& layerPath,
      const FrameNumber frameNumber);

  /// Clears the layer path as observed for this patch instance loop index. The
  /// type of observation depends on the which layer path event the
  /// EvalBuiltinInstance observes.
  void clearObservedLayerPathForPatchInstanceLoopIndex(
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex,
      const FrameNumber frameNumber);

#pragma mark - Connections

  /// Sets the connectionID as observed for this patch instance loop index.
  void setObservedConnectionForPatchInstanceLoopIndex(
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex,
      const PatchIndexPath& connectionID);

  /// Clears the observed connectionID for this patch instance loop index.
  void clearObservedConnectionForPatchInstanceLoopIndex(
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex);

  /// Clears observed connection for this patch instance loop index.
  void clearObservedConnectionsForPatchInstance(
      EvalBuiltinInstance* const patchInstance,
      const LoopCount desiredLoopCount = 0);

  /// Schedules all patch instances observing the connection for the responses.
  void schedulePatchInstancesForDataChannelResponses(
      const DataChannelResponseMap& responses,
      const FrameNumber frameNumber);

 private:
#pragma mark - Basic Observation

  /// A map of observed events to the sets of patches that observe them.
  folly::F14FastMap<PatchObservedEvent, folly::F14FastSet<EvalBuiltinInstance*>>
      basicEventToObservingPatchInstances_;

  /// Registers a patch instance to get scheduled when the basic event occurs.
  void registerPatchInstanceForBasicEvent(
      EvalBuiltinInstance* const instance,
      const PatchObservedEvent observedEvent);

  /// Unregisters a patch instance from being scheduled when the basic event
  /// occurs.
  void unregisterPatchInstanceForBasicEvent(
      EvalBuiltinInstance* const instance,
      const PatchObservedEvent observedEvent);

  /// Schedules all the patch instances that are registered for the given basic
  /// event.
  void schedulePatchInstancesForBasicEvent(
      const PatchObservedEvent observedEvent,
      const FrameNumber frameNumber);

#pragma mark - Layer Looping

  /// A map of layer paths to the patch instances that they loop. An inverse of
  /// the map below.
  folly::F14FastMap<PatchIndexPath, folly::F14FastSet<EvalBuiltinInstance*>>
      layerPathToLoopedPatchInstances_;

  /// A map of patch instances to the layer paths that loop them. An inverse of
  /// the map above.
  folly::F14FastMap<EvalBuiltinInstance*, folly::F14FastSet<PatchIndexPath>>
      patchInstancesToLoopingLayerPaths_;

  /// Called whenever a patch instance changes its loop count due to the
  /// associated layer changing its loop count.
  void onInstanceChangedLoopCount(
      EvalBuiltinInstance* const patchInstance,
      const LoopCount newLoopCount,
      const FrameNumber frameNumber);

#pragma mark - Handle Touches

  /// Handles touches by pushing them to any patch instances that observe them.
  void handleTouches(
      const std::vector<Touch>& touches,
      const PatchObservedEvent layerObservedEvent,
      const FrameNumber frameNumber) const;

#pragma mark - Connections

  /// A map of patch instnaces to the observed connections for each loop index.
  /// Note that the loop indices can have empty connections.
  folly::F14FastMap<EvalBuiltinInstance*, LoopBasedVector<PatchIndexPath>>
      patchInstancesToObservedConnections_;

  /// A map of connections to the set of patch instance loop index pairs that
  /// observe them.
  folly::F14FastMap<
      PatchIndexPath,
      folly::F14FastSet<std::pair<EvalBuiltinInstance*, LoopIndex>>>
      observedConnectionsToPatchInstances_;

#pragma mark - Observed Events

  /// A map of patch instances to a vector of sets of observed layer paths per
  /// loop index.
  folly::F14FastMap<
      EvalBuiltinInstance*,
      LoopBasedVector<folly::F14FastSet<PatchIndexPath>>>
      patchInstancesToObservedLayerPaths_;

  /// A map of layer paths to the set of patch instance loop index pairs that
  /// observe them.
  folly::F14FastMap<
      PatchIndexPath,
      folly::F14FastSet<std::pair<EvalBuiltinInstance*, LoopIndex>>>
      observedLayerPathsToPatchInstances_;

  /// The last updated frame number for each observed event. If any observation
  /// of that type changes, then the last frame number will be updated.
  FrameNumber interactionEventLastUpdatedFrameNumber_ = 0;
  FrameNumber hoverEventLastUpdatedFrameNumber_ = 0;

  /// Clears all observed layer paths associated with patch instance. Used for
  /// deletion. By default it will clear all observed layer paths, but if given
  /// a desiredLoopCount, it will remove any beyond that point.
  void clearObservedLayerPathsForPatchInstance(
      EvalBuiltinInstance* const patchInstance,
      const FrameNumber frameNumber,
      const LoopCount desiredLoopCount = 0);

  /// Helper to remove any observations of the given layer path for the patch
  /// instance and loop index.
  void clearObservedLayerPathHelper(
      const PatchObservedEvent observedEvent,
      const PatchIndexPath& layerPath,
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex,
      const FrameNumber frameNumber);

  /// Returns whether the layer has any patches observing the given event. Used
  /// to check for interactive or hover.
  bool layerHasObservedEventType(
      const PatchIndexPath& layerPath,
      const PatchObservedEvent observedEvent) const;

  /// Sets the last updated frame number for the given event.
  void setLastUpdatedFrameNumber(
      const PatchObservedEvent event,
      const FrameNumber frameNumber);

  /// Helper to schedule patch instances that are observing the given layer path
  /// for the given event.
  void schedulePatchInstancesObservingEventTypeForLayerPath(
      const PatchIndexPath& layerPath,
      const PatchObservedEvent observedEvent,
      const FrameNumber frameNumber) const;

  /// Helper for setting or adding observed layer paths.
  void updateObservedLayerPathForPatchInstanceLoopIndex(
      EvalBuiltinInstance* const patchInstance,
      const LoopIndex loopIndex,
      const PatchIndexPath& layerPath,
      const FrameNumber frameNumber,
      const bool clearOtherObservedLayerPaths);
};
} // namespace diamond::engine
