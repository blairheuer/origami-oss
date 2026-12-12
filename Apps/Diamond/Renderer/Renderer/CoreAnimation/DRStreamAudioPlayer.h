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

#import <RendererBase/DRDefines.h>
#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/audio_streaming_info.h>
#import <diamond/foundation/render_sound_generated.h>

using diamond::engine::SoundSettings;

@interface DRStreamAudioPlayer : NSObject

@property (nonatomic, readonly, assign) NSInteger updatedFrameNumber;

@property (nonatomic, readonly, assign) std::optional<diamond::engine::AudioMeteringInfo> audioMeteringInfo;

@property (nonatomic, readonly, assign) std::optional<diamond::engine::AudioStreamingInfo> audioStreamingInfo;

- (void)updateSoundSettings:(const SoundSettings &)settings
                    enabled:(BOOL)enabled
            withFrameNumber:(NSInteger)frameNumber
         needsAudioMetering:(BOOL)needsAudioMetering
                      reset:(BOOL)reset;

@end
