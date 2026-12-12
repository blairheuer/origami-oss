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

#import "DRStreamAudioPlayer.h"

#import <iostream>
#import <mutex>
#import <vector>

#import <AVFoundation/AVFoundation.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/AVAudioEngine+DEAudioMetering.h>
#import <Utils/DEFFTAnalyzer.h>
#import <Utils/DSetterDefines.h>
#include <diamond/core/url.h>

#import "AVAudioPCMBuffer+Convert.h"

using namespace diamond::audio;

@implementation DRStreamAudioPlayer {
  diamond::engine::RawData _stream;

  std::unique_ptr<DEFFTAnalyzer> _fftAnalyzer;

  BOOL _lastPlay;
  BOOL _audioEngineHasChanged;
  BOOL _metering;
  BOOL _hasFinishedPlaying;

  // AVAudioEngine
  AVAudioEngine *_engine;
  AVAudioPlayerNode *_player;
  AVAudioUnitTimePitch *_pitch;

  id _notificationObserver;

  BOOL _installedTapOnBus;

  std::recursive_mutex _buffersMutex;
  NSMutableArray<AVAudioPCMBuffer *> *_buffers;
  AVAudioFormat *_bufferFormat;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _fftAnalyzer = std::make_unique<DEFFTAnalyzer>();
  _installedTapOnBus = NO;
  _metering = NO;
  _buffers = [NSMutableArray new];

  return self;
}

- (void)dealloc
{
  if (_installedTapOnBus) {
    [_engine.mainMixerNode removeTapOnBus:0];
  }
}

- (void)updateSoundSettings:(const SoundSettings &)settings
                    enabled:(BOOL)enabled
            withFrameNumber:(NSInteger)frameNumber
         needsAudioMetering:(BOOL)needsAudioMetering
                      reset:(BOOL)reset
{
  if (settings.play) {
    _stream = settings.rawData;
    AVAudioFormat *streamFormat = [self _audioStreamingFormatToAVAudioFormat:settings.format];
    [self _setupAudioBufferWithFormat:streamFormat];
  }

  [self _updateAudioEngineWithSoundSettings:settings enabled:enabled needsAudioMetering:needsAudioMetering];

  _updatedFrameNumber = frameNumber;
}

- (void)_play
{
  [_player play];
}

- (void)_pause
{
  [_player pause];
  [self _setEnableMetering:NO];
}

#pragma mark - AVAudioEngine

