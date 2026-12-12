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

#include "EvalLayerPatchInstance.h"

namespace diamond::engine {
class EvalContainerInstance;

/// Base class for EvalLayer for EvalContainerInstances.
class EvalLayerContainerInstance : public EvalLayerPatchInstance {
 public:
  EvalLayerContainerInstance(
      EvalContainerInstance* const instance,
      const FrameNumber currentFrame);
  ~EvalLayerContainerInstance() override = default;

  /// Returns the instance that backs this layer.
  EvalContainerInstance* containerInstance(void);

 protected:
  /// The instance that backs this layer.
  EvalContainerInstance* instance_ = nullptr;
};
} // namespace diamond::engine
