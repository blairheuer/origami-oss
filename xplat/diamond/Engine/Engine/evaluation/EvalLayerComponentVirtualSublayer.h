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

#include <diamond/foundation/LoopDefs.h>
#include "EvalLayerPatchInstance.h"

namespace diamond::engine {
class EvalLayerComponentSublayerPlaceholder;

/// EvalLayer for virtual sublayers. These can exist in multiple heirarchies,
/// but point back to one EvalPatchInstance so some amount of indirection is
/// used to track them.
class EvalLayerComponentVirtualSublayer final : public EvalLayerPatchInstance {
 public:
  EvalLayerComponentVirtualSublayer(
      EvalLayerComponentSublayerPlaceholder* const placeholder,
      const LoopIndex loopIndex,
      const FrameNumber currentFrame);
  ~EvalLayerComponentVirtualSublayer() override = default;

  /// Returns the placeholder with which this virtual sublayer is associated.
  EvalLayerComponentSublayerPlaceholder* placeholder(void);

  /// Returns the loop index for this virtual sublayer.
  [[nodiscard]] LoopIndex loopIndex(void) const;

#pragma mark - EvalLayerPatchInstance

  [[nodiscard]] EvalLayerComponentVirtualSublayer* asComponentVirtualSublayer(
      void) override;

 protected:
  /// The placeholder that contains this virtual sublayer.
  EvalLayerComponentSublayerPlaceholder* const placeholder_ = nullptr;

  /// The loop index for this virtual sublayer.
  const LoopIndex loopIndex_ = 0;
};
} // namespace diamond::engine
