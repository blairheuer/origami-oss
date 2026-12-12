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

#include "EvalEventManager.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/client_state.h>
#include <diamond/foundation/touch.h>
#include "../renderer/IRenderStateProvider.h"
#include "EvalBuiltinInstance.h"
#include "EvalContainer.h"
#include "EvalContainerInstance.h"

namespace diamond::engine {
void EvalEventManager::reset(void) {
  // Reset basic events.
  basicEventToObservingPatchInstances_.clear();

  // Reset layer association maps
  layerPathToLoopedPatchInstances_.clear();
  patchInstancesToLoopingLayerPaths_.clear();

  // Reset connections
  patchInstancesToObservedConnections_.clear();
  observedConnectionsToPatchInstances_.clear();

  // Reset observation
  patchInstancesToObservedLayerPaths_.clear();
  observedLayerPathsToPatchInstances_.clear();
  interactionEventLastUpdatedFrameNumber_ = 0;
  hoverEventLastUpdatedFrameNumber_ = 0;

  // Reset any cached state for comparison.
  lastClientStateDeviceAppearance_ = DeviceAppearance::Undefined;
  lastClientStateDeviceOrientation_ = DeviceOrientation::DevicePortrait;
  lastClientStateBrowserBackButton_ = false;
  lastClientStateBrowserForwardButton_ = false;
  lastClientStateGameControllerConnected_ = false;
  lastClientPhotoLibrary_ = {.authorized = false};
  lastClientTextInput_ = std::nullopt;
  lastClientMapViewOutputs_.clear();
  lastTextInputStatus_ = {};
}

bool EvalEventManager::anyBuiltinObservesEvent(
    const PatchObservedEvent observedEvent) const {
  switch (observedEvent) {
    case PatchObservedEvent::None:
      DEReportMustFix("Should never ask if any builtin observes none event.");
      return false;
    case PatchObservedEvent::LayerInteraction:
    case PatchObservedEvent::LayerHover:
    case PatchObservedEvent::LayerInfo:
    case PatchObservedEvent::LayerLoopCount:
    case PatchObservedEvent::DataChannelResponses:
      // If you need this, then you need to add support for it.
      DEReportMustFix(
          "We do not support checking these events as it is not optimized for this.");
      return false;
    case PatchObservedEvent::ClientTouches:
    case PatchObservedEvent::ClientTrackpadTouches:
    case PatchObservedEvent::ClientMotionData:
    case PatchObservedEvent::ClientMouseData:
    case PatchObservedEvent::ClientKeyboard:
    case PatchObservedEvent::ClientDeviceAppearance:
    case PatchObservedEvent::ClientDeviceOrientation:
    case PatchObservedEvent::ClientBrowserButtons:
    case PatchObservedEvent::ClientGameControllerConnected:
    case PatchObservedEvent::ClientPhotoLibrary:
    case PatchObservedEvent::ClientTextInput:
    case PatchObservedEvent::ClientMapViewOutputs:
    case PatchObservedEvent::ConfigFacebookAccessToken:
    case PatchObservedEvent::ConfigDeviceInfo:
    case PatchObservedEvent::SgEmgGestureData:
    case PatchObservedEvent::TextInputStatus:
    case PatchObservedEvent::LayerHierarchyChanged:
      // Has anything if event exists in map.
      return basicEventToObservingPatchInstances_.contains(observedEvent);
  }
}

void EvalEventManager::onBuiltinInstanceAdded(
    EvalBuiltinInstance* const instance,
    const EvalContainer* const,
    const FrameNumber /* frameNumber */) {
  // Setup based on the observed event type(s).
  instance->enumerateObservedEvents(
      [this, instance](const PatchObservedEvent observedEvent) -> void {
        switch (observedEvent) {
          case PatchObservedEvent::None:
            // Nothing to do for None.
            break;
          case PatchObservedEvent::LayerInteraction:
          case PatchObservedEvent::LayerHover:
          case PatchObservedEvent::LayerInfo:
            // Layer events are observed during evaluation since each loop of
            // the patch observes a different layer path, so nothing to do when
            // added.
            break;
          case PatchObservedEvent::LayerLoopCount:
          case PatchObservedEvent::DataChannelResponses:
            // Nothing to setup for this; it will be connected during
            // evaluation.
            break;
          case PatchObservedEvent::ClientTouches:
          case PatchObservedEvent::ClientTrackpadTouches:
          case PatchObservedEvent::ClientMotionData:
          case PatchObservedEvent::ClientMouseData:
          case PatchObservedEvent::ClientKeyboard:
          case PatchObservedEvent::ClientDeviceAppearance:
          case PatchObservedEvent::ClientDeviceOrientation:
          case PatchObservedEvent::ClientBrowserButtons:
          case PatchObservedEvent::ClientGameControllerConnected:
          case PatchObservedEvent::ClientPhotoLibrary:
          case PatchObservedEvent::ClientTextInput:
          case PatchObservedEvent::ClientMapViewOutputs:
          case PatchObservedEvent::ConfigFacebookAccessToken:
          case PatchObservedEvent::ConfigDeviceInfo:
          case PatchObservedEvent::SgEmgGestureData:
          case PatchObservedEvent::TextInputStatus:
          case PatchObservedEvent::LayerHierarchyChanged:
            // Uses basic events for observation.
            registerPatchInstanceForBasicEvent(instance, observedEvent);
            break;
        }
      });
}

void EvalEventManager::onBuiltinInstanceRemoved(
    EvalBuiltinInstance* const instance,
    const EvalContainer* const,
    const FrameNumber frameNumber) {
  // Cleanup based on the observed event type(s).
  instance->enumerateObservedEvents(
      [this, instance, frameNumber](
          const PatchObservedEvent observedEvent) -> void {
        switch (observedEvent) {
          case PatchObservedEvent::None:
            // Nothing to do for None.
            break;
          case PatchObservedEvent::LayerInteraction:
          case PatchObservedEvent::LayerHover:
          case PatchObservedEvent::LayerInfo:
            // Make sure we do not have any references to this instance.
            clearObservedLayerPathsForPatchInstance(instance, frameNumber);
            break;
          case PatchObservedEvent::LayerLoopCount:
            // Make sure we do not have any references to this instance.
            clearPatchInstanceLoopingLayerPaths(instance);
            break;
          case PatchObservedEvent::ClientTouches:
          case PatchObservedEvent::ClientTrackpadTouches:
          case PatchObservedEvent::ClientMotionData:
          case PatchObservedEvent::ClientMouseData:
          case PatchObservedEvent::ClientKeyboard:
          case PatchObservedEvent::ClientDeviceAppearance:
          case PatchObservedEvent::ClientDeviceOrientation:
          case PatchObservedEvent::ClientBrowserButtons:
          case PatchObservedEvent::ClientGameControllerConnected:
          case PatchObservedEvent::ClientPhotoLibrary:
          case PatchObservedEvent::ClientTextInput:
          case PatchObservedEvent::ClientMapViewOutputs:
          case PatchObservedEvent::ConfigFacebookAccessToken:
          case PatchObservedEvent::ConfigDeviceInfo:
          case PatchObservedEvent::SgEmgGestureData:
          case PatchObservedEvent::TextInputStatus:
          case PatchObservedEvent::LayerHierarchyChanged:
            // Uses basic events for observation.
            unregisterPatchInstanceForBasicEvent(instance, observedEvent);
            break;
          case PatchObservedEvent::DataChannelResponses:
            clearObservedConnectionsForPatchInstance(instance);
            break;
        }
      });
}

#pragma mark - ILayerIsInteractiveProvider

bool EvalEventManager::interactiveLayersChanged(
    const FrameNumber frameNumber) const {
  return interactionEventLastUpdatedFrameNumber_ >= frameNumber;
}

bool EvalEventManager::layerIsInteractive(
    const PatchIndexPath& layerPath) const {
  return layerHasObservedEventType(
      layerPath, PatchObservedEvent::LayerInteraction);
}

#pragma mark - ILayerIsHoverableProvider

bool EvalEventManager::hoverableLayersChanged(
    const FrameNumber frameNumber) const {
  return hoverEventLastUpdatedFrameNumber_ >= frameNumber;
}

bool EvalEventManager::layerIsHoverable(const PatchIndexPath& layerPath) const {
  return layerHasObservedEventType(layerPath, PatchObservedEvent::LayerHover);
}

#pragma mark - Basic Observation

void EvalEventManager::registerPatchInstanceForBasicEvent(
    EvalBuiltinInstance* const instance,
    const PatchObservedEvent observedEvent) {
  auto it = basicEventToObservingPatchInstances_.find(observedEvent);
  if (it == basicEventToObservingPatchInstances_.end()) {
    // Nothing observing this event, so add with this instance.
    basicEventToObservingPatchInstances_[observedEvent] = {instance};
  } else {
    // Add to the set of registered patch instances for this event.
    it->second.insert(instance);
  }
}

void EvalEventManager::unregisterPatchInstanceForBasicEvent(
    EvalBuiltinInstance* const instance,
    const PatchObservedEvent observedEvent) {
  auto it = basicEventToObservingPatchInstances_.find(observedEvent);
  if (it == basicEventToObservingPatchInstances_.end()) {
    // Nothing observing this event, so already not registered.
    basicEventToObservingPatchInstances_[observedEvent] = {instance};
  } else {
    // Remove from the set of registered patch instances for this event.
    it->second.erase(instance);
    // Remove set if no other instances.
    if (it->second.empty()) {
      basicEventToObservingPatchInstances_.erase(it);
    }
  }
}

void EvalEventManager::schedulePatchInstancesForBasicEvent(
    const PatchObservedEvent observedEvent,
    const FrameNumber frameNumber) {
  auto it = basicEventToObservingPatchInstances_.find(observedEvent);
  if (it == basicEventToObservingPatchInstances_.end()) {
    return; // Nothing observing this event
  }

  for (auto* const patchInstance : it->second) {
    patchInstance->scheduleOnRunLoop(frameNumber);
  }
}

#pragma mark - Layer Looping

void EvalEventManager::associatePatchInstanceWithLoopingLayerPath(
    EvalBuiltinInstance* const patchInstance,
    const PatchIndexPath& layerPath) {
  // Only patches that observe LayerLoopCount should call this method.
  if (!patchInstance->observesEvent(PatchObservedEvent::LayerLoopCount)) {
    DEReportMustFix(
        "Patch must observe LayerLoopCount to associate with a layer loop count.");
    return;
  }

  // If the layer path applies to a specific loop index, then this will not loop
  // the patch.
  if (layerPath.lastLoopIndex() != LoopIndexAny) {
    return;
  }

  // First, add to patch instance to patch instance to layer paths map.
  {
    auto it = patchInstancesToLoopingLayerPaths_.find(patchInstance);
    if (it == patchInstancesToLoopingLayerPaths_.end()) {
      patchInstancesToLoopingLayerPaths_[patchInstance] = {layerPath};
    } else {
      it->second.insert(layerPath);
    }
  }

  // Second, add layer path to layer path to patch instances map.
  {
    auto it = layerPathToLoopedPatchInstances_.find(layerPath);
    if (it == layerPathToLoopedPatchInstances_.end()) {
      layerPathToLoopedPatchInstances_[layerPath] = {patchInstance};
    } else {
      it->second.insert(patchInstance);
    }
  }
}

void EvalEventManager::clearPatchInstanceLoopingLayerPaths(
    EvalBuiltinInstance* const patchInstance) {
  if (!patchInstance->observesEvent(PatchObservedEvent::LayerLoopCount)) {
    DEReportMustFix(
        "Patch must observe LayerLoopCount to associate with a layer loop count.");
    return;
  }

  // Find in patch instance to layer paths map.
  auto it = patchInstancesToLoopingLayerPaths_.find(patchInstance);
  if (it == patchInstancesToLoopingLayerPaths_.end()) {
    // No record of this, so just bail.
    return;
  }

  // For each associated layer path, remove this patch instance from its map.
  for (const auto& layerPath : it->second) {
    auto layerPathIt = layerPathToLoopedPatchInstances_.find(layerPath);
    if (layerPathIt == layerPathToLoopedPatchInstances_.end()) {
      // Should be an entry in the layer path map, but since none, just skip.
      continue;
    }

    // Remove from patch instances for this layer path.
    auto& patchInstances = layerPathIt->second;
    for (auto patchInstanceIt = patchInstances.begin();
         patchInstanceIt != patchInstances.end();) {
      if (*patchInstanceIt == patchInstance) {
        // Found the patch instance.
        if (patchInstances.size() == 1) {
          // If this is the only associated patch, just remove the entire entry.
          layerPathToLoopedPatchInstances_.erase(layerPathIt);
        } else {
          // If there are other patch instances, then remove just this one and
          // keep entry.
          patchInstances.erase(patchInstanceIt);
        }
        // Found and processed, so done.
        break;
      } else {
        // Keep looking for the patch instance.
        ++patchInstanceIt;
      }
    }
  }

  // Remove from patch instance to layer paths map.
  patchInstancesToLoopingLayerPaths_.erase(it);
}

#pragma mark - Render State Changes

void EvalEventManager::onInstanceChangedLoopCount(
    EvalBuiltinInstance* const patchInstance,
    const LoopCount newLoopCount,
    const FrameNumber frameNumber) {
  const LoopCount oldLoopCount = patchInstance->loopCount();
  if (oldLoopCount == newLoopCount) {
    // We might be told that the instance changed loop count when the layer that
    // it is looped by first appears, but the loop count might match our loop
    // count already, so we check and return if the loop count of this instance
    // will not change.
    return;
  } else if (oldLoopCount > newLoopCount) {
    // Make sure to clear any observations if the loop count decreased.
    // Note that if the count increases, a new loop index will be evaluated to
    // add an observation, so we do not have to do anything here.
    clearObservedLayerPathsForPatchInstance(
        patchInstance, frameNumber, newLoopCount);
    clearObservedConnectionsForPatchInstance(patchInstance, newLoopCount);
  }

  // Invalidate the loop count on the patch as it likely changed because the
  // layer loop count changed.
  patchInstance->invalidateLoopCount();

  // Schedule to run so we will recalculate the loop count and evaluate it if
  // needed.
  patchInstance->scheduleOnRunLoop(frameNumber);
}

void EvalEventManager::updateWithRenderStateProvider(
    const IRenderStateProvider* const renderStateProvider,
    const FrameNumber frameNumber) {
  // Handle each layer with updated loop count.
  if (const auto& layersWithUpdatedLoopCount =
          renderStateProvider->layersWithUpdatedLoopCount();
      !layersWithUpdatedLoopCount.empty()) {
    for (const auto& layerPath : layersWithUpdatedLoopCount) {
      // See if there are any patch instances looped by this and bail if not.
      const auto it = layerPathToLoopedPatchInstances_.find(layerPath);
      if (it == layerPathToLoopedPatchInstances_.end()) {
        continue;
      }

      // NOTE: The layer could go away, in which case there is no layer loop
      // count, but patches that are looped by layers cannot have zero loops and
      // will always have at least one loop, so default to a loop count of 1
      // when the layer is not found. Otherwise, when a layer is
      // disabled/enabled the associated patches will be disconnected when it
      // sees a loop count of zero but then not run again when it sees a loop
      // count of 1 to reconnect because the first loop of the patch will still
      // have existed.
      const LoopCount defaultLoopCount = 1;
      const LoopCount newLoopCount =
          renderStateProvider->layerLoopCount(layerPath, defaultLoopCount);

      // Process each patch instance that is looped by this layer.
      for (auto* const patchInstance : it->second) {
        onInstanceChangedLoopCount(patchInstance, newLoopCount, frameNumber);
      }
    }
  }

  // Handle each layer with updated info.
  if (const auto& layersWithUpdatedInfo =
          renderStateProvider->layersWithUpdatedInfo();
      !layersWithUpdatedInfo.empty()) {
    for (const auto& layerPath : layersWithUpdatedInfo) {
      schedulePatchInstancesObservingEventTypeForLayerPath(
          layerPath, PatchObservedEvent::LayerInfo, frameNumber);
    }
  }

  // Handle layer hierarchy changed on the previous frame.
  if (frameNumber > 0 &&
      renderStateProvider->layerHierarchyChangedOnFrame(frameNumber - 1)) {
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::LayerHierarchyChanged, frameNumber);
  }
}

