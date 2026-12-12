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

#include "FlatbufferDecoder.h"

namespace diamond::flatbufferDecoder {
static uint8_t _getByte(const uint8_t* bytes) {
  uint8_t b;
  memcpy(&b, bytes, sizeof(b));
  return b;
}

static uint16_t _getShort(const uint8_t* bytes) {
  uint16_t s;
  memcpy(&s, bytes, sizeof(s));
  return s;
}

static uint32_t _getInt(const uint8_t* bytes) {
  uint32_t i;
  memcpy(&i, bytes, sizeof(i));
  return i;
}

static float _getFloat(const uint8_t* bytes) {
  float f;
  memcpy(&f, bytes, sizeof(f));
  return f;
}

uint32_t getRootObjectPosition(const uint8_t* bytes) {
  return _getInt(bytes);
}

uint32_t getOffsetForField(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder) {
  // offset of vtable (to the left of object position) is stored in
  // objectPosition itself.
  uint32_t vtablePosition = objectPosition - _getInt(bytes + objectPosition);
  // +4 to account for extra header added to vtable.
  uint32_t vtableOffset = fieldOrder * 2 + 4;

  // length of vtable is stored in vtablePosition
  if (vtableOffset < _getShort(bytes + vtablePosition)) {
    // offset to objectPosition
    short offset = _getShort(bytes + (vtablePosition + vtableOffset));
    if (offset != 0) {
      return offset + objectPosition;
    }
  }

  // the field is out of range (flatbuffer from earlier version) or field is not
  // populated.
  return 0;
}

uint32_t getReferencePosition(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder) {
  int offset = getOffsetForField(bytes, objectPosition, fieldOrder);
  return offset != 0 ? offset + _getInt(bytes + offset) : 0;
}

static std::string _getString(const uint8_t* bytes, uint32_t offset) {
  uint32_t length = _getInt(bytes + offset);
  std::string ret((char*)(bytes + offset + sizeof(uint32_t)), length);
  return ret;
}

std::string getString(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    std::string defaultValue) {
  uint32_t offset = getReferencePosition(bytes, objectPosition, fieldOrder);
  return offset != 0 ? _getString(bytes, offset) : defaultValue;
}

uint8_t getByte(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    uint8_t defaultValue) {
  uint32_t offset = getOffsetForField(bytes, objectPosition, fieldOrder);
  return offset != 0 ? _getByte(bytes + offset) : defaultValue;
}

bool getBool(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    bool defaultValue) {
  uint32_t offset = getOffsetForField(bytes, objectPosition, fieldOrder);
  return offset != 0 ? _getByte(bytes + offset) == 1 : defaultValue;
}

uint32_t getInt(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    uint32_t defaultValue) {
  uint32_t offset = getOffsetForField(bytes, objectPosition, fieldOrder);
  return offset != 0 ? _getInt(bytes + offset) : defaultValue;
}

float getFloat(
    const uint8_t* bytes,
    uint32_t objectPosition,
    uint32_t fieldOrder,
    float defaultValue) {
  uint32_t offset = getOffsetForField(bytes, objectPosition, fieldOrder);
  return offset != 0 ? _getFloat(bytes + offset) : defaultValue;
}
} // namespace diamond::flatbufferDecoder
