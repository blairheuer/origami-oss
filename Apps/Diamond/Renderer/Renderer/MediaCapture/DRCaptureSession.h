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

#import <optional>

#import <AVFoundation/AVFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <RendererBase/DRIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/renderer_capture.h>

@class AVCaptureDevice;

NS_ASSUME_NONNULL_BEGIN

@protocol DRCaptureSessionDelegate <NSObject>

- (void)videoSampleBuffer:(CMSampleBufferRef)sampleBuffer
               fromOutput:(AVCaptureVideoDataOutput *)output
                   camera:(diamond::engine::CameraType)camera
               connection:(AVCaptureConnection *)connection;

- (void)audioSampleBuffer:(CMSampleBufferRef)sampleBuffer
               fromOutput:(nullable AVCaptureAudioDataOutput *)output
               connection:(nullable AVCaptureConnection *)connection;

@end

@interface DRCaptureSession : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSampleBufferQueue:(dispatch_queue_t)sampleBufferQueue NS_DESIGNATED_INITIALIZER;

- (void)updateSessionWithMediaCaptures:(diamond::engine::MediaCaptures)mediaCaptures;

- (void)updateSessionWithDeviceAvailability:(AVCaptureDevice *)device;

- (void)shutdown;

@property (nonatomic, weak) id<DRCaptureSessionDelegate> delegate;

- (CGSize)videoSizeFromCamera:(diamond::engine::CameraType)cameraType;
- (BOOL)videoEnableForCamera:(diamond::engine::CameraType)cameraType;
- (BOOL)anyCameraEnabled;
- (BOOL)rearAndFrontCameraEnabled;
- (std::optional<DRIdentifier>)errorStream;
- (diamond::engine::CameraType)cameraSwap:(diamond::engine::MediaCaptures)mediaCaptures;
- (BOOL)isCameraAvailable:(diamond::engine::CameraType)cameraType;

@property (nonatomic, readonly) BOOL audioEnabled;

@end

NS_ASSUME_NONNULL_END
