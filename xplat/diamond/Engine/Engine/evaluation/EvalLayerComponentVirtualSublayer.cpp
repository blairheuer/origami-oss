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

#include "EvalLayerComponentVirtualSublayer.h"

#include "EvalContainerInstance.h"
#include "EvalLayerHelpers.h"

namespace diamond::engine {
EvalLayerComponentVirtualSublayer::EvalLayerComponentVirtualSublayer(
    EvalLayerComponentSublayerPlaceholder* const placeholder,
    const LoopIndex loopIndex,
    const FrameNumber currentFrame)
    : EvalLayerPatchInstance(nullptr, currentFrame),
      placeholder_(placeholder),
      loopIndex_(loopIndex) {}

EvalLayerComponentSublayerPlaceholder*
EvalLayerComponentVirtualSublayer::placeholder(void) {
  return placeholder_;
}

LoopIndex EvalLayerComponentVirtualSublayer::loopIndex(void) const {
  return loopIndex_;
}

#pragma mark - EvalLayerPatchInstance

EvalLayerComponentVirtualSublayer*
EvalLayerComponentVirtualSublayer::asComponentVirtualSublayer(void) {
  return this;
}
} // namespace diamond::engine
