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

#include "EvalClientState.h"

#include <diamond/foundation/client_state.h>
#include <diamond/foundation/device_orientation_generated.h>

namespace diamond::engine {
const ClientState* EvalClientState::clientState(void) const {
  // Build on demand, if it does not exist.
  if (combinedClientState_ == nullptr) {
    std::unique_ptr<ClientState> computedCombinedClientState = nullptr;
    // Combine any client state
    for (const auto& pair : clientStates_) {
      if (computedCombinedClientState == nullptr) {
        // This is the first client state, so just copy it.
        computedCombinedClientState =
            std::make_unique<ClientState>(*(pair.second));
      } else {
        // This is another client state, so combine with previous ones.
        computedCombinedClientState->addOtherClientState(*(pair.second));
      }
    }
    // Add or use virtual client state, if any.
    if (virtualClientState_ != nullptr) {
      if (computedCombinedClientState == nullptr) {
        computedCombinedClientState =
            std::make_unique<ClientState>(*virtualClientState_);
      } else {
        computedCombinedClientState->addOtherClientState(*virtualClientState_);
      }
    }
    // If we have no client states, then create empty one.
    if (computedCombinedClientState == nullptr) {
      computedCombinedClientState = std::make_unique<ClientState>();
    }
    combinedClientState_ = std::move(computedCombinedClientState);
  }
  return combinedClientState_.get();
}

void EvalClientState::setClientState(
    ID clientId,
    const ClientState& clientState) {
  auto updatedClientState = std::make_unique<ClientState>(clientState);
  if (const auto previous = clientStates_.find(clientId);
      previous != clientStates_.end()) {
    updatedClientState->mapViewOutputs = previous->second->mapViewOutputs;
    for (const auto& [path, output] : clientState.mapViewOutputs) {
      updatedClientState->mapViewOutputs.insert_or_assign(path, output);
    }
  }
  clientStates_[clientId] = std::move(updatedClientState);
  combinedClientState_ = nullptr; // Reset combined, so it will regenerate
}

void EvalClientState::clearClientState(ID clientId) {
  clientStates_.erase(clientId);
  combinedClientState_ = nullptr; // Reset combined, so it will regenerate
}

void EvalClientState::reset(void) {
  clientStates_.clear();
  // Reset combined to keep any persistent data.
  combinedClientState_ = clientState()->newKeepingPersistentData();
}

#pragma mark - Virtual

void EvalClientState::step(void) {
  if (nextVirtualClientState_ == nullptr && virtualClientState_ == nullptr) {
    return;
  }

  virtualClientState_ = std::move(nextVirtualClientState_);
  nextVirtualClientState_ = nullptr;

  // Make sure we regenerate the combined client state.
  combinedClientState_ = nullptr;
}

void EvalClientState::addVirtualTouchesForNextFrame(
    std::vector<Touch> touches) {
  if (nextVirtualClientState_ == nullptr) {
    nextVirtualClientState_ = std::make_unique<ClientState>();
  }

  // Move touches into virtual client state vector. Note that multiple patches
  // can add touches to the next frame.
  auto& clientTouches = nextVirtualClientState_->touches;
  clientTouches.insert(
      clientTouches.end(),
      std::make_move_iterator(touches.begin()),
      std::make_move_iterator(touches.end()));
}
} // namespace diamond::engine
