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

#include "ExecBuiltinInstance.h"

#include <diamond/foundation/ExecPatch.h>
#include "../builtins/BuiltinRegistry.h"

namespace diamond::engine {
ExecBuiltinInstance::ExecBuiltinInstance(
    const ExecPatch& instance,
    const std::shared_ptr<const BuiltinRegistry>& builtinRegistry)
    : ExecPatchInstance(instance),
      builtin_(instance.builtin),
      // In some cases we load the library without wanting to run it, so the
      // builtinRegistry may be null in that case and it is okay not to call it.
      patchPrototype_(
          builtinRegistry ? builtinRegistry->builtin(builtin_) : nullptr) {}

const ExecBuiltinInstance* ExecBuiltinInstance::asBuiltinInstance(void) const {
  return this;
}

const ExecComponentInstance* ExecBuiltinInstance::asComponentInstance(
    void) const {
  return nullptr;
}

Builtin ExecBuiltinInstance::builtin(void) const {
  return builtin_;
}

const PatchPrototype* const ExecBuiltinInstance::patchPrototype(void) const {
  return patchPrototype_;
}

const std::shared_ptr<const ExecPatch>& ExecBuiltinInstance::mainExecPatch(
    void) const {
  // For builtins, the instance is the main!
  return instanceExecPatch();
}
} // namespace diamond::engine
