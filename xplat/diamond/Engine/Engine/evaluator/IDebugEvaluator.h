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

#include "EvaluatorType.h"

namespace diamond::engine {
struct EvalStatistics;
struct RenderState;

/// Methods used to debug the evaluator.
class IDebugEvaluator {
 public:
  /// Sets whether to collect statistics. Should turn on when needed and off
  /// when not.
  virtual void setShouldCollectStatistics(
      const bool shouldCollectStatistics) = 0;
  /// Statistics for the last frame of evaluation.
  virtual const EvalStatistics statistics(void) const = 0;
  /// The type of the evaluator.
  virtual EvaluatorType evaluatorType(void) const = 0;
  /// Whether the evaluator is paused.
  virtual bool paused(void) const = 0;

  virtual ~IDebugEvaluator() {}
};
} // namespace diamond::engine
