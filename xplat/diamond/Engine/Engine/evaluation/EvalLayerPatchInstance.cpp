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

#include "EvalLayerPatchInstance.h"

#include <diamond/foundation/layer_ports.h>
#include "EvalLayerHelpers.h"
#include "EvalPatchInstance.h"
#include "EvalPort.h"

namespace diamond::engine {
#pragma mark - Port Caches

/// Updates the cached port state with the specified values.
template <typename T>
static inline void updateCachedPortValues(
    _EvalLayerPatchInstancePortCache<T>& cache,
    const Loop& loop,
    const FrameNumber frameNumber) {
  // If this is called, then we assume it updated and update the last frame
  // number.
  cache.lastUpdatedFrameNumber = frameNumber;

  // Convert the loop of values to a vector a T values.
  const LoopCount loopCount = loop.size();
  if (loopCount) {
    std::vector<T> values;
    values.reserve(loopCount);
    for (LoopIndex loopIndex = 0; loopIndex < loopCount; ++loopIndex) {
      values.emplace_back(static_cast<T>(loop.at(loopIndex)));
    }
    cache.values = std::move(values);
  } else {
    // If the loop is empty, then set the default value for an empty
    // loop so that all reads from this will get that value.
    cache.values = {cache.defaultValueIfEmptyLoop};
  }
}

/// Updates the cached port state and values.
template <typename T>
static inline void updateCachedPort(
    _EvalLayerPatchInstancePortCache<T>& cache,
    EvalPatchInstance* const instance,
    const PortID portID,
    const FrameNumber frameNumber) {
  const bool hadPort = cache.port != nullptr;
  cache.port = instance ? instance->inputPortWithTag(portID) : nullptr;

  if (cache.port) {
    // We have a port, so we would be updated if it changed, so only set if
    // never set.
    if (!cache.values.has_value()) {
      updateCachedPortValues(cache, cache.port->readLoop(), frameNumber);
    }
  } else if (hadPort) {
    // We had a port, but no longer have a port, so clear values if we have them
    // set.
    if (cache.values.has_value()) {
      cache.values = std::nullopt;
    }
  }
}

/// Returns the cached value for the port at the given loop index.
template <typename T>
static inline T getCachedPortValue(
    const _EvalLayerPatchInstancePortCache<T>& cache,
    const LoopIndex loopIndex) {
  if (cache.values.has_value()) {
    // If we have a computed cache, return result.
    // Must use the same modulo logic as reading values from loops.
    return cache.values->at(loopIndex % cache.values->size());
  } else {
    // If we do not have a computed value, then return the default.
    return cache.defaultValueIfNotCached;
  }
}

#pragma mark - EvalLayerPatchInstance

EvalLayerPatchInstance::EvalLayerPatchInstance(
    EvalPatchInstance* const instance,
    const FrameNumber currentFrame)
    : instance_(instance),
      recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_(
          currentFrame),
      enablePortCache_({
          .defaultValueIfNotCached = true,
          // We have to assume the layer is disabled if the enabled loop is
          // null, so we don't show the layer.
          .defaultValueIfEmptyLoop = false,
      }),
      sublayerStackingPortCache_({
          .defaultValueIfNotCached = false,
          .defaultValueIfEmptyLoop = false,
      }),
      zIndexPortCache_({
          .defaultValueIfNotCached = 0,
          .defaultValueIfEmptyLoop = 0,
      }) {
  // Compute any EvalPorts based on instance.
  evalPortsChanged(currentFrame);
}

EvalLayerPatchInstance::~EvalLayerPatchInstance() = default;

ID EvalLayerPatchInstance::identifier(void) const {
  return instance_ ? instance_->identifier() : IDInvalid;
}

const std::vector<EvalLayerPatchInstance*>& EvalLayerPatchInstance::sublayers(
    void) const {
  return emptyEvalLayers();
}

const std::vector<EvalLayerPatchInstance*>&
EvalLayerPatchInstance::maskedLayers(void) const {
  return emptyEvalLayers();
}

IEvalLayerParent* EvalLayerPatchInstance::parent(void) const {
  return parent_;
}

void EvalLayerPatchInstance::setParent(IEvalLayerParent* parent) {
  parent_ = parent;
}

void EvalLayerPatchInstance::evalPortsChanged(const FrameNumber frameNumber) {
  updateCachedPort(
      enablePortCache_, instance_, LayerPorts::Enable, frameNumber);
  updateCachedPort(
      sublayerStackingPortCache_,
      instance_,
      LayerPorts::SublayerStacking,
      frameNumber);
  updateCachedPort(
      zIndexPortCache_, instance_, LayerPorts::ZIndex, frameNumber);
}

void EvalLayerPatchInstance::loopCountDidChangeOnFrame(
    const FrameNumber currentFrame) {
  // Loop count changes affect the IntermediateLayer hierarchy, so mark and
  // propagate if needed.
  markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(currentFrame);
}

void EvalLayerPatchInstance::portValueChanged(
    const EvalPort* port,
    const Loop& loop,
    const bool isInput,
    const FrameNumber currentFrame) {
  // Some input port changes affect the IntermediateLayer hierarchy.
  if (isInput) {
    switch (port->tag()) {
      case LayerPorts::Enable:
        updateCachedPortValues(enablePortCache_, loop, currentFrame);
        markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
            currentFrame);
        break;
      case LayerPorts::SublayerStacking:
        updateCachedPortValues(sublayerStackingPortCache_, loop, currentFrame);
        markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
            currentFrame);
        break;
      case LayerPorts::ZIndex:
        updateCachedPortValues(zIndexPortCache_, loop, currentFrame);
        layerHasChangeToZIndex(currentFrame);
        break;
      default:
        // No-op
        break;
    }
  }
}

