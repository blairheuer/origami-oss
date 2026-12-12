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

#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine::LoopMutations {
// Abstractly defines a mutation operation for a Loop
struct Mutation {
  // Return true to get an index port and index passed to the mutation function
  virtual bool requiresIndex() {
    return false;
  };

  // Return true to get a value port
  virtual bool requiresValue() {
    return true;
  };

  // If NO then the mutation will run anytime the input changes
  virtual bool requiresPulse() {
    return true;
  }

  // Index will be set to 0 when requiresIndex returns false
  // if requiresValue returns false then values will just be an empty array
  virtual void
  mutate(Loop& /* input */, const Loop& values, Loop::size_type index = 0) {};
};
} // namespace diamond::engine::LoopMutations
