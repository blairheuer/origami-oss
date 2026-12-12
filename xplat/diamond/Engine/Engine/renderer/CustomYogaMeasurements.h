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

#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/types.h>
#include <diamond/text/TextBuilder.h>
#include <yoga/Yoga.h>
#include "YogaNodeContext.h"

namespace diamond::engine {
// TODO: It is odd that we need to pass in the sizeFromPort on these
// methods. The sizing information from the Yoga callback should be enough, but
// it gives us bad information probably because we configured the yoga node
// incorrectly. For example, "auto" sized text layers get a width constraint and
// sizing mode "atMost", so we don't properly grow. We need to figure out why
// Yoga passes that width constraint to us.

// This needs to be Objective-C++ so extern
YGSize measureText(
    const std::shared_ptr<diamond::text::TextBuilder>& textBuilder,
    const DimensionVec2& sizeFromPort,
    const TextSettings& textSettings,
    YogaNodeContext* const yogaNodeContext,
    const float availableWidth,
    const float availableHeight,
    const bool useCapHeightBaseline);

extern YGSize measureShape(
    const DimensionVec2& sizeFromPort,
    const std::optional<Path>& optionalPath,
    const float availableWidth,
    const float availableHeight);
} // namespace diamond::engine
