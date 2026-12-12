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

#import "DECommonPatches.h"

#import <Common/DPlatforms.h>

NS_ASSUME_NONNULL_BEGIN

D_EXTERN BOOL DEPatchPrototypeIsVirtualSublayer(NSString *prototype)
{
  return [prototype hasPrefix:DEPatchPrototypeVirtualSublayerPrefix];
}

D_EXTERN NSArray<NSString *> *DEPatchPrototypeScreens()
{
  // NOTE: Add all new screen prototypes here!
  static NSArray<NSString *> *screenPrototypes;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    screenPrototypes = @[
      DEPatchPrototypeScreeniOS,
      DEPatchPrototypeScreenAndroid,
      DEPatchPrototypeScreenDesktop,
      DEPatchPrototypeScreenTest,
    ];
  });
  return screenPrototypes;
}

D_EXTERN NSString *DEPatchPrototypeScreenForPlatform(NSString *platform)
{
  if ([platform isEqualToString:DRPlatformiOS]) {
    return DEPatchPrototypeScreeniOS;
  } else if ([platform isEqualToString:DRPlatformAndroid]) {
    return DEPatchPrototypeScreenAndroid;
  }

  // Default to desktop for all other devices/platforms
  return DEPatchPrototypeScreenDesktop;
}

D_EXTERN BOOL DEPatchPrototypeLocalComponent(NSString *prototype)
{
  return [prototype hasPrefix:DEPatchPrototypeLocalComponentPrefix];
}

D_EXTERN BOOL DEPatchPrototypeIsCombiner(NSString *prototype)
{
  return [prototype isEqualToString:DEPatchPrototypeCombiner];
}

D_EXTERN BOOL DEPatchPrototypeIsLayerBinding(NSString *prototype)
{
  return [prototype isEqualToString:DEPatchPrototypeLayerBinding];
}

NS_ASSUME_NONNULL_END
