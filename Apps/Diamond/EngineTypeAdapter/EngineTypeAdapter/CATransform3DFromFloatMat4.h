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

#include <QuartzCore/QuartzCore.h>

#include <diamond/foundation/types.h>

namespace diamond::renderer {
CATransform3D CATransform3DFromFloatMat4(const engine::FloatMat4 &mat);
engine::FloatMat4 FloatMat4FromCATransform3D(const CATransform3D &mat);
} // namespace diamond::renderer
