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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DRMediaAuthorizationStatus) {
  DRMediaAuthorizationStatusUndetermined,
  DRMediaAuthorizationStatusDenied, /* We don't care if it's denied or restricted by parental controls etc. */
  DRMediaAuthorizationStatusAllowed,
};

typedef NS_ENUM(NSUInteger, DRMediaDevice) {
  DRMediaDeviceCamera,
  DRMediaDeviceMicrophone,
};

/**
 Helps abstract some of the AVFoundation Authorization APIs to make it easier to support multiple platform versions
 */
@interface DRMediaAuthorizationManager : NSObject

- (void)requestAccessForDevice:(DRMediaDevice)device;
- (DRMediaAuthorizationStatus)authorizationStatusForDevice:(DRMediaDevice)device;
- (BOOL)deviceIsAuthorized:(DRMediaDevice)device;

@end

NS_ASSUME_NONNULL_END
