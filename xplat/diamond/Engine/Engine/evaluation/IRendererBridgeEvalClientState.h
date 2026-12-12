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
struct ClientState;

/// Interface for EvalClientState that is passed to RendererBridges.
class IRendererBridgeEvalClientState {
 public:
  /// Sets client state for the specified client.
  virtual void setClientState(ID clientId, const ClientState& clientState) = 0;

  /// Clears client state for the specified client.
  virtual void clearClientState(ID clientId) = 0;

  virtual ~IRendererBridgeEvalClientState() {}
};
} // namespace diamond::engine
