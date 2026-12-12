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

#include <diamond/foundation/defs.h>
#include <diamond/foundation/types.h>
#include "../evaluator/portmap.h"

namespace diamond::engine {
class ExecBuiltinInstance;
class ExecComponentInstance;
struct ExecPatch;

/// Base class for computed execution models for patch instances.
class ExecPatchInstance {
 public:
  explicit ExecPatchInstance(const ExecPatch& instance);
  virtual ~ExecPatchInstance() = 0;

  /// Returns the identifier of the instance.
  PatchID identifier(void) const;

  /// Returns this as an ExecBuiltinInstance if one otherwise nullptr. Helps
  /// avoid expensive dynamic casting.
  virtual const ExecBuiltinInstance* asBuiltinInstance(void) const = 0;

  /// Returns this as an ExecComponentInstance if one otherwise nullptr. Helps
  /// avoid expensive dynamic casting.
  virtual const ExecComponentInstance* asComponentInstance(void) const = 0;

  /// Returns the sublayers identifiers. Not that currently we only care about
  /// component instance sublayers ExecBuiltinInstance will return an empty
  /// vector unless someone intentionally sets a value in the future.
  const std::vector<PatchID>& sublayerIDs(void) const;

  /// Set a vector of sublayer identifiers.
  /// NOTE: Marked as const using a mutable member variable as we need to set
  /// these on the already built const ExecPatchInstances in ExecPatchContainer.
  void setSublayerIDs(std::vector<PatchID> sublayers) const;

  /// Returns the ExecPatch for this instance. This is not the main, but
  /// rather this patch inside the container (root or component).
  const std::shared_ptr<const ExecPatch>& instanceExecPatch(void) const;

 private:
  /// The identifier of the instance.
  const PatchID identifier_ = IDInvalid;

  /// The ExecPatch representing this instance.
  const std::shared_ptr<const ExecPatch> instanceExecPatch_;

  /// The sublayer identifiers when the instance is a Component Instance.
  mutable std::vector<PatchID> sublayerIDs_;
};
} // namespace diamond::engine
