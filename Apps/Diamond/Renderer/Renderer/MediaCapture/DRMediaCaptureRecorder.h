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
#import <Foundation/Foundation.h>

#import <Renderer/DRMediaCaptureRecorderDelegate.h>
#import <RendererBase/DRDefines.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/audio_streaming_info.h>
#import <diamond/foundation/renderer_capture.h>

@class DRMediaCapture;

@interface DRMediaCaptureRecorder
  : NSObject <AVCaptureAudioDataOutputSampleBufferDelegate, AVCaptureVideoDataOutputSampleBufferDelegate>

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, assign) diamond::engine::PatchIndexPath recorderPath;

@property (nonatomic, readonly, assign) diamond::engine::RecorderType type;
@property (nonatomic, readonly, assign) diamond::engine::CameraType cameraType;
@property (nonatomic, readonly, assign) diamond::engine::CameraQuality quality;
@property (nonatomic, readonly, assign) diamond::engine::AudioStreamingFormat desiredOutputAudioFormat;

@property (nonatomic, weak) id<DRMediaCaptureRecorderDelegate> delegate;

@property (nonatomic, readwrite, assign) BOOL enabled;
@property (nonatomic, readonly, assign) BOOL wantsToBeEnabled;
@property (nonatomic, readonly, assign) BOOL recording;

@property (nonatomic, readonly, assign) std::optional<diamond::engine::AudioMeteringInfo> audioMeteringInfo;
@property (nonatomic, readonly, assign) std::optional<diamond::engine::AudioStreamingInfo> audioStreamingInfo;

@property (nonatomic, readonly, assign) BOOL wantsAudioData;
@property (nonatomic, readonly, assign) BOOL wantsVideoData;

- (instancetype)initWithSettings:(const diamond::engine::CaptureSettings &)settings
                consistencyQueue:(dispatch_queue_t)consistencyQueue;

// Returns whether the update would cause a new camera to become active for this recorder.
- (BOOL)updateConfigWithSettings:(const diamond::engine::CaptureSettings &)settings;

- (void)updateCapturesWithSettings:(const diamond::engine::CaptureSettings &)settings
                      mediaCapture:(DRMediaCapture *)mediaCapture;

- (BOOL)enabledWhenVideoEnabled:(BOOL)videoEnabled audioEnabled:(BOOL)audioEnabled;

/// Resets the internal state. Needed when refreshing the prototype.
- (void)reset;

@end
