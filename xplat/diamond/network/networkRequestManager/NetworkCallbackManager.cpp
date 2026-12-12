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

#include <diamond/networkRequestService/HttpTypes.h>
#include "NetworkCallbackManager.h"

#include <diamond/utils/string.h>
// To get access to FBHTTPErrorDomain and avoid redefining

using namespace diamond::network;
using namespace diamond::engine;

NetworkCallbackManager::NetworkCallbackManager(
    ID requestId,
    std::weak_ptr<INetworkCallbackDelegate> callbackDelegate,
    bool ExpectGraphQLStreamResponse)
    : requestId_(requestId),
      callbackDelegate_(std::move(callbackDelegate)),
      response_(0),
      ExpectGraphQLStreamResponse_(ExpectGraphQLStreamResponse) {}

void NetworkCallbackManager::onStarted(const HttpRequest&) {
  // not listening to this event
}

void NetworkCallbackManager::onUploadProgress(int64_t, int64_t) {
  // not listening to this event
}

void NetworkCallbackManager::onResponse(HttpResponse&& response) {
  response_ = std::move(response);
  const auto contentType = response_.findHeader("Content-Type");
  const auto transferEncoding = response_.findHeader("Transfer-Encoding");

  supportsPartialUpdates_ =
      // ndjson
      (contentType.has_value() && *contentType == "application/x-ndjson") ||
      // open AI tts
      (contentType.has_value() && *contentType == "audio/pcm" &&
       transferEncoding.has_value() && *transferEncoding == "chunked") ||
      // raw audio TTS
      (contentType.has_value() &&
       diamond::string::starts_with(*contentType, "audio/raw") &&
       transferEncoding.has_value() && *transferEncoding == "chunked") ||
      // handles graphQL @stream responses - requires
      // ExpectGraphQLStreamResponse flag to be set, since there is no way to
      // differentiate streamed from non-stream.
      (ExpectGraphQLStreamResponse_ && contentType.has_value() &&
       diamond::string::starts_with(*contentType, "text/javascript") &&
       transferEncoding.has_value() && *transferEncoding == "chunked");
}

void NetworkCallbackManager::onBody(std::unique_ptr<folly::IOBuf> ioBuf) {
  auto callbackDelegate = callbackDelegate_.lock();

  if (callbackDelegate && ioBuf && supportsPartialUpdates_) {
    // For streaming responses (graphQL @stream), we need to buffer
    // data and split on newlines because a single JSON object may be split
    // across multiple TCP chunks.
    if (!streamBuffer_) {
      streamBuffer_ = std::move(ioBuf);
    } else {
      streamBuffer_->prependChain(std::move(ioBuf));
    }

    // Coalesce the buffer to make string searching easier
    streamBuffer_->coalesce();
    const auto* data = reinterpret_cast<const char*>(streamBuffer_->data());
    const size_t length = streamBuffer_->length();

    // Find complete lines (delimited by \r\n or \n) and send them
    size_t start = 0;
    for (size_t i = 0; i < length; ++i) {
      if (data[i] == '\n') {
        // Found end of line - extract the complete JSON line
        size_t lineEnd = i;
        // Handle \r\n by excluding \r from the line
        if (lineEnd > start && data[lineEnd - 1] == '\r') {
          lineEnd--;
        }

        if (lineEnd > start) {
          // We have a non-empty line - send it
          auto lineBuf =
              folly::IOBuf::copyBuffer(data + start, lineEnd - start);
          auto r = response_;
          callbackDelegate->successHandler(
              requestId_, std::move(r), std::move(lineBuf), false);
        }
        start = i + 1;
      }
    }

    // Keep any remaining incomplete data in the buffer
    if (start < length) {
      streamBuffer_ = folly::IOBuf::copyBuffer(data + start, length - start);
    } else {
      streamBuffer_.reset();
    }
    return;
  }
  if (!ioBuf_) {
    ioBuf_ = std::move(ioBuf);
  } else {
    ioBuf_->prependChain(std::move(ioBuf));
  }
}

void NetworkCallbackManager::onEOM(HttpSummary&& summary) {
  auto callbackDelegate = callbackDelegate_.lock();
  if (!callbackDelegate) {
    return;
  }

  // For streaming responses, send any remaining buffered data
  if (supportsPartialUpdates_ && streamBuffer_ && streamBuffer_->length() > 0) {
    auto r = response_;
    callbackDelegate->successHandler(
        requestId_, std::move(r), std::move(streamBuffer_), false);
    streamBuffer_.reset();
  }

  if (!ioBuf_) {
    ioBuf_ = std::make_unique<folly::IOBuf>();
  }
  callbackDelegate->successHandler(
      requestId_, std::move(response_), std::move(ioBuf_), true);
}

void NetworkCallbackManager::onError(
    const HttpError& error,
    HttpSummary&& summary) {
  if (auto callbackDelegate = callbackDelegate_.lock()) {
    callbackDelegate->failureHandler(requestId_, error);
  }
}

void NetworkCallbackManager::onWillRetry(
    const HttpError& error,
    HttpSummary&& summary) {
  // We are retrying so throw everything we got so far away.
  response_ = HttpResponse(0);
  ioBuf_.reset();
  streamBuffer_.reset();
}
