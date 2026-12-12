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

#include "ExecPatchInstance.h"

#include <diamond/foundation/ExecPatch.h>

namespace diamond::engine {
ExecPatchInstance::ExecPatchInstance(const ExecPatch& instance)
    : identifier_(instance.identifier),
      instanceExecPatch_(std::make_shared<const ExecPatch>(instance)) {}

ExecPatchInstance::~ExecPatchInstance() {}

const std::shared_ptr<const ExecPatch>& ExecPatchInstance::instanceExecPatch(
    void) const {
  return instanceExecPatch_;
}

PatchID ExecPatchInstance::identifier(void) const {
  return identifier_;
}

const std::vector<PatchID>& ExecPatchInstance::sublayerIDs(void) const {
  return sublayerIDs_;
}

void ExecPatchInstance::setSublayerIDs(std::vector<PatchID> sublayerIDs) const {
  sublayerIDs_ = std::move(sublayerIDs);
}
} // namespace diamond::engine
