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

#import "DRHeadphoneMotionManager.h"

#if TARGET_OS_IPHONE

#import <CoreMotion/CoreMotion.h>

#import <Renderer/DRCTScan.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRHeadphoneMotionManager () <CMHeadphoneMotionManagerDelegate>
@end

@implementation DRHeadphoneMotionManager {
  CMHeadphoneMotionManager *_headphoneMotionManager;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _headphonesConnected = NO;
  _headphoneMotionManager = [CMHeadphoneMotionManager new];
  _headphoneMotionManager.delegate = self;

  return self;
}

- (void)setShouldCapture:(BOOL)shouldCapture
{
  // Disable the motion manager for E2E testing, since the permission popup
  // obstructs tap testing.
  if (DRCTScanEnabled()) {
    return;
  }

  if (_shouldCapture == shouldCapture || !_headphoneMotionManager) {
    return;
  }

  _shouldCapture = shouldCapture;

  if (shouldCapture && _headphoneMotionManager.deviceMotionAvailable) {
    [_headphoneMotionManager startDeviceMotionUpdates];
  } else {
    [_headphoneMotionManager stopDeviceMotionUpdates];
  }
}

- (diamond::engine::RendererMotionInfo)motionInfo
{
  auto deviceMotion = _headphoneMotionManager.deviceMotion;

  // Get total acceleration on device
  CMAcceleration accel = (CMAcceleration) {deviceMotion.userAcceleration.x + deviceMotion.gravity.x,
                                           deviceMotion.userAcceleration.y + deviceMotion.gravity.y,
                                           deviceMotion.userAcceleration.z + deviceMotion.gravity.z};
  CMRotationRate rotationRate = deviceMotion.rotationRate;

  return {
    .hasAccelerationData = (bool)_headphoneMotionManager.deviceMotionActive,
    .acceleration = {accel.x, accel.y, accel.z},

    .hasRotationData = (bool)_headphoneMotionManager.deviceMotionActive,
    .rotationRate = {rotationRate.x, rotationRate.y, rotationRate.z},
  };
}

#pragma mark - CMHeadphoneMotionManagerDelegate

- (void)headphoneMotionManagerDidConnect:(CMHeadphoneMotionManager *)manager
{
  _headphonesConnected = YES;
}

- (void)headphoneMotionManagerDidDisconnect:(CMHeadphoneMotionManager *)manager
{
  _headphonesConnected = NO;
}

@end

NS_ASSUME_NONNULL_END

#else

NS_ASSUME_NONNULL_BEGIN

@implementation DRHeadphoneMotionManager

- (diamond::engine::RendererMotionInfo)motionInfo
{
  return {};
}

@end

NS_ASSUME_NONNULL_END

#endif
