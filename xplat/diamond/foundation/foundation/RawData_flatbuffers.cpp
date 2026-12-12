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

#include <diamond/foundation/audio_streaming_info_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
dflatbuffers::Offset<RawDataF> pack(
    dflatbuffers::FlatBufferBuilder& _fbb,
    const RawData& object) {
  auto data = _fbb.CreateVector(object.getData(), object.getLength());
  return CreateRawDataF(_fbb, data);
}

RawData unpack(const RawDataF* object) {
  if (object->data_()) {
    auto data = folly::IOBuf::copyBuffer(
        object->data_()->data(), object->data_()->size(), 0, 0);
    return RawData(std::move(data));
  } else {
    return RawData();
  }
}
} // namespace diamond::engine
