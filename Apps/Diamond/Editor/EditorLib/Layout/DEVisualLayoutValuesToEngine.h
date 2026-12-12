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

#import <EditorLib/DELayout.h>
#import <Model/DEValueType.h>
#import <diamond/foundation/render_layer.h>

namespace diamond::layout {
DEFloatVec2 convertContainerAlignmentToVec2(DEContainerAlignment alignment);
DEFloatVec4 convertContainerPaddingsToVec4(DEPaddings paddings);
engine::FlexDirection convertContainerDirectionToFlexDirection(DEContainerDirection direction);
diamond::engine::DimensionVec2 convertContainerSizeToDimensionVec2(DESize size);
diamond::engine::SpacingVec2 convertContainerSpacingToSpacingVec2(DESpacing horizontal, DESpacing vertical);
} // namespace diamond::layout