#pragma mark - Client State Changes

void EvalEventManager::updateWithClientState(
    const ClientState* const clientState,
    const FrameNumber frameNumber) {
  if (const auto& touches = clientState->touches; !touches.empty()) {
    // Handle any patches observing touches
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientTouches, frameNumber);
    // Handle touches for interactive patch instances
    handleTouches(touches, PatchObservedEvent::LayerInteraction, frameNumber);
  }

  if (const auto& mouseHovers = clientState->mouseHovers;
      !mouseHovers.empty()) {
    // Handle mouse hovers for hoverable patch instances.
    handleTouches(mouseHovers, PatchObservedEvent::LayerHover, frameNumber);
  }

  if (!clientState->trackpadTouches.empty()) {
    // Handle any patches observing trackpad touches
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientTrackpadTouches, frameNumber);
  }

  if (clientState->motion.has_value() ||
      clientState->headphoneMotion.has_value()) {
    // Handle any patches observing motion data
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientMotionData, frameNumber);
  }

  if (clientState->mousePosition.has_value() ||
      !diamond::math::FloatIsZero(clientState->mouseScrollingDelta.x) ||
      !diamond::math::FloatIsZero(clientState->mouseScrollingDelta.y)) {
    // Handle any patches observing mouse data.
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientMouseData, frameNumber);
  }

  if (!clientState->keysDown.empty()) {
    // Handle any patches observing keyboard.
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientKeyboard, frameNumber);
  }

  if (clientState->appearance != lastClientStateDeviceAppearance_) {
    // Handle changes to device appearance.
    lastClientStateDeviceAppearance_ = clientState->appearance;
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientDeviceAppearance, frameNumber);
  }

  if (clientState->deviceOrientation != lastClientStateDeviceOrientation_) {
    // Handle changes to device orientation.
    lastClientStateDeviceOrientation_ = clientState->deviceOrientation;
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientDeviceOrientation, frameNumber);
  }

  {
    // Handle changes to browser forward or back button
    const auto& clientButtons = clientState->clientButtons;
    bool browserButtonsChanged = false;
    if (clientButtons.browserBackButton != lastClientStateBrowserBackButton_) {
      lastClientStateBrowserBackButton_ = clientButtons.browserBackButton;
      browserButtonsChanged = true;
    }
    if (clientButtons.browserForwardButton !=
        lastClientStateBrowserForwardButton_) {
      lastClientStateBrowserForwardButton_ = clientButtons.browserForwardButton;
      browserButtonsChanged = true;
    }
    if (browserButtonsChanged) {
      schedulePatchInstancesForBasicEvent(
          PatchObservedEvent::ClientBrowserButtons, frameNumber);
    }
  }

  {
    // Handle changes to game controller being connected.
    const auto& gameController = clientState->gameController;
    const bool gameControllerConnected =
        gameController.has_value() && gameController->connected;
    if (gameControllerConnected != lastClientStateGameControllerConnected_) {
      lastClientStateGameControllerConnected_ = gameControllerConnected;
      schedulePatchInstancesForBasicEvent(
          PatchObservedEvent::ClientGameControllerConnected, frameNumber);
    }
  }

  if (const auto& photoLibrary = clientState->photoLibrary;
      !(photoLibrary == lastClientPhotoLibrary_)) {
    // Handle changes to the photo library
    lastClientPhotoLibrary_ = photoLibrary;
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientPhotoLibrary, frameNumber);
  }

  if (const auto& textInput = clientState->textInput;
      !(textInput == lastClientTextInput_)) {
    // Text input is only sent when it changes, so goes from having a value to
    // not having a value, we do not need to send an event for that transition.
    if (textInput.has_value()) {
      lastClientTextInput_ = textInput;
      schedulePatchInstancesForBasicEvent(
          PatchObservedEvent::ClientTextInput, frameNumber);
    } else {
      lastClientTextInput_ = std::nullopt;
    }
  }

  if (clientState->mapViewOutputs != lastClientMapViewOutputs_) {
    lastClientMapViewOutputs_ = clientState->mapViewOutputs;
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::ClientMapViewOutputs, frameNumber);
  }

  if (const auto& dataChannelResponses = clientState->dataChannelResponses;
      !dataChannelResponses.empty()) {
    schedulePatchInstancesForDataChannelResponses(
        dataChannelResponses, frameNumber);
  }
}

