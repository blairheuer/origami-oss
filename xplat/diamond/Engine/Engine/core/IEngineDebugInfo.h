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

#include <memory>

#include <diamond/foundation/types.h>

namespace diamond::engine {
class BuiltinRegistry;
class Composition;
class ExecComposition;
class IDebugEvaluator;

/// Interface for the engine to get extra debug info. Used in debug console.
class IEngineDebugInfo {
 public:
  /// Returns the BuiltinRegistry.
  virtual const std::shared_ptr<const BuiltinRegistry>& builtinRegistry(
      void) const = 0;

  /// Returns the Composition.
  virtual const std::shared_ptr<Composition>& composition(void) const = 0;

  /// Returns the ExecComposition.
  virtual const std::shared_ptr<ExecComposition>& execComposition(
      void) const = 0;

  /// Calls function for each Evaluator.
  virtual void iterateDebugEvaluators(
      std::function<void(const ID evaluatorID, IDebugEvaluator* evaluator)> fn)
      const = 0;

  virtual ~IEngineDebugInfo() = default;
  IEngineDebugInfo() = default;
  IEngineDebugInfo(const IEngineDebugInfo&) = delete;
  IEngineDebugInfo& operator=(const IEngineDebugInfo&) = delete;
  IEngineDebugInfo(IEngineDebugInfo&&) = delete;
  IEngineDebugInfo& operator=(IEngineDebugInfo&&) = delete;
};
} // namespace diamond::engine
