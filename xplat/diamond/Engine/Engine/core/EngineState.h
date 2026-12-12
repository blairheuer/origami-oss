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

#include <mutex>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "../builtins/PatchState.h"

namespace diamond::js {
class JSIRuntime;
}

namespace diamond::engine {
class SharedAsyncPromiseStore;

/// Contains shared state for the Engine that is shared between all Evaluators.
class EngineState final {
 public:
  EngineState();
  ~EngineState();

  void addArtboard(const PatchID artboardID);
  void removeArtboard(const PatchID artboardID);

  [[nodiscard]] const folly::F14FastSet<PatchID>& artboardIDs(void) const;

  /// Returns the Javascript Runtime to use for all Javascript patches.
  js::JSIRuntime* javascriptRuntime(void) const;

  /// Resets evaluation state.
  void reset(void);

  /// Adds a log message to the console.
  void addConsoleLogMessage(WireConsoleMessage message);

  /// Returns (and consumes) the outstanding console log messages.
  std::vector<WireConsoleMessage> getConsoleLogMessages(void);

  /// Returns the shared async promise store for the engine.
  SharedAsyncPromiseStore* sharedAsyncPromiseStore(void) const;

  /// Records the captured resource identifer for the recorder/capture request.
  void addCapturedResource(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum,
      const ID resourceID);

  /// Returns the captured resource identifier for the recorder/capture request,
  /// if any.
  ID capturedResource(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum) const;

 private:
  folly::F14FastSet<PatchID> artboardIDs_;
  std::vector<WireConsoleMessage> consoleLogMessages_;

  /// The shared Javascript runtime for all Javascript patches.
  std::unique_ptr<js::JSIRuntime> jsRuntime_;

  /// The shared async promise store for the engine.
  std::shared_ptr<SharedAsyncPromiseStore> sharedAsyncPromiseStore_;

  /// Stores a map of recorders to capture requests to captured resources.
  folly::F14FastMap<PatchIndexPath, folly::F14FastMap<uint16_t, ID>>
      capturedResources_;
};
} // namespace diamond::engine
