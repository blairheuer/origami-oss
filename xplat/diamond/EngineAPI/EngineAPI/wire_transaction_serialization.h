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

#include <iosfwd>

#include <diamond/foundation/defs.h>
#include <diamond/foundation/wire_editor_generated.h>

namespace diamond {
// Returns malloced memory by reference in outBuf that you must free
extern bool serialize(
    const engine::WireTransactionRequest& request,
    size_t& outBytes,
    unsigned char*& outBuf);
extern bool serialize(
    const engine::WireTransactionResponse& response,
    size_t& outBytes,
    unsigned char*& outBuf);

extern bool deserialize(
    engine::WireTransactionRequest& outRequest,
    size_t inBytes,
    const unsigned char* inBuf);
extern bool deserialize(
    engine::WireTransactionResponse& outResponse,
    size_t inBytes,
    const unsigned char* inBuf);
} // namespace diamond
