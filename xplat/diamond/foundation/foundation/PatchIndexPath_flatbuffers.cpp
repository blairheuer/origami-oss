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

#include "PatchIndexPath_flatbuffers.h"

namespace diamond::engine {
dflatbuffers::Offset<PatchIndexPathF> pack(
    dflatbuffers::FlatBufferBuilder& _fbb,
    const PatchIndexPath& object) {
  std::vector<dflatbuffers::Offset<diamond::engine::PatchIDLoopIndexF>>
      path_vec;
  const size_t size = object.depth();
  path_vec.reserve(size);
  for (size_t idx = 0; idx < size; ++idx) {
    path_vec.emplace_back(pack(_fbb, object.storage_.at(idx)));
  }
  auto path_fbvec = path_vec.empty() ? 0 : _fbb.CreateVector(path_vec);
  return CreatePatchIndexPathF(_fbb, path_fbvec);
}

PatchIndexPath unpack(const PatchIndexPathF* object) {
  PatchIndexPath result;
  if (object->path()) {
    const size_t size = object->path()->size();
    if (size > 0) {
      dflatbuffers::uoffset_t i = 0;
      result.storage_.reserve(size);
      for (size_t idx = 0; idx < size; ++idx) {
        result.storage_.emplace_back(unpack(object->path()->Get(i++)));
      }
    }
  }
  return result;
}
} // namespace diamond::engine
