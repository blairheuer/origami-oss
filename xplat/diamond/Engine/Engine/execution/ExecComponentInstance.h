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

#include "ExecPatchInstance.h"

namespace diamond::engine {
class ExecComponent;
class IExecComponentByPrototypeProvider;
class IExecComponentByReferenceProvider;
struct ExecPatch;
struct Patch;

/// Computed execution instance of a component patch.
class ExecComponentInstance final : public ExecPatchInstance {
 public:
  ExecComponentInstance(
      const ExecPatch& instance,
      std::string prototype,
      ComponentReference componentReference);
  ~ExecComponentInstance() = default;

  /// Returns nullptr as this is not an ExecBuiltinInstance.
  const ExecBuiltinInstance* asBuiltinInstance(void) const override;

  /// Returns this as an ExecComponentInstance.
  const ExecComponentInstance* asComponentInstance(void) const override;

  /// Returns the prototype for the component main for this instance.
  const std::string& prototype(void) const;

  /// Returns the component reference for the component main for this instance.
  const ComponentReference& componentReference(void) const;

  /// Returns a pointer to the component main for this instance, looking up if
  /// none cached.
  std::shared_ptr<const ExecComponent> mainExecComponent(
      const IExecComponentByPrototypeProvider* const
          componentByPrototypeProvider,
      const IExecComponentByReferenceProvider* const
          compositionComponentByReferenceProvider) const;

 private:
  /// The prototype for the component main for this instance.
  const std::string prototype_;

  /// The component reference for the component main for this instance.
  ComponentReference componentReference_{};

  /// Stores a weak pointer to the component main that has been looked up.
  mutable std::weak_ptr<const ExecComponent> mainExecComponent_;
};
} // namespace diamond::engine
