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
#include <diamond/foundation/types.h>

namespace diamond::foundation {

/// Given a targetSize it returns the proper rectangle that follows the aspect
/// fill rules for the content's natural size.
engine::Rectangle aspectFillRectFromSize(
    const engine::Size& naturalSize,
    const engine::Size& targetSize);

/// Given a targetSize it returns the proper rectangle that follows the aspect
/// fit rules for the content's natural size.
engine::Rectangle aspectFitRectFromSize(
    const engine::Size& naturalSize,
    const engine::Size& targetSize);

/// Given a targetSize it returns the appropriate scaling factor  that would be
/// needed to make the naturalSize size match the targetSize while keeping the
/// original (naturalSize) aspect ratio.
engine::Float aspectFitScaleFactor(
    const engine::Size& naturalSize,
    const engine::Size& targetSize);

/// Given a target size it returns the proper rectangle that matches the rule on
/// the ContentMode enum for the content's natural size.
engine::Rectangle rectFromSizeWithContentMode(
    const engine::Size& naturalSize,
    const engine::Size& targetSize,
    const engine::ContentMode contentMode);

/// Given a targetSize it returns the proper rectangle that follows the aspect
/// fill rules for the content's natural size.
engine::Rectangle aspectFillRectFromRect(
    const engine::Size& naturalSize,
    const engine::Rectangle& targetRect);

/// Given a targetSize it returns the proper rectangle that follows the aspect
/// fit rules for the content's natural size.
engine::Rectangle aspectFitRectFromRect(
    const engine::Size& naturalSize,
    const engine::Rectangle& targetRect);

/// Given a target size it returns the proper rectangle that matches the rule on
/// the ContentMode enum for the content's natural size.
engine::Rectangle rectFromRectWithContentMode(
    const engine::Size& naturalSize,
    const engine::Rectangle& targetRect,
    const engine::ContentMode contentMode);

} // end namespace diamond::foundation
