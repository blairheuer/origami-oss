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

#include "EvalLayerBuiltinInstance.h"

#include "EvalBuiltinInstance.h"

namespace diamond::engine {
EvalLayerBuiltinInstance::EvalLayerBuiltinInstance(
    EvalBuiltinInstance* const instance,
    const FrameNumber currentFrame)
    : EvalLayerPatchInstance(instance, currentFrame), instance_(instance) {
  // Set pointer from EvalBuiltinInstance to this EvalLayerBuiltinInstance.
  if (instance) {
    instance->setEvalLayerBuiltinInstance(this);
  }
}

EvalBuiltinInstance* EvalLayerBuiltinInstance::builtinInstance(void) {
  return instance_;
}

const std::vector<EvalLayerPatchInstance*>& EvalLayerBuiltinInstance::sublayers(
    void) const {
  return sublayers_;
}

const std::vector<EvalLayerPatchInstance*>&
EvalLayerBuiltinInstance::maskedLayers(void) const {
  return maskedLayers_;
}

EvalLayerBuiltinInstance* EvalLayerBuiltinInstance::asBuiltinInstance(void) {
  return this;
}

#pragma mark - IEvalLayerCanSetSublayers

void EvalLayerBuiltinInstance::setSublayers(
    std::vector<EvalLayerPatchInstance*> sublayers) {
  sublayers_ = std::move(sublayers);

  // Set parent on sublayers.
  for (auto& sublayer : sublayers_) {
    sublayer->setParent(this);
  }
}

#pragma mark - IEvalLayerCanSetMaskedLayers

void EvalLayerBuiltinInstance::setMaskedLayers(
    std::vector<EvalLayerPatchInstance*> maskedLayers) {
  maskedLayers_ = std::move(maskedLayers);

  // Set parent on masked layers.
  for (auto& maskedLayer : maskedLayers_) {
    maskedLayer->setParent(this);
  }
}
} // namespace diamond::engine