#pragma mark - Text Input Status Changes

void EvalEventManager::updateWithTextInputStatus(
    const RendererTextInputStatus& textInputStatus,
    const FrameNumber frameNumber) {
  // Handle changes to text input status
  if (!(textInputStatus == lastTextInputStatus_)) {
    lastTextInputStatus_ = textInputStatus;
    schedulePatchInstancesForBasicEvent(
        PatchObservedEvent::TextInputStatus, frameNumber);
  }
}

#pragma mark - Config Changes

void EvalEventManager::updateWithConfig(
    const FrameNumber configLastChangedFrameNumber,
    const FrameNumber frameNumber) {
  // We only care if the config changed on the last frame.
  if (configLastChangedFrameNumber != frameNumber - 1) {
    return;
  }

  // NOTE: We currently only know if the config changed, but not what changed,
  // so we just notify everything that cares about anything in the config. If
  // this becomes a problem, then we should determine what changed and only
  // notify the events for that config item.

  // Notify everything observing config events.
  schedulePatchInstancesForBasicEvent(
      PatchObservedEvent::ConfigFacebookAccessToken, frameNumber);
  schedulePatchInstancesForBasicEvent(
      PatchObservedEvent::ConfigDeviceInfo, frameNumber);
}

#pragma mark - Observed Events

