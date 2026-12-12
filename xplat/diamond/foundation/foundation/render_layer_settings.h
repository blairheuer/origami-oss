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

#include <diamond/foundation/render_layer_enums.h>
#include <diamond/foundation/text_settings.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
struct ShadowSettings;
struct StrokeSettings;

/// Whether the ShadowSettings define a visible shadow.
[[nodiscard]] bool ShadowSettingsIsVisible(
    const ShadowSettings& shadowSettings);

/// Whether the StrokeSettings define a visible shadow.
[[nodiscard]] bool StrokeSettingsIsVisible(
    const StrokeSettings& strokeSettings);
} // namespace diamond::engine
