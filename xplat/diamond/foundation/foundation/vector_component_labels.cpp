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

#include "vector_component_labels.h"

namespace diamond::engine {
const std::vector<std::string>& vectorComponentLabels(
    Type type,
    Subtype subtypeRaw) {
  if (type == Type::VEC4) {
    const SubtypeFloat subtype = static_cast<SubtypeFloat>(subtypeRaw);
    if (subtype == SubtypeFloat::Position) {
      static std::vector<std::string> position = {"X", "Y", "Z", "W"};
      return position;
    } else if (subtype == SubtypeFloat::Edges) {
      static std::vector<std::string> edges = {"T", "R", "B", "L"};
      return edges;
    } else if (subtype == SubtypeFloat::CornerRadius) {
      static std::vector<std::string> cornerRadius = {"TL", "TR", "BL", "BR"};
      return cornerRadius;
    }
  }
  static std::vector<std::string> result = {};
  return result;
}
} // namespace diamond::engine