void EvalLayerPatchInstance::
    childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
        const FrameNumber currentFrame) {
  // NOTE: Do not call
  // markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy() as that also
  // sets the direct member, this is only setting recursively.
  if (currentFrame >
      recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_) {
    recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_ =
        currentFrame;
    if (parent_) {
      parent_->childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
          currentFrame);
    }
  }
}

void EvalLayerPatchInstance::layerHasChangeToZIndex(
    const FrameNumber currentFrame) {
  markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(currentFrame);
  // Note: This does not affect our layer hierarchy, but rather how our
  // parent renders us, so we do not mark this layer as changed.
  if (parent_) {
    parent_->childLayerHasChangeToZIndex(currentFrame);
  }
}

void EvalLayerPatchInstance::childLayerHasChangeToZIndex(
    const FrameNumber currentFrame) {
  if (currentFrame > childHasChangeToZIndexLastFrameNumber_) {
    childHasChangeToZIndexLastFrameNumber_ = currentFrame;
    // A child z-index affects our rendering, so mark directly on us.
    markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(currentFrame);
  }
}

void EvalLayerPatchInstance::
    markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
        const FrameNumber currentFrame) {
  // Update direct
  if (currentFrame >
      directlyHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_) {
    directlyHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_ =
        currentFrame;
  }

  // Update recursive
  if (currentFrame >
      recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_) {
    recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_ =
        currentFrame;
    if (parent_) {
      parent_->childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
          currentFrame);
    }
  }
}

#pragma mark - Cast

EvalLayerBuiltinInstance* EvalLayerPatchInstance::asBuiltinInstance(void) {
  return nullptr;
}

EvalLayerComponentInstance* EvalLayerPatchInstance::asComponentInstance(void) {
  return nullptr;
}

EvalLayerComponentVirtualSublayer*
EvalLayerPatchInstance::asComponentVirtualSublayer(void) {
  return nullptr;
}

#pragma mark - Helpers

bool EvalLayerPatchInstance::
    recursivelyHasChangeThatWouldAffectIntermediateLayerHierarchy(
        const FrameNumber currentFrame) {
  return currentFrame <=
      recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_;
}

bool EvalLayerPatchInstance::
    directlyHasChangeThatWouldAffectIntermediateLayerHierarchy(
        const FrameNumber currentFrame) {
  return currentFrame <=
      directlyHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_;
}

bool EvalLayerPatchInstance::isEnabled(const LoopIndex loopIndex) const {
  return getCachedPortValue(enablePortCache_, loopIndex);
}

bool EvalLayerPatchInstance::shouldReverseZIndex(
    const LoopIndex loopIndex) const {
  return getCachedPortValue(sublayerStackingPortCache_, loopIndex);
}

bool EvalLayerPatchInstance::zIndexForChildrenHasChanged(
    const FrameNumber currentFrame) const {
  return currentFrame <= sublayerStackingPortCache_.lastUpdatedFrameNumber ||
      currentFrame <= childHasChangeToZIndexLastFrameNumber_;
}

Integer EvalLayerPatchInstance::zIndex(const LoopIndex loopIndex) const {
  return getCachedPortValue(zIndexPortCache_, loopIndex);
}

LoopCount EvalLayerPatchInstance::loopCount(void) const {
  return instance_ ? instance_->loopCount() : 0;
}
} // namespace diamond::engine
