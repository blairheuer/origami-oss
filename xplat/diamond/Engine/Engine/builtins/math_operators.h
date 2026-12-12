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

#include <diamond/foundation/array.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
// Type to map an operator to replaceable prototypes.
enum class OperatorReplaceableType {
  None,
  Math,
  Compare,
  Logic,
};

/// Returns the prototypes that are replaceable for the given type.
const Array<std::string>& operatorReplaceables(
    const OperatorReplaceableType replaceableType);

struct eq_op final {
  // supports = All
  template <enum Type T, Subtype S = 0>
  using supports = is_any_type<T, S>;
  template <class InputType>
  using result_type = Bool;

  template <class InputType>
  Bool operator()(const InputType& a, const InputType& b) {
    return a == b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Compare;
};

struct gt_op final {
  template <enum Type T, Subtype S = 0>
  using supports = is_ifb<T, S>;
  template <class InputType>
  using result_type = Bool;

  template <class InputType>
  Bool operator()(const InputType& a, const InputType& b) {
    return a > b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Compare;
};

struct lt_op final {
  template <enum Type T, Subtype S = 0>
  using supports = is_ifb<T, S>;
  template <class InputType>
  using result_type = Bool;

  template <class InputType>
  Bool operator()(const InputType& a, const InputType& b) {
    return a < b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Compare;
};

struct gteq_op final {
  template <enum Type T, Subtype S = 0>
  using supports = is_ifb<T, S>;
  template <class InputType>
  using result_type = Bool;

  template <class InputType>
  Bool operator()(const InputType& a, const InputType& b) {
    return a >= b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Compare;
};

struct lteq_op final {
  template <enum Type T, Subtype S = 0>
  using supports = is_ifb<T, S>;
  template <class InputType>
  using result_type = Bool;

  template <class InputType>
  Bool operator()(const InputType& a, const InputType& b) {
    return a <= b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Compare;
};

struct plus_op final {
  // supports = is_addable
  template <enum Type T, Subtype S = 0>
  using supports = is_addable<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a, const InputType& b) {
    return a + b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct minus_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a, const InputType& b) {
    return a - b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct mult_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a, const InputType& b) {
    return a * b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct div_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a, const InputType& b) {
    return a / b;
  };

  Integer operator()(const Integer a, const Integer b) {
    return b != 0 ? a / b : 0;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct min_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  InputType operator()(const InputType& a, const InputType& b) {
    return min(a, b);
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct max_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  InputType operator()(const InputType& a, const InputType& b) {
    return max(a, b);
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct mod_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  InputType operator()(const InputType& a, const InputType& b) {
    return mod(a, b);
  };

  Integer operator()(const Integer a, const Integer b) {
    return b != 0 ? a % b : 0;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct or_op final {
  // supports = Bool
  template <enum Type T, Subtype S = 0>
  using supports = is_b<T, S>;
  template <class InputType>
  using result_type = Bool;

  Bool operator()(const Bool a, const Bool b) {
    return a || b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Logic;
};

struct and_op final {
  // supports = Bool
  template <enum Type T, Subtype S = 0>
  using supports = is_b<T, S>;
  template <class InputType>
  using result_type = Bool;

  Bool operator()(const Bool& a, const Bool& b) {
    return a && b;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Logic;
};

struct not_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_b<T, S>;
  template <class InputType>
  using result_type = Bool;

  Bool operator()(const Bool a) {
    return !a;
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::None;
};

struct length_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = Float;

  template <class InputType>
  Float operator()(const InputType& a) const {
    return length(a);
  };
};

struct pow_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a, const InputType& b) {
    return pow(a, b);
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::Math;
};

struct sqrt_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a) {
    return sqrt(a);
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::None;
};

struct abs_op final {
  // supports = is_ifv
  template <enum Type T, Subtype S = 0>
  using supports = is_ifv<T, S>;
  template <class InputType>
  using result_type = InputType;

  template <class InputType>
  result_type<InputType> operator()(const InputType& a) {
    return abs(a);
  };

  OperatorReplaceableType replaceableType = OperatorReplaceableType::None;
};
} // namespace diamond::engine