- (void)_setupAudioBufferWithFormat:(AVAudioFormat *)streamFormat
{
  AVAudioPCMBuffer *buffer = nil;

  if (_stream.getLength() == 0) {
    // Nothing to setup if no stream data.
  } else if (streamFormat.commonFormat == AVAudioPCMFormatFloat32) {
    const AVAudioFrameCount frameCount = _stream.getLength() / sizeof(Float32);
    buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:streamFormat frameCapacity:frameCount];
    if (buffer) {
      buffer.frameLength = frameCount;
      if (buffer.floatChannelData != nil && buffer.floatChannelData[0] != nil) {
        memcpy(buffer.floatChannelData[0], _stream.getData(), _stream.getLength());
      }
    }
  } else if (streamFormat.commonFormat == AVAudioPCMFormatFloat64) {
    const AVAudioFrameCount frameCount = _stream.getLength() / sizeof(Float64);
    buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:streamFormat frameCapacity:frameCount];
    if (buffer) {
      buffer.frameLength = frameCount;
      if (buffer.floatChannelData != nil && buffer.floatChannelData[0] != nil) {
        memcpy(buffer.floatChannelData[0], _stream.getData(), _stream.getLength());
      }
    }
  } else if (streamFormat.commonFormat == AVAudioPCMFormatInt16) {
    const AVAudioFrameCount intFrameCount = _stream.getLength() / sizeof(SInt16);
    AVAudioPCMBuffer *intbuffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:streamFormat frameCapacity:intFrameCount];
    if (intbuffer) {
      intbuffer.frameLength = intFrameCount;
      if (intbuffer.int16ChannelData != nil && intbuffer.int16ChannelData[0] != nil) {
        memcpy(intbuffer.int16ChannelData[0], _stream.getData(), _stream.getLength());
      }
      // TODO: @catdematos
      // For some reason the audio engine doesn't crashes with Integer format, so we convert to Float here.
      AVAudioFormat *floatFormat = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:streamFormat.sampleRate
                                                                                  channels:streamFormat.channelCount];
      if (floatFormat) {
        std::unique_ptr<folly::IOBuf> ioBuf = [intbuffer rawDataWithFormat:floatFormat];
        if (ioBuf) {
          const AVAudioFrameCount frameCount = ioBuf->length() / sizeof(Float32);
          buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:floatFormat frameCapacity:frameCount];
          if (buffer) {
            buffer.frameLength = frameCount;
            if (buffer.floatChannelData != nil && buffer.floatChannelData[0] != nil) {
              memcpy(buffer.floatChannelData[0], ioBuf->data(), ioBuf->length());
            }
          }
        }
      }
    }
  } else if (streamFormat.commonFormat == AVAudioPCMFormatInt32) {
    const AVAudioFrameCount intFrameCount = _stream.getLength() / sizeof(SInt32);
    AVAudioPCMBuffer *intbuffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:streamFormat frameCapacity:intFrameCount];
    if (intbuffer) {
      intbuffer.frameLength = intFrameCount;
      if (intbuffer.int32ChannelData != nil && intbuffer.int32ChannelData[0] != nil) {
        memcpy(intbuffer.int32ChannelData[0], _stream.getData(), _stream.getLength());
      }
      // TODO: @catdematos
      // For some reason the audio engine doesn't crashes with Integer format, so we convert to Float here.
      AVAudioFormat *floatFormat = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:streamFormat.sampleRate
                                                                                  channels:streamFormat.channelCount];
      if (floatFormat) {
        std::unique_ptr<folly::IOBuf> ioBuf = [intbuffer rawDataWithFormat:floatFormat];
        if (ioBuf) {
          const AVAudioFrameCount frameCount = ioBuf->length() / sizeof(Float32);
          buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:floatFormat frameCapacity:frameCount];
          if (buffer) {
            buffer.frameLength = frameCount;
            if (buffer.floatChannelData != nil && buffer.floatChannelData[0] != nil) {
              memcpy(buffer.floatChannelData[0], ioBuf->data(), ioBuf->length());
            }
          }
        }
      }
    }
  }

  if (buffer) {
    std::lock_guard<std::recursive_mutex> lock(_buffersMutex);

    const BOOL formatChanged = buffer.format != _bufferFormat && ![buffer.format isEqual:_bufferFormat];
    if (formatChanged) {
      [_buffers removeAllObjects];
    }

    _bufferFormat = buffer.format;
    [_buffers addObject:buffer];

    // This needs to happen after we set up our buffer so that we can format the engine properly
    if (!_engine || formatChanged) {
      [self _configureAudioEngine];
    }

    // If there were not other buffers, then we need to start scheduling for this one.
    if (_buffers.count == 1) {
      [self _scheduleBuffer];
    }
  }
}

- (void)_configureAudioEngine
{
  std::lock_guard<std::recursive_mutex> lock(_buffersMutex);
  if (_buffers.count == 0) {
    return;
  }

  // If the engine has changed it's configuration we need to disconnect and detach everything.
  // Recreating instead, causes some crashes on macOS 10.12
  if (_engine) {
    [self _pause];
    [_engine disconnectNodeOutput:_player];
    [_engine disconnectNodeOutput:_pitch];
    [_engine detachNode:_player];
    [_engine detachNode:_pitch];
    [_engine reset];
  } else {
    _engine = [AVAudioEngine new];
  }

  _player = [AVAudioPlayerNode new];
  [_engine attachNode:_player];

  // We use this so we can adjust the pitch and rate.
  _pitch = [AVAudioUnitTimePitch new];
  [_engine attachNode:_pitch];

  // Our sound node graph should look like: [ SOUND ] -> [ PITCH/RATE ] -> [ OUTPUT ]
  [_engine connect:_player to:_pitch format:_bufferFormat];
  [_engine connect:_pitch to:_engine.mainMixerNode format:_bufferFormat];

  [_engine prepare];
  if (!_engine.running) {
    [_engine startAndReturnError:nil];
  }
  [_player prepareWithFrameCount:UINT32_MAX];

  auto __weak weakSelf = self;
  _notificationObserver = [[NSNotificationCenter defaultCenter]
    addObserverForName:AVAudioEngineConfigurationChangeNotification
                object:_engine
                 queue:[NSOperationQueue currentQueue]
            usingBlock:^(NSNotification *_Nonnull note) {
              auto strongSelf = weakSelf;
              if (!strongSelf) {
                return;
              }
              strongSelf->_audioEngineHasChanged = YES;
              if (strongSelf->_notificationObserver) {
                [[NSNotificationCenter defaultCenter] removeObserver:strongSelf->_notificationObserver];
              }
              [strongSelf _configureAudioEngine];
            }];

  if (_audioEngineHasChanged) {
    _audioEngineHasChanged = NO;
    if (_lastPlay) {
      // Stop to clear out everything scheduled and then play again.
      [_player stop];
      [self _play];
    }
  }
}

