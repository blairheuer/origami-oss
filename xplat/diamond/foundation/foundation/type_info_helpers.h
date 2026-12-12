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

#include <diamond/foundation/type_info.h>

namespace diamond::engine {

struct Patch;

// Returns the TypeInfo to use for the given Patch.
// NOTE: This should match the logic in
// -[DEPatchInstance+TypeVariance modelVariantPort].
TypeInfo typeInfoForPatch(const Patch& p);

// Returns the name of the subtype given the type. You can specify what you want
// returned if there is no subtype, defaults to blank.
std::string typeInfoSubtypeName(
    const TypeInfo& typeInfo,
    const std::string& noSubtypeName = "");

} // namespace diamond::engine