/// Returns the event observed by the patch instance that is for observing a
/// layer path.
static PatchObservedEvent observedEventForLayerPath(
    EvalBuiltinInstance* const patchInstance) {
  PatchObservedEvent observedEvent = PatchObservedEvent::None;

  patchInstance->enumerateObservedEvents(
      [&observedEvent](
          const PatchObservedEvent candidateObservedEvent) -> void {
        switch (candidateObservedEvent) {
          case PatchObservedEvent::LayerInteraction:
          case PatchObservedEvent::LayerHover:
          case PatchObservedEvent::LayerInfo:
            if (observedEvent != PatchObservedEvent::None) {
              DEReportMustFix(
                  "The patch should only observe one possible layer path event.");
            }
            observedEvent = candidateObservedEvent;
            break;
          default:
            // All other events are ignored for this type of observation.
            break;
        }
      });
  if (observedEvent == PatchObservedEvent::None) {
    DEReportMustFix(
        "This should observe some layer path event or not call this function.");
  }
  return observedEvent;
}

void EvalEventManager::setObservedLayerPathForPatchInstanceLoopIndex(
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex,
    const PatchIndexPath& layerPath,
    const FrameNumber frameNumber) {
  updateObservedLayerPathForPatchInstanceLoopIndex(
      patchInstance,
      loopIndex,
      layerPath,
      frameNumber,
      true // clearOtherObservedLayerPaths
  );
}

