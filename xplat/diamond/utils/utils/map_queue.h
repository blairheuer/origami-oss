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

#include <unordered_map>
#include <vector>

namespace diamond {
/**
 This class is intended to work for 'collecting' values per key.
 For example:

 map_queue<string, int> m;
 m.push("tens", 10);
 m.push("tens", 20);
 m.push("hundreds", 200);
 m.push("tens", 30);
 m.push("hundreds", 100);

 would have something like:

 {
  "tens" : [10, 20, 30],
  "hundreds": [200, 100]
 }
 */
template <typename KeyType, typename ValueType>
class map_queue {
 private:
  using MapVector = std::unordered_map<KeyType, std::vector<ValueType>>;
  MapVector map_;

 public:
  using iterator = typename MapVector::iterator;
  using const_iterator = typename MapVector::const_iterator;

  /// 'enqueues' a new element with the corresponding key.
  void push(const KeyType& key, const ValueType& val) {
    auto vec = &map_[key];
    vec->push_back(val);
  }

  iterator begin() {
    return map_.begin();
  }

  iterator end() {
    return map_.end();
  }

  const_iterator cbegin() {
    return map_.cbegin();
  }

  const_iterator cend() {
    return map_.cend();
  }

  [[nodiscard]] bool empty() const {
    return map_.empty();
  }

  size_t size() const {
    return map_.size();
  }

  iterator find(const KeyType& key) {
    return map_.find(key);
  }

  const_iterator find(const KeyType& key) const {
    return map_.find(key);
  }
};
} // namespace diamond
