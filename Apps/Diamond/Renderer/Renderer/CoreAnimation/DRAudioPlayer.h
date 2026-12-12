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

#import <Foundation/Foundation.h>

#import <RendererBase/DRDefines.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/render_sound_generated.h>

using diamond::engine::SoundSettings;

@interface DRAudioPlayer : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, assign) DRIdentifier resourceIdentifier;
@property (nonatomic, readonly, assign) NSInteger updatedFrameNumber;

@property (nonatomic, readonly, assign) std::optional<diamond::engine::AudioMeteringInfo> audioMeteringInfo;

/// The current playback time, in seconds.
@property (nonatomic, readonly, assign) NSTimeInterval currentTime;
/// The duration of the sound, in seconds.
@property (nonatomic, readonly, assign) NSTimeInterval duration;

- (instancetype)initWithResourceId:(diamond::engine::ID)resourceId soundURL:(NSURL *)soundURL;

- (void)updateSoundSettings:(const SoundSettings &)settings
                    enabled:(BOOL)enabled
            withFrameNumber:(NSInteger)frameNumber
         needsAudioMetering:(BOOL)needsAudioMetering
                      reset:(BOOL)reset;

@end
