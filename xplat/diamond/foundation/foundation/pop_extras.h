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

// This file's content comes from:
// The main reason for this file to exist is to make it cross-platform by
// removing all Apple Foundation pieces.

#pragma once

#include <diamond/foundation/types.h>

namespace diamond::engine {
void convertTensionAndFrictionToBouncinessAndSpeed(
    const Float tension,
    const Float friction,
    Float& bounciness,
    Float& speed);

void convertSpeedAndBouncinessToFrictionAndTension(
    const Float speed,
    const Float bounciness,
    Float& friction,
    Float& tension);

void convertResponseAndDampingFraction(
    const Float response,
    const Float dampingFraction,
    const Float mass,
    Float& tension,
    Float& friction,
    Float& bounciness,
    Float& speed);
} // namespace diamond::engine
