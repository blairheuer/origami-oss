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

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <RendererBase/DRCALayerStorageProtocol.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/render_layer.h>
#import <diamond/foundation/types.h>

@class DRImage;
@protocol DRImageDetectorProtocol;

// Contains extra logic to adjust an AVPlayerLayer based on VideoSettings from the engine.
@interface DRAVPlayerLayer : AVPlayerLayer <DRCALayerStorageProtocol>

@property (nonatomic, strong) NSURL *videoURL;
@property (nonatomic, assign) diamond::engine::ID libraryAsset;
@property (nonatomic, assign) diamond::engine::PatchIndexPath associatedLayerPath;
@property (nonatomic, weak) id<DRImageDetectorProtocol> imageDetector;
@property (nonatomic, readonly) BOOL isReadyToPlay;

- (void)reset;
/**
 An Image with the current frame on the player

 @return DRImage with the snapshot of the video.
 */
- (DRImage *)snapshot;

- (void)updateVideoSettings:(const diamond::engine::VideoSettings &)settings
               audioEnabled:(BOOL)audioEnabled
                  isRunning:(BOOL)running
         needsAudioMetering:(BOOL)needsAudioMetering
                      reset:(BOOL)reset;
- (void)invalidate;
#pragma mark - Outputs

@property (nonatomic, readonly) CFTimeInterval currentTime;
@property (nonatomic, readonly) CFTimeInterval length;
@property (nonatomic, readonly) diamond::engine::FloatVec2 naturalSize;
@property (nonatomic, readonly, assign) std::optional<diamond::engine::AudioMeteringInfo> audioMeteringInfo;

@end
