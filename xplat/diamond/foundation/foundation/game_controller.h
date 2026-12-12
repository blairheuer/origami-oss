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

#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
struct GameController {
  bool connected = false;

  bool triggerL1 = false;
  bool triggerL2 = false;
  bool triggerR1 = false;
  bool triggerR2 = false;

  bool buttonX = false;
  bool buttonY = false;
  bool buttonA = false;
  bool buttonB = false;

  uint32_t pause = 0;

  FloatVec2 dPad = (FloatVec2){0.0, 0.0};
  FloatVec2 thumbStickLeft = (FloatVec2){0.0, 0.0};
  FloatVec2 thumbStickRight = (FloatVec2){0.0, 0.0};

  bool buttonL3 = false;
  bool buttonR3 = false;

  bool buttonMenu = false;
  bool buttonHome = false;

  FloatVec3 acceleration = (FloatVec3){0.0, 0.0, 0.0};
  FloatVec3 rotationRate = (FloatVec3){0.0, 0.0, 0.0};

  Float triggerL2Value = 0.;
  Float triggerR2Value = 0.;

  bool touchpadPressed = false;
  bool touchpad1Active = false;
  FloatVec2 touchpad1 = (FloatVec2){0.0, 0.0};
  bool touchpad2Active = false;
  FloatVec2 touchpad2 = (FloatVec2){0.0, 0.0};

  bool operator==(const GameController& other) const {
    return connected == other.connected && triggerL1 == other.triggerL1 &&
        triggerL2 == other.triggerL2 && triggerR1 == other.triggerR1 &&
        triggerR2 == other.triggerR2 && buttonX == other.buttonX &&
        buttonY == other.buttonY && buttonA == other.buttonA &&
        buttonB == other.buttonB && pause == other.pause &&
        dPad == other.dPad && thumbStickLeft == other.thumbStickLeft &&
        thumbStickRight == other.thumbStickRight &&
        buttonL3 == other.buttonL3 && buttonR3 == other.buttonR3 &&
        buttonMenu == other.buttonMenu && buttonHome == other.buttonHome &&
        acceleration == other.acceleration &&
        rotationRate == other.rotationRate &&
        triggerL2Value == other.triggerL2Value &&
        triggerR2Value == other.triggerR2Value &&
        touchpadPressed == other.touchpadPressed &&
        touchpad1Active == other.touchpad1Active &&
        touchpad1 == other.touchpad1 &&
        touchpad2Active == other.touchpad2Active &&
        touchpad2 == other.touchpad2;
  }
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::GameController> {
  size_t operator()(diamond::engine::GameController const& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s.connected);
    diamond::hash_combine(seed, s.triggerL1);
    diamond::hash_combine(seed, s.triggerL2);
    diamond::hash_combine(seed, s.triggerR1);
    diamond::hash_combine(seed, s.triggerR2);
    diamond::hash_combine(seed, s.buttonX);
    diamond::hash_combine(seed, s.buttonY);
    diamond::hash_combine(seed, s.buttonA);
    diamond::hash_combine(seed, s.buttonB);
    diamond::hash_combine(seed, s.pause);
    diamond::hash_combine(seed, s.dPad.x);
    diamond::hash_combine(seed, s.dPad.y);
    diamond::hash_combine(seed, s.thumbStickLeft.x);
    diamond::hash_combine(seed, s.thumbStickLeft.y);
    diamond::hash_combine(seed, s.thumbStickRight.x);
    diamond::hash_combine(seed, s.thumbStickRight.y);
    diamond::hash_combine(seed, s.buttonL3);
    diamond::hash_combine(seed, s.buttonR3);
    diamond::hash_combine(seed, s.buttonMenu);
    diamond::hash_combine(seed, s.buttonHome);
    diamond::hash_combine(seed, s.acceleration.x);
    diamond::hash_combine(seed, s.acceleration.y);
    diamond::hash_combine(seed, s.acceleration.z);
    diamond::hash_combine(seed, s.rotationRate.x);
    diamond::hash_combine(seed, s.rotationRate.y);
    diamond::hash_combine(seed, s.rotationRate.z);
    diamond::hash_combine(seed, s.triggerL2Value);
    diamond::hash_combine(seed, s.triggerR2Value);
    diamond::hash_combine(seed, s.touchpadPressed);
    diamond::hash_combine(seed, s.touchpad1Active);
    diamond::hash_combine(seed, s.touchpad1.x);
    diamond::hash_combine(seed, s.touchpad1.y);
    diamond::hash_combine(seed, s.touchpad2Active);
    diamond::hash_combine(seed, s.touchpad2.x);
    diamond::hash_combine(seed, s.touchpad2.y);
    return seed;
  }
};
} // namespace std
