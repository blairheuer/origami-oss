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

#include <vector>

// UNCRUSTIFY_FORMAT_OFF - types.h must come first
#include <diamond/foundation/types.h>
// UNCRUSTIFY_FORMAT_ON

#include <diamond/foundation/render_haptic_generated.h>

namespace diamond::engine {
// Looking for HapticType enum or HapticSettings struct? Please refer to
// render_haptic.fbs

using ReadyAndPlayingHaptics = std::vector<HapticSettings>;
} // namespace diamond::engine
