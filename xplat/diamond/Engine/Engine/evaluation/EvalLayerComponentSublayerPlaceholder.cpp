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

#include "EvalLayerComponentSublayerPlaceholder.h"

#include <diamond/DEReport/DEReport.h>

namespace diamond::engine {
EvalLayerComponentSublayerPlaceholder::EvalLayerComponentSublayerPlaceholder(
    EvalLayerComponentInstance* const instance)
    : instance_(instance) {}

EvalLayerComponentInstance*
EvalLayerComponentSublayerPlaceholder::layerComponentInstance(void) {
  return instance_;
}

void EvalLayerComponentSublayerPlaceholder::setContainerLoopCount(
    const LoopCount loopCount,
    const FrameNumber currentFrame) {
  const LoopCount currentLoopCount = virtualSublayers_.size();
  if (currentLoopCount == loopCount) {
    // Already the same, so nothing to do.
  } else if (currentLoopCount > loopCount) {
    // Resize down to loop count.
    virtualSublayers_.resize(loopCount);
  } else {
    // Resize up to loop count.
    virtualSublayers_.reserve(loopCount);
    for (LoopIndex loopIndex = currentLoopCount; loopIndex < loopCount;
         ++loopIndex) {
      virtualSublayers_.push_back(
          std::make_unique<EvalLayerComponentVirtualSublayer>(
              this, loopIndex, currentFrame));
    }
  }
}

EvalLayerComponentVirtualSublayer*
EvalLayerComponentSublayerPlaceholder::virtualSublayer(
    const LoopIndex containerLoopIndex) {
  if (containerLoopIndex >= virtualSublayers_.size()) {
    DEReportMustFix(
        "Attempted to read virtual sublayer for container loop index %zu that does not exist.",
        containerLoopIndex);
    return nullptr;
  }
  return virtualSublayers_.at(containerLoopIndex).get();
}

const std::vector<EvalLayerPatchInstance*>&
EvalLayerComponentSublayerPlaceholder::sublayers(void) const {
  return sublayers_;
}

#pragma mark - IEvalLayerCanSetSublayers

void EvalLayerComponentSublayerPlaceholder::setSublayers(
    std::vector<EvalLayerPatchInstance*> sublayers) {
  sublayers_ = std::move(sublayers);

  // Set parent on sublayers.
  for (auto& sublayer : sublayers_) {
    sublayer->setParent(this);
  }
}

#pragma mark - IEvalLayerParent

void EvalLayerComponentSublayerPlaceholder::
    childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
        const FrameNumber currentFrame) {
  // Whenever a change happens to a child of a sublayer placeholder, that means
  // the layers being put in the place of the virtual sublayer had an update, so
  // we need to propagate it to all virtual sublayers so that they can propagate
  // up their hierarchies.
  for (auto& virtualSublayer : virtualSublayers_) {
    virtualSublayer
        ->childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
            currentFrame);
  }
}

void EvalLayerComponentSublayerPlaceholder::childLayerHasChangeToZIndex(
    const FrameNumber currentFrame) {
  // When the sublayer placeholder is told that a child layer has a change to
  // z-index, we have to tell each of the virtual sublayers that it had a change
  // to the z-index, so that it will be marked as having a change to the
  // z-index. NOTE: We are not calling childLayerHasChangeToZIndex() on the
  // virtual sublayers on purpose. Read comment above!
  for (auto& virtualSublayer : virtualSublayers_) {
    virtualSublayer->layerHasChangeToZIndex(currentFrame);
  }
}
} // namespace diamond::engine
