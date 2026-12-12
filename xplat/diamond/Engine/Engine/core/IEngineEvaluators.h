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
class ComponentReference;
class IDebugEvaluator;
class IEditorBridgeEvaluator;
class ITestEvaluator;

/// Interface for the engine to handle Evaluators.
class IEngineEvaluators {
 public:
  /// Creates an Evaluator with the given identifier. Returns success.
  virtual bool createEvaluator(const ID evaluatorID) = 0;

  /// Deletes the Evaluator with the given identifier. Returns success.
  virtual bool deleteEvaluator(const ID evaluatorID) = 0;

  /// Creates an Evaluator with the given identifier for the given component.
  /// Returns success.
  virtual bool createComponentEvaluator(
      const ID evaluatorID,
      std::string componentPrototype,
      ComponentReference componentReference) = 0;

  /// Returns the editor bridge evaluator for the given evaluator ID.
  virtual const IEditorBridgeEvaluator* editorBridgeEvaluator(
      const ID evaluatorID) const = 0;

  /// Returns the debug evaluator for the given evaluator ID.
  virtual IDebugEvaluator* debugEvaluator(const ID evaluatorID) const = 0;

  /// Returns the test evaluator for the given evaluator ID.
  virtual ITestEvaluator* testEvaluator(const ID evaluatorID) const = 0;

  virtual ~IEngineEvaluators() {}
};
} // namespace diamond::engine
