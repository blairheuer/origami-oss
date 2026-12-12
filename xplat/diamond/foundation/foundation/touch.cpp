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

#include "touch.h"

namespace diamond::engine {
FloatVec2 Touch::locationInLayer(const PatchIndexPath& checkLayerPath) const {
  // If no layer, then return the global location.
  if (checkLayerPath.empty()) {
    return location;
  }

  // If the layer is one of our ancestors, then return the location in that
  // layer.
  for (const auto& it : ancestorTouches) {
    const auto& ancestor = it.second;
    if (ancestor.layerPath == checkLayerPath) {
      return ancestor.layerLocation;
    }
  }

  // Return the location in our layer, if we get here.
  return layerLocation;
}

bool Touch::doesHit(const PatchIndexPath& checkLayerPath) const {
  // If the layer path matches, then it hits directly!
  if (layerPath == checkLayerPath) {
    return true;
  }

  // Otherwise, check if it matches any ancestor.
  return std::any_of(
      ancestorTouches.begin(),
      ancestorTouches.end(),
      [&checkLayerPath](const auto& pair) {
        return pair.second.layerPath == checkLayerPath;
      });
}

Unstructured::Map Touch::asUnstructured(void) const {
  return Unstructured::Map{
      {"id", identifier},
      {"point",
       Unstructured::Map{
           {"x", location.x},
           {"y", location.y},
       }},
      {"force", force},
      {"button", EnumNameMouseButton(mouseButton)},
  };
}

std::ostream& operator<<(std::ostream& os, const Touch& t) {
  auto map = t.asUnstructured();

  Unstructured::Array ancestors;
  for (const auto& it : t.ancestorTouches) {
    const auto& ancestor = it.second;
    ancestors.emplace_back(ancestor.asUnstructured());
  }

  map.emplace("ancestors", ancestors);

  os << Unstructured(map).asPrettyString() << "\n";

  return os;
}

} // namespace diamond::engine
