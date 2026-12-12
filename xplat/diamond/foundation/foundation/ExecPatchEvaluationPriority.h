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

#include <cstddef>
#include <cstdint>

namespace diamond::engine {
/// Struct that defines the evaluation priority for a patch. For now this is
/// just the order, but it can be extended if we have more information about
/// what patches can be evaluated in parallel.
struct ExecPatchEvaluationPriority {
  /// The evaluation order in the current container.
  /// Starts with 1 and lower numbers should be evaluated before higher numbers.
  /// Defaults to SIZE_MAX so that any undefined priority takes place last.
  size_t order = SIZE_MAX;

  /// Priority comparisons.
  bool operator==(const ExecPatchEvaluationPriority& other) const;
  bool operator!=(const ExecPatchEvaluationPriority& other) const;
  bool operator>(const ExecPatchEvaluationPriority& other) const;
  bool operator>=(const ExecPatchEvaluationPriority& other) const;
  bool operator<(const ExecPatchEvaluationPriority& other) const;
  bool operator<=(const ExecPatchEvaluationPriority& other) const;
};
} // namespace diamond::engine
