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

#include <cstddef>
#include <cstdint>
#include <memory>
#include <vector>

namespace diamond::media {

/// A heap buffer handed out by BufferPool.
class Buffer final {
public:
  explicit Buffer(size_t size)
    : bytes_(size)
  {
  }

  [[nodiscard]] uint8_t *getData()
  {
    return bytes_.data();
  }

  [[nodiscard]] const uint8_t *getData() const
  {
    return bytes_.data();
  }

  [[nodiscard]] size_t getSize() const
  {
    return bytes_.size();
  }

private:
  std::vector<uint8_t> bytes_;
};

/// Allocates frame buffers. Buffers are plain heap allocations; the pool
/// exists so callers share one allocation policy.
class BufferPool final {
public:
  static std::shared_ptr<BufferPool> createBufferPool();

  [[nodiscard]] std::unique_ptr<Buffer> getUniqueBuffer(size_t size) const;

  /// The pool keeps no idle buffers, so there is nothing to release.
  void drainUnclaimedBuffers() const { }
};

} // namespace diamond::media
