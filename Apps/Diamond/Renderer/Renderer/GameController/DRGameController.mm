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

#import "DRGameController.h"

#import <GameController/GameController.h>

#import <Utils/DESafeAccess.h>

@implementation DRGameController {
  GCController *_gameController;
  id _gameControllerConnectObserver;
  id _gameControllerDisconnectObserver;
  __weak id<DRGameControllerDelegate> _delegate;
  diamond::engine::GameController _diamondGameController;
}

- (instancetype)initWithDelegate:(id<DRGameControllerDelegate>)delegate
{
  self = [super init];
  if (self) {
    _delegate = delegate;
  }
  return self;
}

- (void)startListeningGameControllerEvents
{
  auto __weak weakSelf = self;
  if (!_gameControllerConnectObserver && !_gameControllerDisconnectObserver) {
    _gameControllerConnectObserver =
      // ast-grep-ignore: common/objcpp/no-nsnotificationcenter-observer-queue
      [[NSNotificationCenter defaultCenter] addObserverForName:GCControllerDidConnectNotification
                                                        object:nil
                                                         queue:[NSOperationQueue mainQueue]
                                                    usingBlock:^(NSNotification *note) {
                                                      [weakSelf _updateGameControllers];
                                                    }];
    _gameControllerDisconnectObserver =
      // ast-grep-ignore: common/objcpp/no-nsnotificationcenter-observer-queue
      [[NSNotificationCenter defaultCenter] addObserverForName:GCControllerDidDisconnectNotification
                                                        object:nil
                                                         queue:[NSOperationQueue mainQueue]
                                                    usingBlock:^(NSNotification *note) {
                                                      [weakSelf _updateGameControllers];
                                                    }];
    [self _updateGameControllers];
  }
}

- (void)stopListeningGameControllerEvents
{
  if (_gameControllerConnectObserver && _gameControllerDisconnectObserver) {
    [[NSNotificationCenter defaultCenter] removeObserver:_gameControllerConnectObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:_gameControllerDisconnectObserver];
  }
}

- (void)dealloc
{
  [self stopListeningGameControllerEvents];
}

- (void)_updateGameControllers
{
  // Let's make sure the controllers array has at least one element
  if ([[GCController controllers] count]) {
    // By now let's just go with the first controller, but we should handle more Game Controllers at some point
    _gameController = [GCController controllers][0];
    [self gameControllerConnected:YES];
    auto __weak weakSelf = self;

    // Make sure that the home button does not trigger system behavior and is only captured by Origami.
    if (auto *const homeButton = _gameController.physicalInputProfile.buttons[GCInputButtonHome]) {
      homeButton.preferredSystemGestureState = GCSystemGestureStateDisabled;
    }

    if (_gameController.motion) {
      if (_gameController.motion.sensorsRequireManualActivation) {
        _gameController.motion.sensorsActive = true;
      }
      [_gameController.motion setValueChangedHandler:^(GCMotion *motion) {
        [weakSelf processReceivedMotion:motion];
      }];
    }

    // Check the capabilities of the connected controller, if it supports the extended GamePad (which adds the Thumbsticks and L2,R2 triggers)
    if (_gameController.extendedGamepad) {
      [_gameController.extendedGamepad
        setValueChangedHandler:^(GCExtendedGamepad *gamepad, GCControllerElement *element) {
          [weakSelf processReceivedExtendedGamePad:gamepad elementChange:element];
        }];
    }

    // Set up DualSense/DualShock touchpad handlers if available
    id touchpad1Element = _gameController.physicalInputProfile.elements[@"Touchpad 1"];
    if (touchpad1Element && [touchpad1Element isKindOfClass:[GCControllerDirectionPad class]]) {
      GCControllerDirectionPad *touchpad = DESafeCastToClass(touchpad1Element, GCControllerDirectionPad);
      [touchpad setValueChangedHandler:^(GCControllerDirectionPad *dpad, float xValue, float yValue) {
        BOOL isTouching = (xValue != 0.0f || yValue != 0.0f);
        [weakSelf handleTouchpad1Touch:isTouching x:xValue y:yValue];
      }];
    }

    // Check for touchpad button separately (DualSense exposes it as a button element)
    id touchpadButton = _gameController.physicalInputProfile.buttons[@"Touchpad Button"];
    if (touchpadButton && [touchpadButton isKindOfClass:[GCControllerButtonInput class]]) {
      GCControllerButtonInput *button = DESafeCastToClass(touchpadButton, GCControllerButtonInput);
      [button setValueChangedHandler:^(GCControllerButtonInput *btn, float value, BOOL pressed) {
        [weakSelf handleTouchpadPressed:pressed];
      }];
    }

    id touchpad2Element = _gameController.physicalInputProfile.elements[@"Touchpad 2"];
    if (touchpad2Element && [touchpad2Element isKindOfClass:[GCControllerDirectionPad class]]) {
      GCControllerDirectionPad *touchpad2 = DESafeCastToClass(touchpad2Element, GCControllerDirectionPad);
      [touchpad2 setValueChangedHandler:^(GCControllerDirectionPad *dpad, float xValue, float yValue) {
        BOOL isTouching = (xValue != 0.0f || yValue != 0.0f);
        [weakSelf handleTouchpad2Touch:isTouching x:xValue y:yValue];
      }];
    }
  } else {
    [self gameControllerConnected:NO];
    _gameController = nil;
  }
}

#pragma mark - Processing Updates.

