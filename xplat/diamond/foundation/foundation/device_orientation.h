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

#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
// Looking for DeviceOrientation, DeviceOrientationMask, InterfaceOrientation
// and InterfaceOrientationMask enums? Please refer to device_orientation.fbs

#pragma mark - Device Orientation

DeviceOrientationMask deviceOrientationMask(
    DeviceOrientation deviceOrientation);

static const DeviceOrientationMask DeviceOrientationNoneMask =
    (DeviceOrientationMask)0;
static const DeviceOrientationMask DeviceOrientationAllMask =
    DeviceOrientationMask::ANY;

static const DeviceOrientation DeviceOrientationInvalid = (DeviceOrientation)-1;

bool deviceOrientationIsLandscape(DeviceOrientation deviceOrientation);

#pragma mark - Interface Orientation

static const InterfaceOrientation InterfaceOrientationInvalid =
    (InterfaceOrientation)-1;

std::vector<std::string> interfaceOrientationNames();

InterfaceOrientationMask interfaceOrientationMask(
    InterfaceOrientation interfaceOrientation);

InterfaceOrientationMask interfaceOrientationMask(
    DeviceOrientationMask deviceOrientationMask);

bool interfaceOrientationIsLandscape(InterfaceOrientation interfaceOrientation);

#pragma mark - Helpers

DeviceOrientation deviceOrientationForInterfaceOrientation(
    InterfaceOrientation interfaceOrientation);

InterfaceOrientation interfaceOrientationForDeviceOrientation(
    DeviceOrientation deviceOrientation);

InterfaceOrientation desiredInterfaceOrientation(
    DeviceOrientation deviceOrientation,
    InterfaceOrientationMask interfaceOrientationMask,
    InterfaceOrientation currentInterfaceOrienation);

// Returns the rotation in radians to properly orient a view showing the given
// orientations.
double rotationInRadians(
    DeviceOrientation deviceOrientation,
    InterfaceOrientation interfaceOrientation);
} // namespace diamond::engine