void EvalEventManager::addObservedLayerPathForPatchInstanceLoopIndex(
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex,
    const PatchIndexPath& layerPath,
    const FrameNumber frameNumber) {
  updateObservedLayerPathForPatchInstanceLoopIndex(
      patchInstance,
      loopIndex,
      layerPath,
      frameNumber,
      false // clearOtherObservedLayerPaths
  );
}

void EvalEventManager::updateObservedLayerPathForPatchInstanceLoopIndex(
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex,
    const PatchIndexPath& layerPath,
    const FrameNumber frameNumber,
    const bool clearOtherObservedLayerPaths) {
  const LoopCount patchLoopCount = patchInstance->loopCount();
  if (loopIndex >= patchLoopCount) {
    DEReportMustFix(
        "We should never attempt to observe a loop index that does not exist.");
    return;
  }

  const PatchObservedEvent observedEvent =
      observedEventForLayerPath(patchInstance);

  // Get the observed layer paths for the patch instance.
  // Note that we access it this way so that it will be created if it does not
  // already exist.
  auto& observedLayerPathsLoop =
      patchInstancesToObservedLayerPaths_[patchInstance];

  // Make sure this is the right size, scaling up or down.
  observedLayerPathsLoop.resize(patchLoopCount);

  // Check if clearing something for this index.
  auto& observedLayerPaths = observedLayerPathsLoop.at(loopIndex);
  if (!observedLayerPaths.empty()) {
    if (clearOtherObservedLayerPaths) {
      // If we want to clear out other observed layer paths, clear each while
      // checking to see if we already observe this layer path and keeping it if
      // we do. Clear the old association.
      bool alreadyObservingLayerPath = false;
      for (const auto& observedLayerPath : observedLayerPaths) {
        if (observedLayerPath == layerPath) {
          alreadyObservingLayerPath = true;
        } else {
          clearObservedLayerPathHelper(
              observedEvent,
              observedLayerPath,
              patchInstance,
              loopIndex,
              frameNumber);
        }
      }
      // Already observing and we cleared out any others, so we're good.
      if (alreadyObservingLayerPath) {
        return;
      }
    } else {
      // We don't want to clear out any other observed layer paths, so just
      // confirm that we do not already observe this layer path. If we do, we're
      // good.
      if (observedLayerPaths.contains(layerPath)) {
        return;
      }
    }
  }
  // Update to include the new layer path.
  observedLayerPaths.emplace(layerPath);

  // Now add to the inverse map from the layer to observing patch loop index
  // pairs. Note that we access it this way so that it will be created if it
  // does not already exist.
  auto& pairs = observedLayerPathsToPatchInstances_[layerPath];
  // Check whether there was already a patch observing for this event to know
  // whether this changes the state for the layer.
  bool wasObservedForEvent = std::any_of(
      pairs.cbegin(),
      pairs.cend(),
      [observedEvent](const std::pair<EvalBuiltinInstance*, LoopIndex>& pair) {
        return pair.first->observesEvent(observedEvent);
      });
  pairs.insert(std::make_pair(patchInstance, loopIndex));

  // If this is not the empty path (which is to hit everything) and this layer
  // was not observed for this event before now, then it has changed and we need
  // to bump the frame number.
  if (!layerPath.empty() && !wasObservedForEvent) {
    setLastUpdatedFrameNumber(observedEvent, frameNumber);
  }
}

