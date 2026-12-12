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

#include <diamond/foundation/capability_type_generated.h>
#include <diamond/foundation/enum_schema_helpers.h>

namespace diamond::engine {

// This is a version you can use to know if the set of capabilities you
// checked for before is the same as the set that is checked for now.
// This is just the maximum value of the enum, which should change if
// we ever change the enum. If we remove values, then we may need to
// start manually bumping this.
static const uint16_t CapabilityTypeVersion =
    to_underlying(diamond::engine::CapabilityType::MAX);

std::set<CapabilityType> getGraphAllCapabilities(
    const std::vector<uint8_t>& graph);

std::set<CapabilityType> getGraphCapabilities(
    const std::vector<uint8_t>& graph,
    const std::set<CapabilityType> availableCapability);
} // namespace diamond::engine
