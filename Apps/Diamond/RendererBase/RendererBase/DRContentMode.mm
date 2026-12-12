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

#import "DRContentMode.h"

#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/foundation/content_mode.h>

NSString *DRContentModeToContentsGravity(diamond::engine::ContentMode contentMode)
{
  NSString *contentsGravity = nil;
  switch (contentMode) {
    case diamond::engine::ContentMode::RESIZE_ASPECT:
      contentsGravity = kCAGravityResizeAspect;
      break;
    case diamond::engine::ContentMode::RESIZE_ASPECT_FILL:
      contentsGravity = kCAGravityResizeAspectFill;
      break;
    case diamond::engine::ContentMode::RESIZE:
    case diamond::engine::ContentMode::TILE:
    default:
      contentsGravity = kCAGravityResize;
      break;
  }
  return contentsGravity;
}

NSString *DRContentModeToVideoGravity(diamond::engine::ContentMode contentMode)
{
  NSString *videoGravity = nil;
  switch (contentMode) {
    case diamond::engine::ContentMode::RESIZE_ASPECT:
      videoGravity = AVLayerVideoGravityResizeAspect;
      break;
    case diamond::engine::ContentMode::RESIZE_ASPECT_FILL:
      videoGravity = AVLayerVideoGravityResizeAspectFill;
      break;
    case diamond::engine::ContentMode::RESIZE:
    case diamond::engine::ContentMode::TILE:
    default:
      videoGravity = AVLayerVideoGravityResize;
      break;
  }
  return videoGravity;
}

CGRect DRAspectFitRectFromSize(CGSize naturalSize, CGSize targetSize)
{
  return diamond::toCGRect(
    diamond::foundation::aspectFitRectFromSize(diamond::fromCGSize(naturalSize), diamond::fromCGSize(targetSize)));
}

CGRect DRRectFromSizeWithContentMode(CGSize naturalSize, CGSize targetSize, diamond::engine::ContentMode contentMode)
{
  return diamond::toCGRect(diamond::foundation::rectFromSizeWithContentMode(
    diamond::fromCGSize(naturalSize), diamond::fromCGSize(targetSize), contentMode));
}
