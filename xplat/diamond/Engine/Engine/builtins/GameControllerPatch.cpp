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

#include "GameControllerPatch.h"

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/game_controller.h>
#include "PatchState.h"

namespace diamond::engine {
namespace {
struct GameControllerPatchState : PatchState {
  uint32_t prevPause_ = 0;
};
} // namespace

std::unique_ptr<PatchState> GameControllerPatch::initialState() const {
  return std::make_unique<GameControllerPatchState>();
}

const folly::F14FastSet<PatchObservedEvent>&
GameControllerPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientGameControllerConnected,
  };
  return observedEvents;
}

void GameControllerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // We currently only connect to one game controller at a time, so this is
  // never looped.
  auto* const state =
      static_cast<GameControllerPatchState*>(ctx.stateAtLoopIndex(0));
  const auto& gameController = ctx.gameController();

  const bool connected =
      gameController.has_value() && gameController->connected;

  bool buttonA = false;
  bool buttonB = false;
  bool buttonX = false;
  bool buttonY = false;
  bool triggerL1 = false;
  bool triggerR1 = false;
  Float triggerL2 = 0.;
  Float triggerR2 = 0.;
  bool buttonL3 = false;
  bool buttonR3 = false;
  FloatVec2 dPad = FloatVec2Zero;
  FloatVec2 thumbStickLeft = FloatVec2Zero;
  FloatVec2 thumbStickRight = FloatVec2Zero;
  bool buttonMenu = false;
  bool buttonHome = false;
  FloatVec3 acceleration = FloatVec3Zero;
  FloatVec3 rotationRate = FloatVec3Zero;
  bool pause = false;
  bool touchpadPressed = false;
  bool touchpad1Active = false;
  FloatVec2 touchpad1 = FloatVec2Zero;
  bool touchpad2Active = false;
  FloatVec2 touchpad2 = FloatVec2Zero;

  if (connected) {
    buttonA = gameController->buttonA;
    buttonB = gameController->buttonB;
    buttonX = gameController->buttonX;
    buttonY = gameController->buttonY;
    triggerL1 = gameController->triggerL1;
    triggerR1 = gameController->triggerR1;
    triggerL2 = gameController->triggerL2Value;
    triggerR2 = gameController->triggerR2Value;
    buttonL3 = gameController->buttonL3;
    buttonR3 = gameController->buttonR3;
    dPad = gameController->dPad;
    thumbStickLeft = gameController->thumbStickLeft;
    thumbStickRight = gameController->thumbStickRight;
    buttonMenu = gameController->buttonMenu;
    buttonHome = gameController->buttonHome;
    acceleration = gameController->acceleration;
    rotationRate = gameController->rotationRate;
    touchpadPressed = gameController->touchpadPressed;
    touchpad1Active = gameController->touchpad1Active;
    touchpad1 = gameController->touchpad1;
    touchpad2Active = gameController->touchpad2Active;
    touchpad2 = gameController->touchpad2;

    // Pause is an incremented counter, so pulse pause whenever pause changes.
    pause = gameController->pause != state->prevPause_;
    state->prevPause_ = gameController->pause;

    // Keep scheduled while connected.
    ctx.scheduleOnRunLoopNextFrame();
  } else {
    // Clearing the values
    state->prevPause_ = 0;
  }

  ctx.writeLoop(Ports::CONNECTED, {connected});
  ctx.writeLoop(Ports::BUTTON_A, {buttonA});
  ctx.writeLoop(Ports::BUTTON_B, {buttonB});
  ctx.writeLoop(Ports::BUTTON_X, {buttonX});
  ctx.writeLoop(Ports::BUTTON_Y, {buttonY});
  ctx.writeLoop(Ports::TRIGGER_L1, {triggerL1});
  ctx.writeLoop(Ports::TRIGGER_R1, {triggerR1});
  ctx.writeLoop(Ports::TRIGGER_L2, {triggerL2});
  ctx.writeLoop(Ports::TRIGGER_R2, {triggerR2});
  ctx.writeLoop(Ports::BUTTON_L3, {buttonL3});
  ctx.writeLoop(Ports::BUTTON_R3, {buttonR3});
  ctx.writeLoop(Ports::DPAD, {dPad});
  ctx.writeLoop(Ports::THUMBSTICK_LEFT, {thumbStickLeft});
  ctx.writeLoop(Ports::THUMBSTICK_RIGHT, {thumbStickRight});
  ctx.writeLoop(Ports::BUTTON_MENU, {buttonMenu});
  ctx.writeLoop(Ports::BUTTON_HOME, {buttonHome});
  ctx.writeLoop(Ports::ACCELERATION, {acceleration});
  ctx.writeLoop(Ports::ROTATION_RATE, {rotationRate});
  ctx.writeLoop(Ports::PAUSE, {pause});

  // Build touchpad JSON output (negate Y to match Origami conventions)
  Unstructured::Array touchesArr;
  if (touchpad1Active) {
    touchesArr.emplace_back(
        Unstructured::Map{
            {"point",
             Unstructured::Map{{"x", touchpad1.x}, {"y", -touchpad1.y}}}});
  }
  if (touchpad2Active) {
    touchesArr.emplace_back(
        Unstructured::Map{
            {"point",
             Unstructured::Map{{"x", touchpad2.x}, {"y", -touchpad2.y}}}});
  }
  ctx.writeLoop(
      Ports::TOUCHPAD,
      Loop{Unstructured(
          Unstructured::Map{
              {"pressed", touchpadPressed},
              {"touches", std::move(touchesArr)},
          })});
}

