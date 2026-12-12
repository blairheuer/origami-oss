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

#include <memory>

namespace diamond::engine {

class Composition;

/// This takes in a shared_ptr to a Composition and update the Composition with
/// any required migrations. Returns a bool indicating whether any migrations
/// were performed.
bool performRequiredMigrationsOnComposition(
    const std::shared_ptr<Composition>& composition,
    const int32_t origamiFileVersion);

} // namespace diamond::engine
