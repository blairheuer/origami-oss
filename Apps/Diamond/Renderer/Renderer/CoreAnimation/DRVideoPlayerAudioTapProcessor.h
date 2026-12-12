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

#import <Utils/DDefines.h>
#import <diamond/foundation/audio_metering_info.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DRVideoPlayerAudioTapProcessor : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPlayer:(AVPlayer *)player NS_DESIGNATED_INITIALIZER;

@property (nonatomic, assign) BOOL meteringEnabled;

@property (nonatomic, readonly) std::optional<diamond::engine::AudioMeteringInfo> audioMeteringInfo;

@end

NS_ASSUME_NONNULL_END
