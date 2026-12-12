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

#include "comment_colors.h"

#include <vector>

namespace diamond::engine {
std::vector<std::string> commentColorNames() {
  // NOTE: Make sure that this lines up with the order defined in CommentColor.
  return {
      "Gray",
      "Green",
      "Blue",
      "Red",
      "Orange",
      "Yellow",
      "Purple",
      "Brown",
      "Cyan",
      "Indigo",
      "Mint",
      "Pink",
      "Teal",
  };
}
} // namespace diamond::engine
