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

#include <diamond/foundation/types.h>

namespace diamond::engine {
class EvalBuiltinInstance;
class EvalContainer;

/// Interface for objects that observe adding/removing EvalBuiltinInstances.
class IEvalBuiltinInstanceLifecycleObserver {
 public:
  /// Call whenever a builtin instance is  to notify observer.
  virtual void onBuiltinInstanceAdded(
      EvalBuiltinInstance* const instance,
      const EvalContainer* const container,
      const FrameNumber frameNumber) = 0;

  /// Call whenever a builtin instance is removed to notify observer.
  virtual void onBuiltinInstanceRemoved(
      EvalBuiltinInstance* const instance,
      const EvalContainer* const container,
      const FrameNumber frameNumber) = 0;

  virtual ~IEvalBuiltinInstanceLifecycleObserver() {}
};
} // namespace diamond::engine