void EvalEventManager::clearObservedLayerPathForPatchInstanceLoopIndex(
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex,
    const FrameNumber frameNumber) {
  const LoopCount patchLoopCount = patchInstance->loopCount();
  if (loopIndex >= patchLoopCount) {
    DEReportMustFix(
        "We should never attempt to clear observation for a loop index that does not exist.");
    return;
  }

  auto it = patchInstancesToObservedLayerPaths_.find(patchInstance);
  if (it == patchInstancesToObservedLayerPaths_.end()) {
    return; // Nothing for the patch instance, so we are good.
  }

  // Check if there is a value for the loop index.
  auto& observedLayerPathsLoop = it->second;
  if (loopIndex >= observedLayerPathsLoop.size()) {
    return; // Nothing for the loop index to clear.
  }

  // Has a value at the loop index, so clear it.
  auto& observedLayerPaths = observedLayerPathsLoop.at(loopIndex);
  if (observedLayerPaths.empty()) {
    return; // No value already, so nothing to clear.
  }

  // Clear in layer path map and clear it out from the vector.
  const PatchObservedEvent observedEvent =
      observedEventForLayerPath(patchInstance);
  for (const auto& observedLayerPath : observedLayerPaths) {
    clearObservedLayerPathHelper(
        observedEvent,
        observedLayerPath,
        patchInstance,
        loopIndex,
        frameNumber);
  }
  observedLayerPaths.clear();

  // Note: Do not remove vector entirely even if all nullopt since it might turn
  // on/off.
}

void EvalEventManager::clearObservedLayerPathsForPatchInstance(
    EvalBuiltinInstance* const patchInstance,
    const FrameNumber frameNumber,
    const LoopCount desiredLoopCount) {
  auto it = patchInstancesToObservedLayerPaths_.find(patchInstance);
  if (it == patchInstancesToObservedLayerPaths_.end()) {
    return; // Already clear, so nothing to remove.
  }

  const PatchObservedEvent observedEvent =
      observedEventForLayerPath(patchInstance);

  // Clear any associated layer paths.
  auto& observedLayerPathsLoop = it->second;
  const LoopCount currentLoopCount = observedLayerPathsLoop.size();
  for (LoopIndex loopIndex = desiredLoopCount; loopIndex < currentLoopCount;
       ++loopIndex) {
    const auto& observedLayerPaths = observedLayerPathsLoop.at(loopIndex);
    for (const auto& observedLayerPath : observedLayerPaths) {
      clearObservedLayerPathHelper(
          observedEvent,
          observedLayerPath,
          patchInstance,
          loopIndex,
          frameNumber);
    }
  }

  if (desiredLoopCount > 0) {
    // Resize to desired loop count.
    observedLayerPathsLoop.resize(desiredLoopCount);
  } else {
    // Remove the vector completely.
    patchInstancesToObservedLayerPaths_.erase(it);
  }
}

