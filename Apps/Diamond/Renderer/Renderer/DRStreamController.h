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

#include <memory>

#import <CoreImage/CoreImage.h>
#import <Foundation/Foundation.h>

#import <RendererBase/DRIdentifier.h>

namespace diamond::media {
class DRPixelBuffer;
}

namespace diamond::client::worldtracking {
class IWorldTrackingManager;
}

NS_ASSUME_NONNULL_BEGIN

@class DRMediaCapture;
@protocol DRMediaManager;

/// This Controller is responsible for handling the stream identifiers
/// that can come from cameras and connected devices
/// It provides the methods to determine the type of stream and also
/// the images from a particular stream

D_FINAL_CLASS
@interface DRStreamController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMediaCapture:(nullable DRMediaCapture *)mediaCapture
                        mediaManager:(nullable id<DRMediaManager>)mediaManager
                worldTrackingManager:
                  (std::shared_ptr<diamond::client::worldtracking::IWorldTrackingManager>)worldTrackingManager
  NS_DESIGNATED_INITIALIZER;

#pragma mark - Determine the type of Stream

- (BOOL)isStream:(DRIdentifier)streamID;

- (BOOL)isErrorStream:(DRIdentifier)streamID;

- (BOOL)isCameraStream:(DRIdentifier)streamID;

- (BOOL)isWorldTrackingCameraStream:(DRIdentifier)streamID;

/// Updates the world tracking manager's viewport size for projection calculations.
- (void)setWorldTrackingViewportSize:(CGSize)size;

#pragma mark - Images

- (nullable CIImage *)coreImageFromStreamID:(DRIdentifier)streamID;

/// Return the pixel buffer image corresponding to a particular stream identifier
- (std::shared_ptr<diamond::media::DRPixelBuffer>)pixelBufferFromStream:(DRIdentifier)streamID;

@end

NS_ASSUME_NONNULL_END