Patch GameControllerPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::GAME_CONTROLLER,
      .name = "Game Controller",
      .prototype = "builtin.gameController",
      .outputs =
          {
              Port{
                  .name = "Connected",
                  .tag = Ports::CONNECTED,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "A",
                  .tag = Ports::BUTTON_A,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "B",
                  .tag = Ports::BUTTON_B,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "X",
                  .tag = Ports::BUTTON_X,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Y",
                  .tag = Ports::BUTTON_Y,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "L1",
                  .tag = Ports::TRIGGER_L1,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "R1",
                  .tag = Ports::TRIGGER_R1,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "L2",
                  .tag = Ports::TRIGGER_L2,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = false,
              },
              Port{
                  .name = "R2",
                  .tag = Ports::TRIGGER_R2,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Percent},
                  .defaultValue = false,
              },
              Port{
                  .name = "L3",
                  .tag = Ports::BUTTON_L3,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "R3",
                  .tag = Ports::BUTTON_R3,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "D-pad",
                  .tag = Ports::DPAD,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              Port{
                  .name = "Left Thumbstick",
                  .tag = Ports::THUMBSTICK_LEFT,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              Port{
                  .name = "Right Thumbstick",
                  .tag = Ports::THUMBSTICK_RIGHT,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{0.0, 0.0},
              },
              Port{
                  .name = "Options",
                  .tag = Ports::PAUSE,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Menu",
                  .tag = Ports::BUTTON_MENU,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Home",
                  .tag = Ports::BUTTON_HOME,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Acceleration",
                  .tag = Ports::ACCELERATION,
                  .typeInfo = {Type::VEC3},
                  .defaultValue = FloatVec3{0.0, 0.0, 0.0},
              },
              Port{
                  .name = "Rotation Rate",
                  .tag = Ports::ROTATION_RATE,
                  .typeInfo = {Type::VEC3},
                  .defaultValue = FloatVec3{0.0, 0.0, 0.0},
              },
              Port{
                  .name = "Touchpad",
                  .tag = Ports::TOUCHPAD,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured(
                      Unstructured::Map{
                          {"pressed", false},
                          {"touches", Unstructured::Array{}},
                      }),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
};
} // namespace diamond::engine
