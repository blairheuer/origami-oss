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

#include "EngineBridge.h"

#include <diamond/DEReport/DEReport.h>
#include <folly/MapUtil.h>

namespace diamond {

class EngineBridge::PrivateKey {};

EngineBridge::EngineBridge(
    EngineBridge::PrivateKey,
    const EngineType engineType,
    folly::not_null_shared_ptr<diamond::dispatch::IQueue> engineQueue,
    folly::not_null_shared_ptr<diamond::dispatch::IQueue> callbackQueue)
    : engineQueue_(std::move(engineQueue)),
      callbackQueue_(std::move(callbackQueue)),
      engineSideChannel_(folly::make_not_null_shared<EditorServerChannel>()),
      ourSideChannel_(
          folly::make_not_null_shared<EditorClientChannel>(callbackQueue_)),
      localEngine_(
          folly::make_not_null_shared<diamond::engine::Engine>(engineType)) {
  engineSideChannel_->connect(ourSideChannel_);
  ourSideChannel_->connect(engineSideChannel_);
  localEngine_->connectToEditorChannel(engineSideChannel_);
}

void EngineBridge::_setup(EngineBridge::PrivateKey) {
  auto weakSelf = weak_from_this();
  ourSideChannel_->onReceive(
      [weakSelf](
          const std::shared_ptr<const WireTransactionResponse>& response) {
        if (auto strongSelf = weakSelf.lock()) {
          strongSelf->processResponse(response);
        }
      });
}

std::shared_ptr<EngineBridge> EngineBridge::create(
    const EngineType engineType,
    folly::not_null_shared_ptr<diamond::dispatch::IQueue> engineQueue,
    folly::not_null_shared_ptr<diamond::dispatch::IQueue> callbackQueue) {
  auto pk = EngineBridge::PrivateKey();
  auto bridge = std::make_shared<EngineBridge>(
      pk, engineType, std::move(engineQueue), std::move(callbackQueue));

  // Finish the initialization by registering the 'onReceive' callback.
  bridge->_setup(pk);
  return bridge;
}

EngineBridge::~EngineBridge() {
  // We don't want to hang around waiting for a response so just clear our
  // callback map so we can clean up properly
  requestIDToCallback_.clear();
  ourSideChannel_->disconnect();
  engineSideChannel_->disconnect();
}

void EngineBridge::processRequest(
    engine::WireEditorRequest&& request,
    wireEditorCompletion completion) {
  request.requestId = DIdentifierCreate();
  auto weakSelf = weak_from_this();

  engineQueue_->async([completion = std::move(completion),
                       weakSelf,
                       request = std::move(request)] {
    if (auto strongSelf = weakSelf.lock()) {
      strongSelf->_processRequest(request, std::move(completion));
    }
  });
}

void EngineBridge::processRequests(
    std::vector<engine::WireEditorRequest> requests,
    wireEditorCompletion completion) {
  for (auto& request : requests) {
    request.requestId = DIdentifierCreate();
  }

  auto weakSelf = weak_from_this();

  engineQueue_->async([weakSelf,
                       reqs = std::move(requests),
                       completion = std::move(completion)] {
    if (auto strongSelf = weakSelf.lock()) {
      strongSelf->_processRequests(std::move(reqs), std::move(completion));
    }
  });
}

void EngineBridge::beginTransaction(void) {
  auto weakSelf = weak_from_this();
  engineQueue_->async([weakSelf] {
    if (auto strongSelf = weakSelf.lock()) {
      strongSelf->_beginTransaction();
    }
  });
}

void EngineBridge::commitTransactionWithCompletion(
    std::function<void(void)> completion) {
  auto weakSelf = weak_from_this();
  engineQueue_->async([weakSelf, completion = std::move(completion)] {
    if (auto strongSelf = weakSelf.lock()) {
      strongSelf->_commitTransactionWithCompletion(std::move(completion));
    }
  });
}

std::shared_ptr<engine::IRendererBridge> EngineBridge::rendererBridge(
    const engine::ID evaluatorID) const {
  return localEngine_->rendererBridgeForEvaluatorID(evaluatorID);
}

const std::shared_ptr<engine::Engine>& EngineBridge::engineForDebugPurposesOnly(
    void) const {
  return localEngine_;
}

#pragma mark - Private methods.

void EngineBridge::_processRequest(
    const engine::WireEditorRequest& request,
    wireEditorCompletion completion) {
#if DEBUG
  DEReportMustFixIfNot(
      engineQueue_->isRunningOnThisQueue(),
      "This should be running on engineQueue");
#endif
  if (completion) {
    auto weakSelf = weak_from_this();
    callbackQueue_->async([weakSelf,
                           completion = std::move(completion),
                           requestId = request.requestId] {
      if (auto strongSelf = weakSelf.lock()) {
        strongSelf->setCallbackForRequestId(std::move(completion), requestId);
      }
    });
  }

  if (pendingTransactionID_ == DIdentifierInvalid) {
    _beginTransaction();
    pendingTransactionRequests_.push_back(request);
    _commitTransactionWithCompletion(nullptr);
  } else {
    pendingTransactionRequests_.push_back(request);
  }
}

void EngineBridge::_processRequests(
    std::vector<engine::WireEditorRequest> requests,
    wireEditorCompletion completion) {
#if DEBUG
  DEReportMustFixIfNot(
      engineQueue_->isRunningOnThisQueue(),
      "This should be running on engineQueue");
#endif
  bool needsCommit = false;
  if (pendingTransactionID_ == DIdentifierInvalid) {
    _beginTransaction();
    needsCommit = true;
  }

  if (completion) {
    auto weakSelf = weak_from_this();
    callbackQueue_->async(
        [weakSelf, requests, completion = std::move(completion)] {
          for (auto& request : requests) {
            if (auto strongSelf = weakSelf.lock()) {
              strongSelf->setCallbackForRequestId(
                  completion, request.requestId);
            }
          }
        });
  }

  for (auto& request : requests) {
    pendingTransactionRequests_.push_back(request);
  }

  if (needsCommit) {
    _commitTransactionWithCompletion(nullptr);
  }
}

void EngineBridge::setCallbackForRequestId(
    wireEditorCompletion callback,
    const engine::WireRequestID requestId) {
#if DEBUG
  DEReportMustFixIfNot(
      callbackQueue_->isRunningOnThisQueue(),
      "This should be running on callbackQueue");
#endif
  if (!callback) {
    requestIDToCallback_.erase(requestId);
  } else {
    requestIDToCallback_[requestId] = callback;
  }
}

wireEditorCompletion EngineBridge::callbackForRequestId(
    const engine::WireRequestID requestId) {
#if DEBUG
  DEReportMustFixIfNot(
      callbackQueue_->isRunningOnThisQueue(),
      "This should be running on callbackQueue");
#endif
  return folly::get_default(requestIDToCallback_, requestId, nullptr);
}

void EngineBridge::_beginTransaction(void) {
#if DEBUG
  DEReportMustFixIfNot(
      engineQueue_->isRunningOnThisQueue(),
      "This should be running on engineQueue");
#endif
  pendingTransactionID_ = DIdentifierCreate();
}

void EngineBridge::_commitTransactionWithCompletion(
    std::function<void(void)> completion) {
#if DEBUG
  DEReportMustFixIfNot(
      engineQueue_->isRunningOnThisQueue(),
      "This should be running on engineQueue");
#endif

  if (pendingTransactionID_ == DIdentifierInvalid) {
    DEReportMustFix(
        "Tried to commit a transaction but there was no pending transaction");
    _beginTransaction();
  }

  auto weakSelf = weak_from_this();
  if (completion) {
    callbackQueue_->async([weakSelf,
                           completion = std::move(completion),
                           transactionId = pendingTransactionID_] {
      if (auto strongSelf = weakSelf.lock()) {
        strongSelf->setCallbackForRequestId(
            [completion = std::move(completion)](
                const engine::WireEditorResponse&) { completion(); },
            transactionId);
      }
    });
  }

  auto transactionRequest =
      std::make_shared<const WireTransactionRequest>(WireTransactionRequest(
          {.transactionId = pendingTransactionID_,
           .requests = std::move(pendingTransactionRequests_)}));

  ourSideChannel_->send(transactionRequest);

  pendingTransactionID_ = DIdentifierInvalid;
  pendingTransactionRequests_.clear();
}

void EngineBridge::processResponse(
    const std::shared_ptr<const WireTransactionResponse>& transactionResponse) {
#if DEBUG
  DEReportMustFixIfNot(
      callbackQueue_->isRunningOnThisQueue(),
      "This should be running on callbackQueue");
#endif

  for (const engine::WireEditorResponse& response :
       transactionResponse->responses) {
    auto callback = callbackForRequestId(response.requestId);
    if (callback) {
      callback(response);
    }
    setCallbackForRequestId(nullptr, response.requestId);
  }

  auto callback = callbackForRequestId(transactionResponse->transactionId);
  if (callback) {
    callback({});
  }

  setCallbackForRequestId(nullptr, transactionResponse->transactionId);
}

} // namespace diamond
