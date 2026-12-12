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

#include "EvalLayerComponentInstance.h"

#include <diamond/DEReport/DEReport.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
EvalLayerComponentInstance::EvalLayerComponentInstance(
    EvalContainerInstance* const instance,
    const FrameNumber currentFrame)
    : EvalLayerContainerInstance(instance, currentFrame) {}

#pragma mark - EvalLayerComponentContainer

void EvalLayerComponentInstance::setContainerLoopCount(
    const LoopCount loopCount,
    const FrameNumber currentFrame) {
  const LoopCount currentLoopCount = containers_.size();
  if (currentLoopCount == loopCount) {
    // Already the same, so nothing to do.
  } else if (currentLoopCount > loopCount) {
    // Resize down to loop count.
    containers_.resize(loopCount);
  } else {
    // Resize up to loop count.
    containers_.reserve(loopCount);
    for (LoopIndex loopIndex = currentLoopCount; loopIndex < loopCount;
         ++loopIndex) {
      containers_.push_back(
          std::make_unique<EvalLayerComponentContainer>(this));
    }
  }

  // Update all the placeholders with the current loop count.
  for (auto& [placeholderID, placeholder] : placeholders_) {
    placeholder.setContainerLoopCount(loopCount, currentFrame);
  }
}

EvalLayerComponentContainer* EvalLayerComponentInstance::containerForLoopIndex(
    const LoopIndex loopIndex) {
  if (loopIndex >= containers_.size()) {
    DEReportWarning(
        "Attempted to access EvalLayerComponentContainer for invalid loop index %zu when count was %zu.",
        loopIndex,
        containers_.size());
    return nullptr;
  }
  return containers_.at(loopIndex).get();
}

LoopCount EvalLayerComponentInstance::containerLoopCount(void) const {
  return containers_.size();
}

#pragma mark - EvalLayerComponentSublayerPlaceholder

void EvalLayerComponentInstance::setSublayerPlaceholderIDs(
    const folly::F14FastSet<PatchID>& sublayerPlaceholderIDs) {
  // Compute current ids.
  folly::F14FastSet<PatchID> currentSublayerPlaceholderIDs;
  currentSublayerPlaceholderIDs.reserve(placeholders_.size());
  for (const auto& [key, placeholder] : placeholders_) {
    currentSublayerPlaceholderIDs.insert(key);
  }

  // Remove any sublayer placeholders that existed before but no longer exist.
  {
    folly::F14FastSet<PatchID> removedSublayerPlaceholderIDs;
    std::set_difference(
        currentSublayerPlaceholderIDs.cbegin(),
        currentSublayerPlaceholderIDs.cend(),
        sublayerPlaceholderIDs.cbegin(),
        sublayerPlaceholderIDs.cend(),
        std::inserter(
            removedSublayerPlaceholderIDs,
            removedSublayerPlaceholderIDs.end()));
    for (const auto sublayerPlaceholderID : removedSublayerPlaceholderIDs) {
      placeholders_.erase(sublayerPlaceholderID);
    }
  }

  // Add any sublayer placeholders that did not already exist.
  {
    folly::F14FastSet<PatchID> addedSublayerPlaceholderIDs;
    std::set_difference(
        sublayerPlaceholderIDs.cbegin(),
        sublayerPlaceholderIDs.cend(),
        currentSublayerPlaceholderIDs.cbegin(),
        currentSublayerPlaceholderIDs.cend(),
        std::inserter(
            addedSublayerPlaceholderIDs, addedSublayerPlaceholderIDs.end()));

    for (const auto sublayerPlaceholderID : addedSublayerPlaceholderIDs) {
      placeholders_.emplace(
          std::piecewise_construct,
          std::forward_as_tuple(sublayerPlaceholderID),
          std::forward_as_tuple(this));
    }
  }
}

EvalLayerComponentSublayerPlaceholder*
EvalLayerComponentInstance::sublayerPlaceholder(
    const PatchID sublayerPlaceholderID) {
  return folly::get_ptr(placeholders_, sublayerPlaceholderID);
}

#pragma mark - EvalLayerPatchInstance

const std::vector<EvalLayerPatchInstance*>&
EvalLayerComponentInstance::maskedLayers(void) const {
  return maskedLayers_;
}

EvalLayerComponentInstance* EvalLayerComponentInstance::asComponentInstance(
    void) {
  return this;
}

#pragma mark - IEvalLayerCanSetMaskedLayers

void EvalLayerComponentInstance::setMaskedLayers(
    std::vector<EvalLayerPatchInstance*> maskedLayers) {
  maskedLayers_ = std::move(maskedLayers);

  // Set parent on masked layers.
  for (auto& maskedLayer : maskedLayers_) {
    maskedLayer->setParent(this);
  }
}
} // namespace diamond::engine
