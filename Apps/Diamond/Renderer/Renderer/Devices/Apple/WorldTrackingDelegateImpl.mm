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

#include "WorldTrackingDelegateImpl.h"

#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

namespace diamond::client::worldtracking::apple {
WorldTrackingDelegateImpl::WorldTrackingDelegateImpl(id<WorldTrackingDelegateImplDelegate> delegate)
  : delegate_(delegate)
{
}

void WorldTrackingDelegateImpl::capturedImageData(const std::vector<uint8_t> &imageData,
                                                  float width,
                                                  float height,
                                                  const diamond::engine::PatchIndexPath &recorderPath,
                                                  uint16_t captureRequestNum)
{
  NSData *data = [NSData dataWithBytes:imageData.data() length:imageData.size()];
  CGSize imageSize = CGSizeMake(width, height);
  [delegate_ onCapturedImageData:data
                       imageSize:imageSize
                    recorderPath:recorderPath
               captureRequestNum:captureRequestNum];
}
} // namespace diamond::client::worldtracking::apple

NS_ASSUME_NONNULL_END