void EvalEventManager::clearObservedLayerPathHelper(
    const PatchObservedEvent observedEvent,
    const PatchIndexPath& layerPath,
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex,
    const FrameNumber frameNumber) {
  // Find it in the observed layer paths map.
  auto layerIt = observedLayerPathsToPatchInstances_.find(layerPath);
  if (layerIt == observedLayerPathsToPatchInstances_.end()) {
    return; // Return if nothing to clear.
  }

  // Remove the patch instance loop index pair.
  auto& pairs = layerIt->second;
  auto it = pairs.find(std::make_pair(patchInstance, loopIndex));
  if (it == pairs.end()) {
    return; // Return if not found as an observer.
  }
  pairs.erase(it);

  // If this is not the empty path (which is to hit everything) and this layer
  // is no longer observed for this event, then it has changed and we need to
  // bump the frame number.
  if (!layerPath.empty() &&
      std::none_of(
          pairs.cbegin(),
          pairs.cend(),
          [observedEvent](
              const std::pair<EvalBuiltinInstance*, LoopIndex>& pair) {
            return pair.first->observesEvent(observedEvent);
          })) {
    setLastUpdatedFrameNumber(observedEvent, frameNumber);
  }

  // If no more observers of layer path, remove it entirely.
  if (pairs.empty()) {
    observedLayerPathsToPatchInstances_.erase(layerIt);
  }
}

#pragma mark - Connection

static bool _observesDataChannelResponses(
    EvalBuiltinInstance* const patchInstance) {
  bool observes = false;
  patchInstance->enumerateObservedEvents(
      [&observes](const PatchObservedEvent candidateObservedEvent) -> void {
        if (candidateObservedEvent ==
            PatchObservedEvent::DataChannelResponses) {
          observes = true;
        }
      });
  return observes;
}

void EvalEventManager::setObservedConnectionForPatchInstanceLoopIndex(
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex,
    const PatchIndexPath& connectionID) {
  // Make sure that this patch instance observes this event.
  if (!_observesDataChannelResponses(patchInstance)) {
    return;
  }

  const LoopCount patchLoopCount = patchInstance->loopCount();
  if (loopIndex >= patchLoopCount) {
    DEReportMustFix(
        "We should never attempt to observe a loop index that does not exist.");
    return;
  }

  // If an empty connection, then just clear the observation.
  if (connectionID.empty()) {
    DEReportMustFix("We should never attempt to observe an empty connection.");
    return;
  }

  // Get the observed layer paths for the patch instance.
  // Note that we access it this way so that it will be created if it does not
  // already exist.
  auto& observedConnections =
      patchInstancesToObservedConnections_[patchInstance];

  // Make sure this is the right size, scaling up or down.
  observedConnections.resize(patchLoopCount);

  // Check if already observing this and skip if we are.
  auto& observedConnectionID = observedConnections.at(loopIndex);
  if (observedConnectionID == connectionID) {
    return;
  }

  // Set the observation.
  observedConnections[loopIndex] = connectionID;

  // Now add to the inverse map from the connection to observing patch loop
  // index pairs. Note that we access it this way so that it will be created if
  // it does not already exist.
  auto& pairs = observedConnectionsToPatchInstances_[connectionID];
  pairs.insert(std::make_pair(patchInstance, loopIndex));
}

void EvalEventManager::clearObservedConnectionForPatchInstanceLoopIndex(
    EvalBuiltinInstance* const patchInstance,
    const LoopIndex loopIndex) {
  // Make sure that this patch instance observes this event.
  if (!_observesDataChannelResponses(patchInstance)) {
    return;
  }

  const LoopCount patchLoopCount = patchInstance->loopCount();
  if (loopIndex >= patchLoopCount) {
    DEReportMustFix(
        "We should never attempt to clear a loop index that does not exist.");
    return;
  }

  // Find the connections associated with the patch instance.
  auto connectionIt = patchInstancesToObservedConnections_.find(patchInstance);
  if (connectionIt == patchInstancesToObservedConnections_.end()) {
    return; // Already clear, so nothing to remove.
  }

  // Remove the connections
  auto& observedConnections = connectionIt->second;
  for (auto& observedConnection : observedConnections) {
    auto it = observedConnectionsToPatchInstances_.find(observedConnection);
    if (it == observedConnectionsToPatchInstances_.end()) {
      continue;
    }
    auto& pairs = it->second;
    auto pairsIt = pairs.find(std::make_pair(patchInstance, loopIndex));
    if (pairsIt == pairs.end()) {
      return; // Return if not found as an observer.
    }
    pairs.erase(pairsIt);
    if (pairs.empty()) {
      observedConnectionsToPatchInstances_.erase(it);
    }
  }

  // Clear the loopIndex on the observed connections.
  if (loopIndex < observedConnections.size()) {
    observedConnections[loopIndex] = PatchIndexPath();
  }

  // Remove the vector completely, if no longer observing anything.
  if (observedConnections.empty() ||
      std::all_of(
          observedConnections.cbegin(),
          observedConnections.cend(),
          [](const auto& connectionID) { return connectionID.empty(); })) {
    patchInstancesToObservedConnections_.erase(connectionIt);
  }
}

