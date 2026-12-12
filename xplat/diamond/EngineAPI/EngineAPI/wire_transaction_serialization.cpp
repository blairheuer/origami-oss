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

#include "wire_transaction_serialization.h"

#include <diamond/foundation/wire_editor_generated.h>

#include "serialization_helpers.h"

namespace diamond {
bool serialize(
    const engine::WireTransactionRequest& request,
    size_t& outBytes,
    unsigned char*& outBuf) {
  return serializeHelper(request, outBytes, outBuf);
}

bool serialize(
    const engine::WireTransactionResponse& response,
    size_t& outBytes,
    unsigned char*& outBuf) {
  return serializeHelper(response, outBytes, outBuf);
}

extern bool deserialize(
    engine::WireTransactionRequest& outRequest,
    size_t inBytes,
    const unsigned char* inBuf) {
  return deserializeHelper<
      engine::WireTransactionRequest,
      diamond::engine::WireTransactionRequestF>(outRequest, inBytes, inBuf);
}

extern bool deserialize(
    engine::WireTransactionResponse& outResponse,
    size_t inBytes,
    const unsigned char* inBuf) {
  return deserializeHelper<
      engine::WireTransactionResponse,
      diamond::engine::WireTransactionResponseF>(outResponse, inBytes, inBuf);
}
} // namespace diamond
