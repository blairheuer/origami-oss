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

#import "DEShareServiceMetadata.h"

NSString *const kDESharingTagMadeInOrigami = @"madeinorigami";
NSString *const kDESharingTagMadeWithCanvas = @"madewithcanvas";

NSArray<NSString *> *DETagsForSharing(BOOL canvasEnabled, NSString *platform, NSString *deviceKey)
{
  NSMutableArray<NSString *> *tags = [NSMutableArray arrayWithObject:kDESharingTagMadeInOrigami];

  // Helper to mutate tags if a condition is met
  void (^pushIf)(NSString *, BOOL) = ^(NSString *tag, BOOL condition) {
    if (condition) {
      [tags addObject:tag];
    }
  };

  pushIf(kDESharingTagMadeWithCanvas, canvasEnabled);

  // Added device related information to tags.
  // This will allow us to filter by device and platform on pixelcloud.
  if (platform.length) {
    [tags addObject:platform];
  }

  if (deviceKey.length) {
    [tags addObject:deviceKey];
  }

  return tags;
}
