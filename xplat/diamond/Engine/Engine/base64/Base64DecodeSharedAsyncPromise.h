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
class Resource;
class SharedAsyncPromiseKey;
struct ResourceFile;

/**
 Base64DecodeSharedAsyncPromise takes a base64 string and decodes it into value.
 */
class Base64DecodeSharedAsyncPromise final
    : public SharedAsyncPromise,
      public std::enable_shared_from_this<Base64DecodeSharedAsyncPromise> {
 public:
  Base64DecodeSharedAsyncPromise(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      Type type,
      std::string base64String);
  ~Base64DecodeSharedAsyncPromise() override = default;

  /// Returns the value result from decoding.
  const Value& decodedValue(void) const;

  /// Returns the value result from decoding.
  const std::shared_ptr<Resource>& decodedResource(void) const;

#pragma mark - SharedAsyncPromise
  void initialize(void) override;

 private:
  /// Called async to decode and resolve the promise.
  folly::coro::Task<void> asyncDecode(void);

  /// The type of patch for which this decoding request was made.
  const Type type_;
  /// The base64 string to be decoded.
  const std::string base64String_;

  /// The decoded resource file, if any.
  std::shared_ptr<Resource> decodedResource_;
  /// The decoded value if not an image.
  Value decodedValue_;
};
} // namespace diamond::engine
