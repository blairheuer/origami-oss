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

#include "format.h"

#include <iomanip>
#include <sstream>
#include <string>

namespace diamond::format {
std::string humanReadableBytes(uint64_t bytes) {
  std::ostringstream stream;
  stream << std::fixed << std::setprecision(2);

  if (bytes < 1024) {
    stream << static_cast<double>(bytes) << " B";
  } else if (bytes < 1024 * 1024) {
    stream << (bytes / 1024.0) << " KB";
  } else if (bytes < 1024 * 1024 * 1024) {
    stream << (bytes / (1024.0 * 1024.0)) << " MB";
  } else {
    stream << (bytes / (1024.0 * 1024.0 * 1024.0)) << " GB";
  }

  return stream.str();
}
} // namespace diamond::format
