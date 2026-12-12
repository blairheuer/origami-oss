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

#include <map>
#include <memory>

#include <diamond/foundation/builtins.h>
#include <folly/container/F14Map.h>
#include "prototype.h"

namespace diamond::engine {
class BuiltinRegistry final {
 public:
  /// Registers a PatchPrototype for a builtin.
  void registerBuiltin(std::unique_ptr<PatchPrototype> impl);

  /// Registers prototypical patches for a builtin.
  void registerBuiltinPrototypes(const std::vector<Patch>& prototypePatches);

  /// Returns the PatchPrototype for the builtin or nullptr if none.
  PatchPrototype* builtin(const Builtin builtin) const;

  /// Returns all prototypical patches for all builtins.
  const std::vector<Patch>& prototypePatches(void) const;

  /// Returns the numbers of builtins.
  size_t builtinCount(void) const;

  /// Returns a map of all builtins to ALL prototype patches.
  ///
  /// NOTE: If were to just call builtin(x)->patches() you would NOT get all the
  /// same patches because for some things we register ADDITIONAL patches with
  /// the same builtin (e.g. wireless broadcaster/receiver for splitter builtin)
  /// and those would not be returned by the main PatchPrototype returned by
  /// builtin(Builtin::SPLITTER). So this returns builtins mapped to ALL patch
  /// prototypes.
  folly::F14FastMap<Builtin, std::vector<Patch>> prototypePatchesByBuiltin(
      void) const;

 private:
  /// Adds prototypical patches to the registry.
  void addPatches(const std::vector<Patch>& patches);

  folly::F14FastMap<Builtin, std::unique_ptr<PatchPrototype>> builtins_;
  std::vector<Patch> prototypes_;
};
} // namespace diamond::engine
