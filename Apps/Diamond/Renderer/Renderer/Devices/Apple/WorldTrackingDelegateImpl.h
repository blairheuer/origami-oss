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

#pragma once

#import <Foundation/Foundation.h>

#import <DeviceClient/worldtracking/IWorldTrackingManagerDelegate.h>

NS_ASSUME_NONNULL_BEGIN

@protocol WorldTrackingDelegateImplDelegate <NSObject>

- (void)onCapturedImageData:(NSData *)imageData
                  imageSize:(CGSize)imageSize
               recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
          captureRequestNum:(uint16_t)captureRequestNum;

@end

namespace diamond::client::worldtracking::apple {
// This class is a temporary wrapper to allow Objective-C to receive
// IWorldTrackingManagerDelegate callbacks. This is needed because
// DREvaluator is still in Objective-C. Once DREvaluator is converted
// to C++, we can use IWorldTrackingManagerDelegate directly.
class WorldTrackingDelegateImpl final : public IWorldTrackingManagerDelegate {
public:
  explicit WorldTrackingDelegateImpl(id<WorldTrackingDelegateImplDelegate>);

  void capturedImageData(const std::vector<uint8_t> &imageData,
                         float width,
                         float height,
                         const diamond::engine::PatchIndexPath &recorderPath,
                         uint16_t captureRequestNum) override;

private:
  __weak id<WorldTrackingDelegateImplDelegate> delegate_;
};
} // namespace diamond::client::worldtracking::apple

NS_ASSUME_NONNULL_END