void EvalEventManager::clearObservedConnectionsForPatchInstance(
    EvalBuiltinInstance* const patchInstance,
    const LoopCount desiredLoopCount) {
  // Make sure that this patch instance observes this event.
  if (!_observesDataChannelResponses(patchInstance)) {
    return;
  }

  // Find the connections associated with the patch instance.
  auto connectionIt = patchInstancesToObservedConnections_.find(patchInstance);
  if (connectionIt == patchInstancesToObservedConnections_.end()) {
    return; // Already clear, so nothing to remove.
  }

  // Clear any associated connections.
  auto& observedConnections = connectionIt->second;
  const LoopCount loopCount = observedConnections.size();
  for (LoopIndex loopIndex = 0; loopIndex < loopCount; ++loopIndex) {
    const auto& observedConnection = observedConnections.at(loopIndex);
    if (observedConnection.empty()) {
      continue; // Empty connections can't be observed, so we can skip.
    }

    // Remove this from the reverse lookup map.
    auto it = observedConnectionsToPatchInstances_.find(observedConnection);
    if (it == observedConnectionsToPatchInstances_.end()) {
      continue;
    }
    auto& pairs = it->second;
    auto pairsIt = pairs.find(std::make_pair(patchInstance, loopIndex));
    if (pairsIt == pairs.end()) {
      continue;
    }
    pairs.erase(pairsIt);

    // Remove the reverse lookup map if nothing else observing.
    if (pairs.empty()) {
      observedConnectionsToPatchInstances_.erase(it);
    }
  }

  if (desiredLoopCount > 0) {
    // Resize to desired loop count.
    observedConnections.resize(desiredLoopCount);
  } else {
    // Remove the vector completely.
    patchInstancesToObservedConnections_.erase(connectionIt);
  }
}

void EvalEventManager::schedulePatchInstancesForDataChannelResponses(
    const DataChannelResponseMap& responses,
    const FrameNumber frameNumber) {
  for (const auto& [connectionID, _] : responses) {
    auto it = observedConnectionsToPatchInstances_.find(connectionID);
    if (it != observedConnectionsToPatchInstances_.end()) {
      for (auto& [patchInstance, loopIndex] : it->second) {
        // Make sure that this patch instance observes this event.
        if (_observesDataChannelResponses(patchInstance)) {
          patchInstance->scheduleOnRunLoop(frameNumber);
        }
      }
    }
  }
}

#pragma mark - Handle Touches

void EvalEventManager::handleTouches(
    const std::vector<Touch>& touches,
    const PatchObservedEvent layerObservedEvent,
    const FrameNumber frameNumber) const {
  if (touches.empty()) {
    return;
  }

  // Get a set of all the touches. Include all ancestor touches, so we can skip
  // calling Touch::doesHit() and instead just look up each layer path directly.
  // Include the empty path which indicates a touch on anything, since we had
  // any touches.
  folly::F14FastSet<PatchIndexPath> touchedLayerPaths = {emptyPatchIndexPath()};
  for (const auto& touch : touches) {
    touchedLayerPaths.emplace(touch.layerPath);
    for (const auto& ancestorTouch : touch.ancestorTouches) {
      touchedLayerPaths.emplace(ancestorTouch.second.layerPath);
    }
  }

  // Find all the patch instances that are associated with this layer and event
  // and schedule them.
  for (const auto& touchedLayerPath : touchedLayerPaths) {
    schedulePatchInstancesObservingEventTypeForLayerPath(
        touchedLayerPath, layerObservedEvent, frameNumber);
  }
}

bool EvalEventManager::layerHasObservedEventType(
    const PatchIndexPath& layerPath,
    const PatchObservedEvent observedEvent) const {
  auto it = observedLayerPathsToPatchInstances_.find(layerPath);
  if (it == observedLayerPathsToPatchInstances_.end()) {
    return false;
  }

  const auto& pairs = it->second;
  return std::any_of(
      pairs.begin(),
      pairs.end(),
      [observedEvent](const std::pair<EvalBuiltinInstance*, LoopIndex>& pair) {
        return pair.first->observesEvent(observedEvent);
      });
}

void EvalEventManager::setLastUpdatedFrameNumber(
    const PatchObservedEvent event,
    const FrameNumber frameNumber) {
  switch (event) {
    case PatchObservedEvent::LayerInteraction:
      interactionEventLastUpdatedFrameNumber_ = frameNumber;
      break;
    case PatchObservedEvent::LayerHover:
      hoverEventLastUpdatedFrameNumber_ = frameNumber;
      break;
    default:
      // No last updated frame number tracking for this event.
      break;
  }
}

void EvalEventManager::schedulePatchInstancesObservingEventTypeForLayerPath(
    const PatchIndexPath& layerPath,
    const PatchObservedEvent observedEvent,
    const FrameNumber frameNumber) const {
  // Find the touched layer path in our map.
  const auto& it = observedLayerPathsToPatchInstances_.find(layerPath);

  // Skip if nothing observing this layer path.
  if (it == observedLayerPathsToPatchInstances_.end()) {
    return;
  }

  // Hit, so schedule all patch instances that are for this event.
  for (const auto& pair : it->second) {
    auto* const patchInstance = pair.first;
    // If this patch instance matches the desired event, schedule it!
    if (patchInstance->observesEvent(observedEvent)) {
      patchInstance->scheduleOnRunLoop(frameNumber);
    }
  }
}
} // namespace diamond::engine
