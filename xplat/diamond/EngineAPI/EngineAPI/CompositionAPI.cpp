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

#include "CompositionAPI.h"

#include "serialization_helpers.h"

namespace diamond {
bool serialize(
    const engine::WireReceiveCompositionRequest& request,
    size_t& outBytes,
    unsigned char*& outBuf) {
  return serializeHelper(request, outBytes, outBuf);
}

bool serialize(
    const engine::WireReceiveCompositionResourceRequest& response,
    size_t& outBytes,
    unsigned char*& outBuf) {
  return serializeHelper(response, outBytes, outBuf);
};

bool deserialize(
    engine::WireReceiveCompositionRequest& outRequest,
    size_t inBytes,
    const unsigned char* inBuf) {
  return deserializeHelper<
      engine::WireReceiveCompositionRequest,
      diamond::engine::WireReceiveCompositionRequestF>(
      outRequest, inBytes, inBuf);
}

bool deserialize(
    engine::WireReceiveCompositionResourceRequest& outResponse,
    size_t inBytes,
    const unsigned char* inBuf) {
  return deserializeHelper<
      engine::WireReceiveCompositionResourceRequest,
      diamond::engine::WireReceiveCompositionResourceRequestF>(
      outResponse, inBytes, inBuf);
};
} // namespace diamond
