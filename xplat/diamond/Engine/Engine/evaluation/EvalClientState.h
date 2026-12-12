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

#include <diamond/foundation/client_state.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include "IRendererBridgeEvalClientState.h"

namespace diamond::engine {
// Evaluation state for a given Evaluator.
class EvalClientState final : public IRendererBridgeEvalClientState {
 public:
  EvalClientState() = default;

  /// Should call step at the start of each frame.
  void step(void);

#pragma mark - ClientState

  /// Returns the combined client state for all current client states.
  const ClientState* clientState(void) const;

  /// Sets client state for the specified client.
  void setClientState(ID clientId, const ClientState& clientState) override;

  /// Clears client state for the specified client.
  void clearClientState(ID clientId) override;

  /// Resets all state combined state and for individual clients.
  void reset(void);

#pragma mark - Virtual

  /// Adds virtual touches for the next frame. When step is called, these will
  /// replace any previous virtual touches which can update or clear them.
  void addVirtualTouchesForNextFrame(std::vector<Touch> touches);

 private:
  // Client state from each client
  folly::F14FastMap<ID, std::unique_ptr<const ClientState>> clientStates_;

  // The combined client state, created on demand, so mutable.
  mutable std::unique_ptr<const ClientState> combinedClientState_;

  // Client state that is set virtually by the evaluator.
  std::unique_ptr<ClientState> virtualClientState_;

  // Client state that is set virtually by the evaluator.
  std::unique_ptr<ClientState> nextVirtualClientState_;
};
} // namespace diamond::engine
