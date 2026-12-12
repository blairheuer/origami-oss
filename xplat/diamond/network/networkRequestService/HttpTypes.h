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

#include <algorithm>
#include <cctype>
#include <chrono>
#include <cstdint>
#include <memory>
#include <optional>
#include <string>
#include <utility>
#include <vector>

#include <folly/io/IOBuf.h>

/// Minimal HTTP request/response types shared by NetworkRequestManager and the
/// platform NetworkRequestService implementations.
namespace diamond::network {

using HttpHeaderVec = std::vector<std::pair<std::string, std::string>>;

class HttpRequest final {
public:
  HttpRequest(std::string method, std::string url)
    : method_(std::move(method))
    , url_(std::move(url))
  {
  }

  [[nodiscard]] const std::string &method() const
  {
    return method_;
  }

  [[nodiscard]] const std::string &url() const
  {
    return url_;
  }

  [[nodiscard]] const HttpHeaderVec &headers() const
  {
    return headers_;
  }

  /// Sets a header, replacing an existing one with the same name.
  void setHeader(const std::string &name, const std::string &value)
  {
    for (auto &header : headers_) {
      if (header.first == name) {
        header.second = value;
        return;
      }
    }
    headers_.emplace_back(name, value);
  }

  void setConnectionTimeout(std::chrono::milliseconds timeout)
  {
    connectionTimeout_ = timeout;
  }

  void setIdleTimeout(std::chrono::milliseconds timeout)
  {
    idleTimeout_ = timeout;
  }

  void setRequestTimeout(std::chrono::milliseconds timeout)
  {
    requestTimeout_ = timeout;
  }

  [[nodiscard]] std::optional<std::chrono::milliseconds> connectionTimeout() const
  {
    return connectionTimeout_;
  }

  [[nodiscard]] std::optional<std::chrono::milliseconds> idleTimeout() const
  {
    return idleTimeout_;
  }

  [[nodiscard]] std::optional<std::chrono::milliseconds> requestTimeout() const
  {
    return requestTimeout_;
  }

private:
  std::string method_;
  std::string url_;
  HttpHeaderVec headers_;
  std::optional<std::chrono::milliseconds> connectionTimeout_;
  std::optional<std::chrono::milliseconds> idleTimeout_;
  std::optional<std::chrono::milliseconds> requestTimeout_;
};

class HttpResponse final {
public:
  explicit HttpResponse(uint16_t code = 0, HttpHeaderVec headers = {})
    : code_(code)
    , headers_(std::move(headers))
  {
  }

  [[nodiscard]] uint16_t code() const
  {
    return code_;
  }

  [[nodiscard]] const HttpHeaderVec &headers() const
  {
    return headers_;
  }

  /// Value of the first header with this name (case-insensitive).
  [[nodiscard]] std::optional<std::string> findHeader(const std::string &name) const
  {
    for (const auto &[key, value] : headers_) {
      if (key.size() == name.size() && std::equal(key.begin(), key.end(), name.begin(), [](char a, char b) {
            return std::tolower(static_cast<unsigned char>(a)) == std::tolower(static_cast<unsigned char>(b));
          })) {
        return value;
      }
    }
    return std::nullopt;
  }

private:
  uint16_t code_;
  HttpHeaderVec headers_;
};

enum class HttpErrorCode : uint8_t {
  None,
  TransientError,
  Cancelled,
};

class HttpError final {
public:
  HttpError(HttpErrorCode errorCode, std::string domain, long code, std::string description)
    : errorCode_(errorCode)
    , domain_(std::move(domain))
    , code_(code)
    , description_(std::move(description))
  {
  }

  [[nodiscard]] HttpErrorCode errorCode() const
  {
    return errorCode_;
  }

  [[nodiscard]] const std::string &domain() const
  {
    return domain_;
  }

  [[nodiscard]] long code() const
  {
    return code_;
  }

  [[nodiscard]] const std::string &description() const
  {
    return description_;
  }

private:
  HttpErrorCode errorCode_;
  std::string domain_;
  long code_;
  std::string description_;
};

/// Passed to completion callbacks; carries no data today.
class HttpSummary final {
public:
  explicit HttpSummary(const HttpRequest & /*request*/) { }
};

class HttpBuffer final {
public:
  explicit HttpBuffer(std::string bytes)
    : bytes_(std::move(bytes))
  {
  }

  [[nodiscard]] const uint8_t *data() const
  {
    return reinterpret_cast<const uint8_t *>(bytes_.data());
  }

  [[nodiscard]] size_t size() const
  {
    return bytes_.size();
  }

private:
  std::string bytes_;
};

enum class HttpBodyStreamState : uint8_t {
  Streaming,
  Closed,
};

class HttpBodyStream {
public:
  virtual ~HttpBodyStream() = default;
  virtual HttpBodyStreamState writeBytes(const std::shared_ptr<const HttpBuffer> &bytes) = 0;
  virtual HttpBodyStreamState transferBytes(std::unique_ptr<const HttpBuffer> bytes) = 0;
  virtual void writeEOM() = 0;
  virtual void reportError(const HttpError &error) = 0;
  virtual void reportBodyLength(uint64_t bodyLength) = 0;
};

/// An in-memory request body, written to the stream synchronously.
class HttpBodyProvider final {
public:
  explicit HttpBodyProvider(std::string bytes)
    : bytes_(std::move(bytes))
  {
  }

  static std::unique_ptr<HttpBodyProvider> fromString(std::string bytes)
  {
    return std::make_unique<HttpBodyProvider>(std::move(bytes));
  }

  static std::unique_ptr<HttpBodyProvider> fromIOBuf(const std::unique_ptr<folly::IOBuf> &buffer)
  {
    std::string bytes;
    if (buffer != nullptr) {
      for (const auto range : *buffer) {
        bytes.append(reinterpret_cast<const char *>(range.data()), range.size());
      }
    }
    return fromString(std::move(bytes));
  }

  void beginStream(const std::shared_ptr<HttpBodyStream> &stream) const
  {
    stream->reportBodyLength(bytes_.size());
    if (!bytes_.empty()) {
      stream->writeBytes(std::make_shared<const HttpBuffer>(bytes_));
    }
    stream->writeEOM();
  }

private:
  std::string bytes_;
};

class HttpCallbacks {
public:
  virtual ~HttpCallbacks() = default;
  virtual void onStarted(const HttpRequest &sentRequest) = 0;
  virtual void onUploadProgress(int64_t progress, int64_t size) = 0;
  virtual void onResponse(HttpResponse &&response) = 0;
  virtual void onBody(std::unique_ptr<folly::IOBuf> body) = 0;
  virtual void onEOM(HttpSummary &&summary) = 0;
  virtual void onError(const HttpError &error, HttpSummary &&summary) = 0;
  virtual void onWillRetry(const HttpError &error, HttpSummary &&summary) = 0;
};

class HttpRequestToken {
public:
  virtual ~HttpRequestToken() = default;
  virtual void cancel() = 0;
};

} // namespace diamond::network
