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

#include <optional>
#include <string>
#include <vector>

#include <diamond/core/url.h>
#include <folly/container/F14Map.h>

namespace diamond::file {

/* Serialized data is of the form:
 {
 "graph" : <the graph serialized as flatbuffers>
 "resources/blah" : <path to the resource on disk>
 }
 */
using Serialized = folly::F14FastMap<std::string, std::vector<uint8_t>>;

/// Creates a random url .diamond path using a UUID
std::optional<diamond::url> randomDiamondURLWithPath(const diamond::url& path);

/// Reads a file into memory in the form of a vector<uint8_t>
std::vector<uint8_t> loadFileToVector(const diamond::url& path);

/// Reads the url that must be a .diamond file and generates the Serialized
/// representation which is what the EngineBridge requires to load.
Serialized serializedFromDiamondFile(const diamond::url& path);

} // namespace diamond::file
