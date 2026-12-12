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

#import "DRMediaAuthorizationManager.h"

#import <AVFoundation/AVFoundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <folly/container/F14Map.h>

@implementation DRMediaAuthorizationManager {
  folly::F14FastMap<DRMediaDevice, DRMediaAuthorizationStatus> _deviceAuthorizationStatus;
  BOOL _deviceAuthorizationStatusInitialized;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  // Initialize statuses to undetermined.
  _deviceAuthorizationStatus = {
    {DRMediaDeviceCamera, DRMediaAuthorizationStatusUndetermined},
    {DRMediaDeviceMicrophone, DRMediaAuthorizationStatusUndetermined},
  };

  return self;
}

- (void)requestAccessForDevice:(DRMediaDevice)device
{
  // Make sure we have loaded current status before updating anything.
  [self _ensureInitialAuthorizationStatus];

  [AVCaptureDevice requestAccessForMediaType:mediaTypeForDevice(device)
                           completionHandler:^(BOOL granted) {
                             DRMediaAuthorizationStatus status = DRMediaAuthorizationStatusUndetermined;
                             if (granted) {
                               status = DRMediaAuthorizationStatusAllowed;
                             } else {
                               status = DRMediaAuthorizationStatusDenied;
                             }
                             self->_deviceAuthorizationStatus[device] = status;
                           }];
}

- (DRMediaAuthorizationStatus)authorizationStatusForDevice:(DRMediaDevice)device
{
  // Make sure we have loaded current status before checking anything.
  [self _ensureInitialAuthorizationStatus];

  const auto &it = _deviceAuthorizationStatus.find(device);
  if (it == _deviceAuthorizationStatus.end()) {
    return DRMediaAuthorizationStatusUndetermined;
  }
  return it->second;
}

- (BOOL)deviceIsAuthorized:(DRMediaDevice)device
{
  return [self authorizationStatusForDevice:device] == DRMediaAuthorizationStatusAllowed;
}

#pragma mark - Helpers

NS_INLINE AVMediaType mediaTypeForDevice(DRMediaDevice device)
{
  switch (device) {
    case DRMediaDeviceCamera:
      return AVMediaTypeVideo;
    case DRMediaDeviceMicrophone:
      return AVMediaTypeAudio;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DRMediaDevice, device);
  }
}

- (void)_ensureInitialAuthorizationStatus
{
  if (_deviceAuthorizationStatusInitialized) {
    return;
  }
  _deviceAuthorizationStatusInitialized = YES;

  const auto checkFn = [&](DRMediaDevice device, AVMediaType mediaType) {
    if ([self authorizationStatusForDevice:device] == DRMediaAuthorizationStatusUndetermined) {
      AVAuthorizationStatus status = [AVCaptureDevice authorizationStatusForMediaType:mediaType];
      switch (status) {
        case AVAuthorizationStatusAuthorized:
          _deviceAuthorizationStatus[device] = DRMediaAuthorizationStatusAllowed;
          break;
        case AVAuthorizationStatusDenied:
          _deviceAuthorizationStatus[device] = DRMediaAuthorizationStatusDenied;
          break;
        case AVAuthorizationStatusRestricted:
          _deviceAuthorizationStatus[device] = DRMediaAuthorizationStatusDenied;
          break;
        case AVAuthorizationStatusNotDetermined:
          _deviceAuthorizationStatus[device] = DRMediaAuthorizationStatusUndetermined;
          break;
        default:
          break;
      }
    }
  };

  checkFn(DRMediaDeviceCamera, mediaTypeForDevice(DRMediaDeviceCamera));
  checkFn(DRMediaDeviceMicrophone, mediaTypeForDevice(DRMediaDeviceMicrophone));
}

@end
