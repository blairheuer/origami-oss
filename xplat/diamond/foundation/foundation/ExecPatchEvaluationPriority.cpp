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

#include "ExecPatchEvaluationPriority.h"

namespace diamond::engine {
// Note: Define relative priority in this method which is reused in the
// overloaded operators below.
static inline bool greaterThan(
    const ExecPatchEvaluationPriority& lhs,
    const ExecPatchEvaluationPriority& rhs) {
  // A higher order is lower priority.
  return lhs.order < rhs.order;
}

static inline bool equalTo(
    const ExecPatchEvaluationPriority& lhs,
    const ExecPatchEvaluationPriority& rhs) {
  return lhs.order == rhs.order;
}

bool ExecPatchEvaluationPriority::operator==(
    const ExecPatchEvaluationPriority& other) const {
  return equalTo(*this, other);
}

bool ExecPatchEvaluationPriority::operator!=(
    const ExecPatchEvaluationPriority& other) const {
  return !equalTo(*this, other);
}

bool ExecPatchEvaluationPriority::operator<(
    const ExecPatchEvaluationPriority& other) const {
  return !greaterThan(*this, other) && !equalTo(*this, other);
}

bool ExecPatchEvaluationPriority::operator<=(
    const ExecPatchEvaluationPriority& other) const {
  return !greaterThan(*this, other);
}

bool ExecPatchEvaluationPriority::operator>(
    const ExecPatchEvaluationPriority& other) const {
  return greaterThan(*this, other);
}

bool ExecPatchEvaluationPriority::operator>=(
    const ExecPatchEvaluationPriority& other) const {
  return greaterThan(*this, other) || equalTo(*this, other);
}
} // namespace diamond::engine
