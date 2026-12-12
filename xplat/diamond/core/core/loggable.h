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

#include <concepts>
#include <iostream>
#include <string>
#include <type_traits>

#include <diamond/core/didentifier.h>

namespace diamond {
/// Classes that conform to this class need to implement a method:`to_string`
/// to make it easier to log information about the object
///
/// This class also sets an identifier on your object that makes it easier to
/// identify while debugging. only on Debug builds, so don't use it for other
/// purposes like hashing.
class loggable {
 public:
  friend std::ostream& operator<<(std::ostream& os, const loggable& o);
  /// Needs to be overridden by the derived classes to return their description.
  virtual std::string to_string() const = 0;
  virtual DIdentifier identifier() const {
    return identifier_;
  }

  virtual ~loggable() = default;

 protected:
  virtual std::string logHeader() const {
    return std::string(typeid(*this).name()) + "(" +
        std::to_string(identifier()).substr(0, 5) + "…) ";
  }

 private:
  DIdentifier identifier_{
#if DEBUG
      DIdentifierCreate()
#else
      DIdentifierInvalid
#endif
  };
};
} // end namespace diamond

#pragma mark - Helper methods

template <typename T>
concept ostreamConcept = requires(std::ostream& os, const T& v) { os << v; };

template <typename T>
concept loggableConcept =
    std::is_base_of<diamond::loggable, std::decay_t<T>>::value ||
    std::is_arithmetic<std::decay_t<T>>::value ||
    std::convertible_to<T, std::string> || ostreamConcept<T>;

template <typename VecType>
concept vecLoggableConcept = requires(VecType& v) {
  { *v.begin() } -> loggableConcept<>;
  v.empty();
};

template <typename VecType>
  requires vecLoggableConcept<VecType> &&
    (!std::convertible_to<VecType, std::string>)
inline std::ostream& operator<<(std::ostream& os, const VecType& v) {
  if (v.empty()) {
    os << "[]\n";
    return os;
  }
  os << "[\n";
  for (auto it = v.begin(); it != v.end(); ++it) {
    os << "\t" << *it << ",\n";
  }
  os << "]\n";
  return os;
}

template <typename MapType>
concept mapLoggableConcept = requires(MapType& v) {
  { v.begin()->first } -> loggableConcept<>;
  { v.begin()->second } -> loggableConcept<>;
  v.empty();
};

template <typename MapType>
  requires mapLoggableConcept<MapType>
inline std::ostream& operator<<(std::ostream& os, const MapType& v) {
  if (v.empty()) {
    os << "{}\n";
    return os;
  }
  os << "{\n";
  for (auto it = v.begin(); it != v.end(); ++it) {
    os << "\t" << it->first << ":" << it->second << ",\n";
  }
  os << "}\n";
  return os;
}
