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

#import "AVAudioEngine+DEAudioMetering.h"

NS_ASSUME_NONNULL_BEGIN

@implementation AVAudioEngine (DEAudioMetering)

- (void)setDe_meteringEnabled:(BOOL)de_meteringEnabled
{
  AVAudioIONode *mainMixerNode =
    (AVAudioIONode *)([self.mainMixerNode respondsToSelector:@selector(audioUnit)] ? self.mainMixerNode : nil);

  const UInt32 enabled = de_meteringEnabled ? 1 : 0;
  AudioUnitSetProperty(
    mainMixerNode.audioUnit, kAudioUnitProperty_MeteringMode, kAudioUnitScope_Output, 0, &enabled, sizeof(enabled));
}

- (BOOL)de_meteringEnabled
{
  AVAudioIONode *mainMixerNode =
    (AVAudioIONode *)([self.mainMixerNode respondsToSelector:@selector(audioUnit)] ? self.mainMixerNode : nil);

  UInt32 enabled = 0;
  UInt32 size;
  AudioUnitGetProperty(
    mainMixerNode.audioUnit, kAudioUnitProperty_MeteringMode, kAudioUnitScope_Output, 0, &enabled, &size);

  return (enabled == 1);
}

@end

NS_ASSUME_NONNULL_END
