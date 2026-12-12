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
#include <vector>

#include <Engine/core/engine.h>
#include <Engine/core/type.h>
#include <EngineAPI/basic_message_channel.h>
#include <EngineAPI/renderer_bridge.h>
#include <diamond/core/didentifier.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <folly/container/F14Map.h>
#include <folly/memory/not_null.h>

namespace diamond {

using wireEditorCompletion =
    std::function<void(const engine::WireEditorResponse& response)>;

using wireDeserializeCompletion =
    std::function<void(const engine::WireDeserializeResponse& response)>;

/// This class handles the communication to the engine, this one is also
/// responsible for creating and owning the engine.
class EngineBridge : public std::enable_shared_from_this<EngineBridge> {
  // This is a mechanism that we use to avoid callers using the standard
  // constructor for this class. We want to force the callers to use our static
  // method for two reasons:
  // 1) The initialization requires 2 steps,
  // unfortunately one cannot be done alone in the constructor, this would
  // guarantee that the object returned is completely initialized avoiding
  // runtime bugs that are hard to understand.
  // 2) The correct use of this object
  // is to create a shared_ptr. Using a unique_ptr would cause things to not
  // work because weak ptrs cannot be used with unique_ptr the problem is that
  // the callers should not know about this implementation detail, so the only
  // alternative that C++ gives us is this.
  class PrivateKey;

 public:
  static std::shared_ptr<EngineBridge> create(
      const EngineType engineType,
      folly::not_null_shared_ptr<diamond::dispatch::IQueue> engineQueue,
      folly::not_null_shared_ptr<diamond::dispatch::IQueue> callbackQueue);

  explicit EngineBridge(
      PrivateKey,
      const EngineType engineType,
      folly::not_null_shared_ptr<diamond::dispatch::IQueue> engineQueue,
      folly::not_null_shared_ptr<diamond::dispatch::IQueue> callbackQueue);

  ~EngineBridge();

  /// HACK: This method needs to be called after the constructor to initialize
  /// correctly this object. The problem is that this cannot be called in the
  /// constructor because it uses a weak ptr to self, which is disallowed inside
  /// the constructor.
  /// You do not need to call this yourself. The static initializer takes care
  /// of that.
  void _setup(PrivateKey);

  /// Enqueues a request to the engine. The request answer will come back on the
  /// completion lambda called from the callbackQueue.
  void processRequest(
      engine::WireEditorRequest&& request,
      wireEditorCompletion completion);

  /// Enqueues a list of requests. The response will come back on the
  /// completion lambda called from the callbackQueue.
  void processRequests(
      std::vector<engine::WireEditorRequest> requests,
      wireEditorCompletion completion);

  void beginTransaction(void);

  void commitTransactionWithCompletion(std::function<void(void)> completion);

  /// Returns the renderer bridge that corresponds to the evaluatorID or the
  /// default if none is specified.
  std::shared_ptr<engine::IRendererBridge> rendererBridge(
      const engine::ID evaluatorID = DefaultEvaluatorID) const;

  /// WARNING: We expose this property for the DebugConsole and tests, but other
  /// than that this should not be called.
  const std::shared_ptr<engine::Engine>& engineForDebugPurposesOnly(void) const;

 private:
  folly::not_null_shared_ptr<diamond::dispatch::IQueue> engineQueue_;
  folly::not_null_shared_ptr<diamond::dispatch::IQueue> callbackQueue_;

  ///// BEGIN ENGINE THREAD STATE /////
  // Once initialized the following vars can only be talked to on engineQueue

  folly::not_null_shared_ptr<EditorServerChannel> engineSideChannel_;
  folly::not_null_shared_ptr<EditorClientChannel> ourSideChannel_;

  folly::not_null_shared_ptr<engine::Engine> localEngine_;

  DIdentifier pendingTransactionID_{DIdentifierInvalid};
  std::vector<engine::WireEditorRequest> pendingTransactionRequests_;
  folly::F14FastMap<engine::WireRequestID, wireEditorCompletion>
      requestIDToCallback_;

  ///// END ENGINE THREAD STATE /////

#pragma mark - Private methods

  void _processRequest(
      const engine::WireEditorRequest& request,
      wireEditorCompletion completion);

  void _processRequests(
      std::vector<engine::WireEditorRequest> requests,
      wireEditorCompletion completion);

  void setCallbackForRequestId(
      wireEditorCompletion callback,
      const engine::WireRequestID requestId);

  wireEditorCompletion callbackForRequestId(
      const engine::WireRequestID requestId);

  void _beginTransaction(void);

  void _commitTransactionWithCompletion(std::function<void(void)> completion);

  void processResponse(
      const std::shared_ptr<const WireTransactionResponse>&
          transactionResponse);
};

} // namespace diamond
