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

#include <diamond/foundation/builtins_generated.h>
#include "ExecPatchInstance.h"

namespace diamond::engine {
struct ExecPatch;
struct Patch;
class BuiltinRegistry;
class PatchPrototype;

/// Computed execution instance of a builtin patch.
class ExecBuiltinInstance final : public ExecPatchInstance {
 public:
  ExecBuiltinInstance(
      const ExecPatch& instance,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);
  ~ExecBuiltinInstance() = default;

  /// Returns this as an ExecBuiltinInstance.
  const ExecBuiltinInstance* asBuiltinInstance(void) const override;

  /// Returns nullptr as this is not an ExecComponentInstance.
  const ExecComponentInstance* asComponentInstance(void) const override;

  /// Returns the builtin of the instance.
  Builtin builtin(void) const;

  /// Returns the patch prototype for the builtin.
  [[nodiscard]] const PatchPrototype* const patchPrototype(void) const;

  /// Returns the main ExecPatch for this instance.
  const std::shared_ptr<const ExecPatch>& mainExecPatch(void) const;

 private:
  /// The builtin of the instance.
  const Builtin builtin_ = Builtin::DO_NOTHING;

  /// The patch prototype for the builtin.
  const PatchPrototype* const patchPrototype_ = nullptr;
};
} // namespace diamond::engine
