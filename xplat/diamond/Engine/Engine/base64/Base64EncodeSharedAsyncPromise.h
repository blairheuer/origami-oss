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

#include <diamond/foundation/types_generated.h>
#include <diamond/foundation/value.h>
#include <folly/coro/Task.h>
#include "../promise/SharedAsyncPromise.h"

namespace diamond::engine {
class SharedAsyncPromiseKey;
struct ResourceFile;
struct Value;

/**
 Base64EncodeSharedAsyncPromise takes a value and encodes it into a base64
 string.
 */
class Base64EncodeSharedAsyncPromise final
    : public SharedAsyncPromise,
      public std::enable_shared_from_this<Base64EncodeSharedAsyncPromise> {
 public:
  Base64EncodeSharedAsyncPromise(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      Type type,
      Value dataToEncode,
      std::shared_ptr<ResourceFile> resourceToEncode);
  ~Base64EncodeSharedAsyncPromise() override = default;

  /// Returns the value result from encoding.
  const Value& encodedValue(void) const;

#pragma mark - SharedAsyncPromise
  void initialize(void) override;

 private:
  /// Called async to encode and resolve the promise.
  folly::coro::Task<void> asyncEncode(void);

  /// The type of patch for which this encoding request was made.
  const Type type_;
  /// The data value to be encoded, should be of the above type.
  const Value dataToEncode_;
  /// The file to be encoded, if any.
  const std::shared_ptr<ResourceFile> resourceToEncode_;
  /// Value result from encoding.
  Value encodedValue_;
};
} // namespace diamond::engine
