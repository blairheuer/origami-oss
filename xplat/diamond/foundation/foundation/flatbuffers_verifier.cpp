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

#include "flatbuffers_verifier.h"

namespace dflatbuffers {
dflatbuffers::Verifier OrigamiVerifier(const uint8_t* buf, size_t buf_len) {
  // Increase the maximum depth and tables to avoid failing on very large
  // compositions.
  const dflatbuffers::uoffset_t maxDepth =
      1048576; // 1024^2 - arbitrarily large
  const dflatbuffers::uoffset_t maxTables =
      16777216; // 2^24 - arbitrarily large

  return Verifier(buf, buf_len, maxDepth, maxTables);
}
} // namespace dflatbuffers
