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

namespace diamond::engine::prototypes {
// This file should contain the equivalent to values at Model/DECommonPatches.h
const std::string DOCUMENT_COMPONENT_PREFIX = "com.facebook.local";
const std::string VIRTUAL_SUBLAYER_PREFIX = "com.virtualSublayer";

inline bool isVirtualSublayerPrototype(const std::string& prototype) {
  return prototype.rfind(prototypes::VIRTUAL_SUBLAYER_PREFIX, 0) == 0;
}
} // namespace diamond::engine::prototypes
