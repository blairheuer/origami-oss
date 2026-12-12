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

#include <iosfwd>
#include <vector>

#include <diamond/foundation/defs.h>

namespace diamond::engine {
// Immutable array type
template <typename T>
struct Array {
  using value_type = T;
  using Storage = std::vector<T>;
  // Should never be null
  std::shared_ptr<const Storage> internal_;

  // Make an empty array
  Array() : internal_(std::make_shared<Storage>()) {};

  // Make an array from another Array (possibly implicitly)
  Array(const Array& other) : internal_(other.internal_) {};
  Array(const Array&& other) : internal_(other.internal_) {};

  // Make an array from a raw vector by copying
  Array(const Storage& raw)
      : internal_(std::make_shared<Storage>(raw.begin(), raw.end())) {};

  // Make an array from a vector rvalue reference Array<T>( std::vector<T>{...}
  // )
  Array(Storage&& raw)
      : internal_(std::make_shared<Storage>(std::move(raw))) {};

  // Assign to us from an initializer list; ie Array<T> u = { a, b, c}
  Array& operator=(std::initializer_list<T> init) {
    internal_ = std::make_shared<Storage>(init);
    return *this;
  }

  // Assign to us from raw storage (copy data)
  Array& operator=(const Storage& raw) {
    internal_ = std::make_shared<const Storage>(raw.begin(), raw.end());
    return *this;
  }

  // Assign to us from rvalue reference (move data)
  Array& operator=(Storage&& raw) {
    internal_ = std::make_shared<Storage>(std::move(raw));
    return *this;
  }

  // Allow assigning another array to this array for non-value initialization
  // Array a = ...; Array b = a;
  Array& operator=(const Array& other) {
    // Add a reference to the other array's stored vector
    internal_ = other.internal_;
    return *this;
  };

  // Allow assigning a new rvalue array to this array
  // Array a = Array(...);
  Array& operator=(Array&& other) {
    // Add a reference to the other array's stored vector
    std::swap(internal_, other.internal_);
    return *this;
  };

  // Construct from an initializer list ie Array{ a, b, c, d }
  Array(std::initializer_list<T> init)
      : internal_(std::make_shared<Storage>(std::move(init))) {};

  // Allow a[0]
  const T& operator[](const size_t idx) const {
    return (*internal_)[idx];
  }

  const T& front(void) const {
    return internal_->front();
  }

  const T& back(void) const {
    return internal_->back();
  }

  // Allow iterators and for (T item : array) { ... }
  typename Storage::const_iterator begin() const {
    return internal_->cbegin();
  }

  typename Storage::const_iterator end() const {
    return internal_->cend();
  }

  bool empty() const {
    return internal_->empty();
  };

  size_t size() const {
    return internal_->size();
  };

  // Generally, don't use this, but if you need a raw vector for some reason,
  // this gives you a copy
  const Storage copy() const {
    return Storage(internal_->begin(), internal_->end());
  }

  // Allow Arrays to be == if their contents are equal.
  bool operator==(const Array<T>& other) const {
    // Either they are pointer equal (fast case)
    return other.internal_.get() == internal_.get()
        // Or we have to compare their values for equality
        || (*other.internal_) == (*internal_);
  }

  // Allow array.map([](T t){ ... } -> T )
  template <class Lambda>
  auto map(Lambda l) const
      -> Array<typename std::invoke_result<Lambda, const T&>::type> {
    using V = typename std::invoke_result<Lambda, T>::type;
    std::vector<V> outVec;
    // Avoid copying later when increasing size
    outVec.reserve(size());
    for (const T& t : *this) {
      outVec.push_back(l(t));
    }
    return Array<V>(std::move(outVec));
  }

  // Allow array.map([](T t){ ... } -> bool )
  template <class Lambda>
  Array<T> filter(Lambda l) const {
    std::vector<T> outVec;
    for (const T& t : *this) {
      if (l(t)) {
        outVec.push_back(t);
      }
    }
    return Array<T>(std::move(outVec));
  }
};
} // namespace diamond::engine
