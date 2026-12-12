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

#include <cstring>
#include <string>

namespace diamond::flatbufferDecoder {
uint32_t getRootObjectPosition(const uint8_t* bytes);

uint32_t getOffsetForField(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder);

uint32_t getReferencePosition(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder);

std::string getString(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    std::string defaultValue = "");

uint8_t getByte(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    uint8_t defaultValue = 0);

bool getBool(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    bool defaultValue = false);

uint32_t getInt(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    uint32_t defaultValue = 0);

float getFloat(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    float defaultValue = 0);
} // namespace diamond::flatbufferDecoder