- (void)_scheduleBuffer
{
  std::lock_guard<std::recursive_mutex> lock(_buffersMutex);
  if (_buffers.count == 0) {
    return;
  }

  auto __weak weakSelf = self;
  [_player scheduleBuffer:_buffers.firstObject
        completionHandler:^{
          [weakSelf _scheduleBufferCompleted];
        }];
}

- (void)_scheduleBufferCompleted
{
  std::lock_guard<std::recursive_mutex> lock(_buffersMutex);
  if (_buffers.count == 0) {
    return;
  }

  // Remove the completed buffer and schedule again if we have more.
  [_buffers removeObjectAtIndex:0];
  if (_buffers.count > 0) {
    [self _scheduleBuffer];
  }
}

- (void)_setEnableMetering:(BOOL)metering
{
  DSetterReturnIfSameValue(_metering, metering);
  _metering = metering;
  _engine.de_meteringEnabled = metering;

  if (metering == NO) {
    if (_installedTapOnBus) {
      [_engine.mainMixerNode removeTapOnBus:0];
    }
    _installedTapOnBus = NO;
  }
}

- (void)_updateAudioEngineWithSoundSettings:(const SoundSettings &)settings
                                    enabled:(BOOL)enabled
                         needsAudioMetering:(BOOL)needsAudioMetering
{
  // If the Renderer is not running pause the playback and don't process the settings.
  if (!enabled) {
    [self _pause];
    return;
  } else if (!_player.isPlaying && enabled && settings.play) {
    // When the renderer becomes enabled again, play the audio (if play is on), but only if it hasn't finished playing.
    if (!_hasFinishedPlaying) {
      [self _play];
    }
  }

  [self _setEnableMetering:enabled && needsAudioMetering && settings.play];

  _engine.mainMixerNode.outputVolume = static_cast<float>(1.0);

  _player.pan = static_cast<float>(settings.pan);

  _pitch.pitch = static_cast<float>(settings.pitch);
  _pitch.rate = static_cast<float>(settings.rate);

  BOOL playRising = !_lastPlay && settings.play;
  BOOL playFalling = _lastPlay && !settings.play;

  if (playRising) {
    [self _play];
  } else if (playFalling) {
    [self _pause];
  }

  AVAudioIONode *mainMixerNode =
    (AVAudioIONode *)([_engine.mainMixerNode respondsToSelector:@selector(audioUnit)] ? _engine.mainMixerNode : nil);
  if (_player.playing && (mainMixerNode != nil) && needsAudioMetering && (mainMixerNode.audioUnit != nil)) {
    AudioUnitParameterValue peakPowerLevel;
    AudioUnitGetParameter(
      mainMixerNode.audioUnit, kMultiChannelMixerParam_PostPeakHoldLevel, kAudioUnitScope_Output, 0, &peakPowerLevel);

    AudioUnitParameterValue averagePowerLevel;
    AudioUnitGetParameter(
      mainMixerNode.audioUnit, kMultiChannelMixerParam_PostAveragePower, kAudioUnitScope_Output, 0, &averagePowerLevel);

    // FFT Analysis
    if (!_installedTapOnBus) {
      // We specify bus 0 as that's the first output bus where the sound will be.
      const UInt32 outputBus = 0;
      const UInt32 bufferSize = 8192;

      auto __weak weakSelf = self;
      [mainMixerNode installTapOnBus:outputBus
                          bufferSize:bufferSize
                              format:[mainMixerNode outputFormatForBus:outputBus]
                               block:^(AVAudioPCMBuffer *buffer, AVAudioTime *when) {
                                 auto strongSelf = weakSelf;
                                 if (strongSelf == nil) {
                                   return;
                                 }
                                 strongSelf->_fftAnalyzer->performFFTOnBuffer(nil, buffer);
                               }];

      _installedTapOnBus = YES;
    }

    _audioMeteringInfo = {
      .peakPowerLevel = peakPowerLevel,
      .averagePowerLevel = averagePowerLevel,
    };

    if (_installedTapOnBus) {
      if (!_fftAnalyzer->outputFFT.empty()) {
        _audioMeteringInfo->fftData = std::vector<Float32>(_fftAnalyzer->outputFFT);
      }
    }
  } else {
    _audioMeteringInfo = std::nullopt;
  }

  _lastPlay = settings.play;
}

#pragma mark - Misc

- (AVAudioFormat *)_audioStreamingFormatToAVAudioFormat:(const diamond::engine::AudioStreamingFormat)format
{
  AVAudioCommonFormat commonFormat =
    [AVAudioPCMBuffer stringToAVAudioCommonFormat:diamond::toNSString(format.sampleType)];

  AVAudioFormat *audioFormat =
    [[AVAudioFormat alloc] initWithCommonFormat:commonFormat
                                     sampleRate:format.sampleRate
                                       channels:format.channels
                                    interleaved:YES]; // To match what is commonly processed from the microphone
  return audioFormat;
}

@end
