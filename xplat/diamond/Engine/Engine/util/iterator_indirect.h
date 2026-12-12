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

#include <iterator>

namespace diamond {
template <typename T>
class IteratorIndirection final {
 public:
  explicit IteratorIndirection(const T& a)
      : begin_(a.cbegin()), end_(a.cend()), size_(a.size()) {};
  typename T::const_iterator begin() const {
    return begin_;
  };
  typename T::const_iterator end() const {
    return end_;
  };
  size_t size() {
    return size_;
  };

 private:
  const typename T::const_iterator begin_;
  const typename T::const_iterator end_;
  size_t size_;
};
} // namespace diamond
