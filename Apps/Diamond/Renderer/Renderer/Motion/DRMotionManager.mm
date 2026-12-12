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

#import "DRMotionManager.h"

#if TARGET_OS_IPHONE

#import <CoreMotion/CoreMotion.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRMotionManager {
  CMMotionManager *_motionManager;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _motionManager = [CMMotionManager new];

  return self;
}

- (void)setShouldCapture:(BOOL)shouldCapture
{
  if (_shouldCapture == shouldCapture) {
    return;
  }

  _shouldCapture = shouldCapture;

  if (shouldCapture) {
    [_motionManager startAccelerometerUpdates];
    [_motionManager startGyroUpdates];
  } else {
    [_motionManager stopAccelerometerUpdates];
    [_motionManager stopGyroUpdates];
  }
}

- (diamond::engine::RendererMotionInfo)motionInfo
{
  auto accelData = _motionManager.accelerometerData;
  CMAcceleration accel = accelData.acceleration;

  auto gyroData = _motionManager.gyroData;
  CMRotationRate rotationRate = gyroData.rotationRate;

  return {
    .hasAccelerationData = (bool)_motionManager.isAccelerometerActive,
    .acceleration = {accel.x, accel.y, accel.z},

    .hasRotationData = (bool)_motionManager.isGyroActive,
    .rotationRate = {rotationRate.x, rotationRate.y, rotationRate.z},
  };
}

@end

NS_ASSUME_NONNULL_END

#else

NS_ASSUME_NONNULL_BEGIN

@implementation DRMotionManager

- (diamond::engine::RendererMotionInfo)motionInfo
{
  return {};
}

@end

NS_ASSUME_NONNULL_END

#endif
