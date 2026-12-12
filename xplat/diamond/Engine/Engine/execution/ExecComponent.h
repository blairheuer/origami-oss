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

#include <diamond/foundation/ComponentReference.h>

#include "ExecPatchContainer.h"

namespace diamond::engine {
class IStaticValueProvider;
struct Patch;

/// Computed execution main of a component patch.
class ExecComponent : public ExecPatchContainer {
 public:
  ExecComponent(
      const std::shared_ptr<const Patch>& patch,
      std::shared_ptr<const IStaticValueProvider> staticValueProvider,
      std::shared_ptr<const IExecComponentByPrototypeProvider>
          componentByPrototypeProvider,
      const std::shared_ptr<const BuiltinRegistry>& builtinRegistry);
  ~ExecComponent() = default;

  /// Returns the prototype for the component main.
  const std::string& prototype(void) const;

  /// Returns the component reference for the component main.
  const ComponentReference& componentReference(void) const;

  /// Returns whether this is a layer component.
  bool isLayerComponent(void) const;

  /// Returns the container size in canvas, if any, otherwise returns { 0, 0 }.
  /// Only relevant for layer main components.
  FloatVec2 canvasContainerSize(void) const;

 private:
  /// The prototype for the component main.
  std::string prototype_;

  /// The component reference for the component main.
  ComponentReference componentReference_{};

  /// Whether this is a layer component.
  const bool isLayerComponent_ = false;

  /// The container size in canvas, if any.
  const FloatVec2 canvasContainerSize_ = {0., 0.};
};
} // namespace diamond::engine
