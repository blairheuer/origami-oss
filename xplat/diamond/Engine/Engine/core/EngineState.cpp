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

#include "EngineState.h"

#include <diamond/foundation/wire_renderer_generated.h>
#include <diamond/jscore/jsi_runtime.h>
#include <folly/MapUtil.h>
#include "../builtins/prototype.h"
#include "../promise/SharedAsyncPromiseStore.h"

namespace diamond::engine {
EngineState::EngineState()
    : jsRuntime_(std::make_unique<js::JSIRuntime>()),
      sharedAsyncPromiseStore_(std::make_shared<SharedAsyncPromiseStore>()) {}

// Note: This has to be here to have access to JavascriptPatch for destroying
// unique_ptr.
EngineState::~EngineState() = default;

void EngineState::addArtboard(const PatchID artboardID) {
  artboardIDs_.insert(artboardID);
}

void EngineState::removeArtboard(const PatchID artboardID) {
  artboardIDs_.erase(artboardID);
}

const folly::F14FastSet<PatchID>& EngineState::artboardIDs(void) const {
  return artboardIDs_;
}

js::JSIRuntime* EngineState::javascriptRuntime(void) const {
  return jsRuntime_.get();
}

void EngineState::reset(void) {
  // Only reset state related to evaluation.
  capturedResources_.clear();
  jsRuntime_ = std::make_unique<js::JSIRuntime>();
  sharedAsyncPromiseStore_ = std::make_shared<SharedAsyncPromiseStore>();
}

void EngineState::addConsoleLogMessage(WireConsoleMessage message) {
  consoleLogMessages_.emplace_back(std::move(message));
}

std::vector<WireConsoleMessage> EngineState::getConsoleLogMessages(void) {
  std::vector<WireConsoleMessage> newConsoleLogMessages;
  std::swap(newConsoleLogMessages, consoleLogMessages_);
  return newConsoleLogMessages;
}

SharedAsyncPromiseStore* EngineState::sharedAsyncPromiseStore(void) const {
  return sharedAsyncPromiseStore_.get();
}

void EngineState::addCapturedResource(
    const PatchIndexPath& recorderPath,
    const uint16_t captureRequestNum,
    const ID resourceID) {
  capturedResources_[recorderPath][captureRequestNum] = resourceID;
}

ID EngineState::capturedResource(
    const PatchIndexPath& recorderPath,
    const uint16_t captureRequestNum) const {
  return folly::get_default(
      capturedResources_, recorderPath, captureRequestNum, IDInvalid);
}
} // namespace diamond::engine
