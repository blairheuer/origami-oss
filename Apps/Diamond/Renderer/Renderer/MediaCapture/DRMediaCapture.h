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

#import <CoreImage/CoreImage.h>
#import <Foundation/Foundation.h>

#import <Renderer/DRMediaCaptureDelegate.h>
#import <RendererBase/DRDefines.h>
#import <RendererBase/DRIdentifier.h>
#import <diamond/foundation/renderer_capture.h>

#define ENABLE_MEDIA_CAPTURE_LOGGING 0

#if ENABLE_MEDIA_CAPTURE_LOGGING
#define DRMediaCaptureLog(...) NSLog(__VA_ARGS__)
#else
#define DRMediaCaptureLog(...)
#endif

@class CIImage;

namespace diamond::media {
class DRPixelBuffer;
}

@interface DRMediaCapture : NSObject

@property (nonatomic, weak) id<DRMediaCaptureDelegate> delegate;

- (CGSize)videoSizeFromCamera:(diamond::engine::CameraType)cameraType;

- (CIImage *)lastCoreImageFromStreamID:(DRIdentifier)streamID;
- (std::shared_ptr<diamond::media::DRPixelBuffer>)lastPixelBufferFromStreamID:(DRIdentifier)streamID;

- (CGImageRef)lastImageFromCameraType:(diamond::engine::CameraType)cameraType CF_RETURNS_RETAINED;
- (CIImage *)lastCoreImageFromCameraType:(diamond::engine::CameraType)cameraType;
- (std::shared_ptr<diamond::media::DRPixelBuffer>)lastPixelBufferFromCameraType:(diamond::engine::CameraType)cameraType;

- (void)updateWithMediaCaptures:(diamond::engine::MediaCaptures)mediaCaptures;

/*
 Shutdown triggers an asynchronous operation, so this must be done before dealloc
 is called. It is safe to release this object immediately after shutdown is called.
 */
- (void)shutdown;

/// Resets the some internal state on the MediaCapture, needed when refreshing the prototype.
- (void)reset;

@end
