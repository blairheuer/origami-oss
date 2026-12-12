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

#include "EvalLayerComponentContainer.h"

#include "EvalLayerComponentInstance.h"

namespace diamond::engine {
EvalLayerComponentContainer::EvalLayerComponentContainer(
    EvalLayerComponentInstance* const instance)
    : instance_(instance) {}

EvalLayerComponentInstance* EvalLayerComponentContainer::componentInstance(
    void) const {
  return instance_;
}

const std::vector<EvalLayerPatchInstance*>&
EvalLayerComponentContainer::sublayers(void) const {
  return sublayers_;
}

#pragma mark - IEvalLayerCanSetSublayers

void EvalLayerComponentContainer::setSublayers(
    std::vector<EvalLayerPatchInstance*> sublayers) {
  sublayers_ = std::move(sublayers);

  // Set parent on sublayers.
  for (auto& sublayer : sublayers_) {
    sublayer->setParent(this);
  }
}

#pragma mark - IEvalLayerParent

void EvalLayerComponentContainer::
    childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
        const FrameNumber currentFrame) {
  // Whenever a change happens to a child of a component container, we just have
  // to pass that along to its container instance.
  instance_->childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
      currentFrame);
}

void EvalLayerComponentContainer::childLayerHasChangeToZIndex(
    const FrameNumber currentFrame) {
  // When the child of component container is told that a child layer has a
  // change to  z-index, we have to tell the actual instance that it had a
  // change to the z-index, so that it will be marked as having a change to the
  // z-index. NOTE: We are not calling childLayerHasChangeToZIndex() on the
  // instance on purpose. Read comment above!
  instance_->layerHasChangeToZIndex(currentFrame);
}
} // namespace diamond::engine
