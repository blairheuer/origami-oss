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

#include <cassert>
#include <cstdlib>
#include <iterator>
#include <numeric>
#include <string>
#include <unordered_map>

namespace diamond::suggestions {
using permutation_type = std::vector<std::size_t>;

template <typename Iterator>
permutation_type getWeightedRandomPermutation(
    Iterator weight_begin,
    Iterator weight_end) {
  // This implementation is a faster version of the more explicit form:
  // 1. Pick one of the elements with probability proportional to its weight.
  // 2. Remove the element from the list.
  // 3. Append it to a new result array.
  // 4. Repeat until all element have been chosen.
  //
  // The correctness of this implementation is non-trivial.
  // See "Weighted Random Sampling (2005; Efraimidis, Spirakis)"
  // https://utopia.duth.gr/%7Epefraimi/research/data/2007EncOfAlg.pdf
  //
  // Unit tests verify the desired properties as per the above explicit form.

  std::vector<double> sampled_weights;
  for (; weight_begin != weight_end; ++weight_begin) {
    // Rand is enough for simulations, no need for std::mt19937. Seed doesn't
    // matter.
    const double r = rand() / static_cast<double>(RAND_MAX);
    sampled_weights.push_back(std::pow(r, 1.0 / *weight_begin));
  }

  permutation_type indices(sampled_weights.size());
  std::iota(std::begin(indices), std::end(indices), 0);

  auto cmp = [&sampled_weights](std::size_t x, std::size_t y) {
    return sampled_weights[x] < sampled_weights[y];
  };
  std::sort(std::begin(indices), std::end(indices), cmp);
  std::reverse(std::begin(indices), std::end(indices));
  return indices;
}

template <typename T>
std::vector<T> applyPermutation(
    const permutation_type& permutation,
    const std::vector<T>& vec) {
  assert(permutation.size() == vec.size());

  std::vector<T> permuted_vec;
  permuted_vec.reserve(vec.size());

  for (auto&& permutation_index : permutation) {
    permuted_vec.push_back(vec[permutation_index]);
  }

  return permuted_vec;
}
} // namespace diamond::suggestions