- (void)gameControllerConnected:(BOOL)isConnected
{
  if (isConnected) {
    _diamondGameController.connected = true;
  } else {
    // Fills the struct with the default values
    _diamondGameController = diamond::engine::GameController();
  }
  [_delegate gameControllerUpdate:isConnected ? kDRGameControllerEventConnected : kDRGameControllerEventDisconnected
                   gameController:_diamondGameController];
}

- (void)gameControllerPause
{
  _diamondGameController.pause++;
  [_delegate gameControllerUpdate:kDRGameControllerEventPause gameController:_diamondGameController];
}

- (void)processReceivedExtendedGamePad:(GCExtendedGamepad *)gamePad elementChange:(GCControllerElement *)element
{
  _diamondGameController.connected = true;
  if (element == gamePad.buttonA) {
    _diamondGameController.buttonA = gamePad.buttonA.pressed;
  } else if (element == gamePad.buttonB) {
    _diamondGameController.buttonB = gamePad.buttonB.pressed;
  } else if (element == gamePad.buttonX) {
    _diamondGameController.buttonX = gamePad.buttonX.pressed;
  } else if (element == gamePad.buttonY) {
    _diamondGameController.buttonY = gamePad.buttonY.pressed;
  } else if (element == gamePad.leftShoulder) {
    _diamondGameController.triggerL1 = gamePad.leftShoulder.pressed;
  } else if (element == gamePad.rightShoulder) {
    _diamondGameController.triggerR1 = gamePad.rightShoulder.pressed;
  } else if (element == gamePad.dpad) {
    _diamondGameController.dPad = (diamond::engine::FloatVec2) {gamePad.dpad.xAxis.value, gamePad.dpad.yAxis.value};
  } else if (element == gamePad.leftTrigger) {
    _diamondGameController.triggerL2 = gamePad.leftTrigger.pressed;
    _diamondGameController.triggerL2Value = gamePad.leftTrigger.value;
  } else if (element == gamePad.rightTrigger) {
    _diamondGameController.triggerR2 = gamePad.rightTrigger.pressed;
    _diamondGameController.triggerR2Value = gamePad.rightTrigger.value;
  } else if (element == gamePad.leftThumbstick) {
    _diamondGameController.thumbStickLeft =
      (diamond::engine::FloatVec2) {gamePad.leftThumbstick.xAxis.value, gamePad.leftThumbstick.yAxis.value};
  } else if (element == gamePad.rightThumbstick) {
    _diamondGameController.thumbStickRight =
      (diamond::engine::FloatVec2) {gamePad.rightThumbstick.xAxis.value, gamePad.rightThumbstick.yAxis.value};
  } else if (element == gamePad.leftThumbstickButton) {
    _diamondGameController.buttonL3 = gamePad.leftThumbstickButton.pressed;
  } else if (element == gamePad.rightThumbstickButton) {
    _diamondGameController.buttonR3 = gamePad.rightThumbstickButton.pressed;
  } else if (element == gamePad.buttonMenu) {
    _diamondGameController.buttonMenu = gamePad.buttonMenu.pressed;
  } else if (element == gamePad.buttonOptions && gamePad.buttonOptions.pressed) {
    [self gameControllerPause];
  } else if (element == gamePad.buttonHome) {
    _diamondGameController.buttonHome = gamePad.buttonHome.pressed;
  }

  [_delegate gameControllerUpdate:kDRGameControllerEventExtendedGamePadChanged gameController:_diamondGameController];
}

- (void)processReceivedMotion:(GCMotion *)motion
{
  _diamondGameController.connected = true;

  if (motion.hasGravityAndUserAcceleration) {
    _diamondGameController.acceleration =
      (diamond::engine::FloatVec3) {motion.userAcceleration.x, motion.userAcceleration.y, motion.userAcceleration.z};
  } else {
    _diamondGameController.acceleration =
      (diamond::engine::FloatVec3) {motion.acceleration.x, motion.acceleration.y, motion.acceleration.z};
  }

  if (motion.hasRotationRate) {
    _diamondGameController.rotationRate =
      (diamond::engine::FloatVec3) {motion.rotationRate.x, motion.rotationRate.y, motion.rotationRate.z};
  }

  [_delegate gameControllerUpdate:kDRGameControllerEventExtendedGamePadChanged gameController:_diamondGameController];
}

- (void)handleTouchpad1Touch:(BOOL)isTouching x:(float)x y:(float)y
{
  _diamondGameController.connected = true;
  _diamondGameController.touchpad1Active = isTouching;
  _diamondGameController.touchpad1 = (diamond::engine::FloatVec2) {isTouching ? x : 0.0f, isTouching ? y : 0.0f};
  [_delegate gameControllerUpdate:kDRGameControllerEventExtendedGamePadChanged gameController:_diamondGameController];
}

- (void)handleTouchpad2Touch:(BOOL)isTouching x:(float)x y:(float)y
{
  _diamondGameController.connected = true;
  _diamondGameController.touchpad2Active = isTouching;
  _diamondGameController.touchpad2 = (diamond::engine::FloatVec2) {isTouching ? x : 0.0f, isTouching ? y : 0.0f};
  [_delegate gameControllerUpdate:kDRGameControllerEventExtendedGamePadChanged gameController:_diamondGameController];
}

- (void)handleTouchpadPressed:(BOOL)pressed
{
  _diamondGameController.connected = true;
  _diamondGameController.touchpadPressed = pressed;
  [_delegate gameControllerUpdate:kDRGameControllerEventExtendedGamePadChanged gameController:_diamondGameController];
}

@end
