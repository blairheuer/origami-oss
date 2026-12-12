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

#include <atomic>
#include <memory>
#include <mutex>
#include <unordered_set>

#include <diamond/foundation/IBase64Provider.h>

namespace diamond::engine {

/// Concrete implementation of IBase64Provider that performs base64
/// encode/decode on a background thread using folly's global CPU executor.
/// Uses folly/base64.h, like Base64EncodeSharedAsyncPromise /
/// Base64DecodeSharedAsyncPromise.
class Base64Provider final : public IBase64Provider {
 public:
  ID encode(const std::vector<uint8_t>& data, Base64Callback callback) override;

  ID decode(
      const std::string& base64String,
      const std::string& targetType,
      Base64Callback callback) override;

  void cancelRequest(ID requestId) override;

 private:
  std::atomic<ID> nextId_{1};

  /// Track cancelled request IDs so background tasks can check before
  /// invoking callbacks.
  std::unordered_set<ID> cancelledIds_;
  std::mutex cancelMutex_;
};

} // namespace diamond::engine
