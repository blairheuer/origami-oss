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

namespace diamond::engine {
/**
Subclass SharedAsyncPromiseKey to make a key for your SharedAsyncPromise
subclass. See SharedAsyncPromiseStore for more about usage and
PatchIndexPathSharedAsyncPromiseKey for for a complete example.
*/
class SharedAsyncPromiseKey {
 public:
  virtual ~SharedAsyncPromiseKey() = 0;

  /// You must implement an equality operator that will return true if
  /// and only if the keys are identical. Be sure to check that it is
  /// not another subclass of SharedAsyncPromiseKey.
  virtual bool operator==(const SharedAsyncPromiseKey& other) const = 0;
};
} // namespace diamond::engine
