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

#include "ExecPatchContainer.h"

namespace diamond::engine {
struct Patch;
class BuiltinRegistry;
class IStaticValueProvider;
class IExecComponentByPrototypeProvider;

/// Computed execution model of the root.
class ExecRoot final : public ExecPatchContainer {
 public:
  ExecRoot(
      const std::shared_ptr<const Patch>& patch,
      std::shared_ptr<const IStaticValueProvider> staticValueProvider,
      std::shared_ptr<const IExecComponentByPrototypeProvider>
          componentByPrototypeProvider,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);
  ~ExecRoot() = default;
};
} // namespace diamond::engine
