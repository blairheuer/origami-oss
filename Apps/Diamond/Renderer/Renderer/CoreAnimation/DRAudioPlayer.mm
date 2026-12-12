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

#import "DRAudioPlayer.h"

#import <iostream>
#import <vector>

#import <AVFoundation/AVFoundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/AVAudioEngine+DEAudioMetering.h>
#import <Utils/DEFFTAnalyzer.h>
#import <Utils/DSetterDefines.h>

using namespace diamond::audio;

@implementation DRAudioPlayer {
  NSURL *_soundURL;

  BOOL _lastPlay;
  BOOL _lastLoop;
  BOOL _lastReset;
  BOOL _audioEngineHasChanged;
  BOOL _metering;
  BOOL _hasFinishedPlaying;

  // AVAudioEngine
  AVAudioPlayerNodeBufferOptions _scheduledOptions;
  AVAudioFile *_file;
  AVAudioPCMBuffer *_buffer;
  AVAudioEngine *_engine;
  AVAudioPlayerNode *_player;
  AVAudioUnitTimePitch *_pitch;

  id _notificationObserver;

  std::unique_ptr<DEFFTAnalyzer> _fftAnalyzer;
  BOOL _installedTapOnBus;

  NSTimeInterval _playerTimeAtLastPlay;
}

- (instancetype)initWithResourceId:(diamond::engine::ID)resourceId

                          soundURL:(NSURL *)soundURL
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _resourceIdentifier = resourceId;
  _soundURL = soundURL;

  _fftAnalyzer = std::make_unique<DEFFTAnalyzer>();
  _installedTapOnBus = NO;
  _metering = NO;

  [self _reset];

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
  if (reset) {
    [self _reset];
  }

  [self _updateAudioEngineWithSoundSettings:settings enabled:enabled needsAudioMetering:needsAudioMetering];

  _updatedFrameNumber = frameNumber;
}

- (void)_reset
{
  _lastPlay = NO;
  _lastLoop = NO;
  _lastReset = NO;
  _playerTimeAtLastPlay = 0.;
  _currentTime = 0.;
  _hasFinishedPlaying = NO;

  [self _setupAudioEngine];

  [self _setEnableMetering:NO];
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

- (void)_setupAudioEngine
{
  // We have to load the file in a buffer in order to loop it.
  _file = [[AVAudioFile alloc] initForReading:_soundURL error:nil];
  if (!_file) {
    // Something this happens after the document has closed but callback blocks from the engine are still being processed, even after the cached
    // files for resources have been removed.
    DEReportWarning(@"Unable to create AVAudioFile from URL.");
    _duration = 0;
    return;
  }
  _buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:_file.processingFormat
                                          frameCapacity:(AVAudioFrameCount)_file.length];
  _file.framePosition = 0; // reset to make sure we always read the full file into the buffer
  [_file readIntoBuffer:_buffer error:nil];

  // Compute duration when file changes
  const auto sampleRate = _file.processingFormat.sampleRate;
  if (sampleRate > 0) {
    _duration = static_cast<double>(_file.length) / sampleRate;
  } else {
    _duration = 0.;
  }

  [self _configureAudioEngine];
}

- (void)_configureAudioEngine
{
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
  [_engine connect:_player to:_pitch format:_file.processingFormat];
  [_engine connect:_pitch to:_engine.mainMixerNode format:_file.processingFormat];

  [_player scheduleBuffer:_buffer atTime:nil options:0 completionHandler:nil];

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
      AVAudioPlayerNodeBufferOptions options = AVAudioPlayerNodeBufferInterrupts;

      if (_lastLoop) {
        options |= AVAudioPlayerNodeBufferLoops; // loop if desired
      }

      _scheduledOptions = options;

      // We are playing again, so reset player time now.
      _playerTimeAtLastPlay = self.playerTime;

      // When the scheduled buffer finishes, we should clear the scheduled options, so that we can know
      // later that there is nothing to continue.
      [_player scheduleBuffer:_buffer
                       atTime:nil
                      options:options
            completionHandler:^{
              auto strongSelf = weakSelf;
              if (!strongSelf) {
                return;
              }
              if (strongSelf->_scheduledOptions == options) {
                strongSelf->_scheduledOptions = 0;
              }
            }];

      [self _play];
    }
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
  if (!_file) {
    // This is a failed audio player that couldn't load the file
    return;
  }

  // If the Renderer is not running pause the playback and don't process the settings.
  if (!enabled) {
    [self _pause];
    return;
  } else if (!_player.isPlaying && enabled && settings.play) {
    // When the renderer becomes enabled again, play the audio (if play is on), but only if it hasn't finished playing
    // or is being looped.
    if (_lastLoop || !_hasFinishedPlaying) {
      [self _play];
    }
  }

  [self _setEnableMetering:enabled && needsAudioMetering && settings.play];

  _engine.mainMixerNode.outputVolume = static_cast<float>(settings.volume);

  _player.pan = static_cast<float>(settings.pan);

  _pitch.pitch = static_cast<float>(settings.pitch);
  _pitch.rate = static_cast<float>(settings.rate);

  const BOOL resetRising = !_lastReset && settings.reset;
  const BOOL playRising = !_lastPlay && settings.play;
  const BOOL playFalling = _lastPlay && !settings.play;
  const BOOL stillPlaying = _lastPlay && !playFalling;

  if (resetRising) {
    [self _reset];
  }

  const BOOL loopRising = !_lastLoop && settings.loop;
  const BOOL playOnReset = resetRising && stillPlaying;

  if (loopRising || playRising || playOnReset) {
    _hasFinishedPlaying = NO;
  }

  if (loopRising) {
    const AVAudioPlayerNodeBufferOptions options = AVAudioPlayerNodeBufferLoops;
    [_player scheduleBuffer:_buffer atTime:nil options:options completionHandler:NULL];
  }

  if (playRising || playOnReset) {
    AVAudioPlayerNodeBufferOptions options = AVAudioPlayerNodeBufferInterrupts;

    if (_lastLoop || loopRising) {
      options |= AVAudioPlayerNodeBufferLoops; // loop if desired
    }

    // If the there is nothing scheduled (which would be indicated by _scheduledOptions being zero), the
    // scheduled options has changed, or we are forcing a reset, then we will have a to schedule playback.
    // Otherwise, we will just continue whatever was already scheduled.
    if (_scheduledOptions != options || playOnReset) {
      // We are playing again, so reset player time now before pausing.
      _playerTimeAtLastPlay = self.playerTime;

      [self _pause];

      _scheduledOptions = options;

      // When the scheduled buffer finishes, we should clear the scheduled options, so that we can know
      // later that there is nothing to continue.
      auto __weak weakSelf = self;
      [_player scheduleBuffer:_buffer
                       atTime:nil
                      options:options
            completionHandler:^{
              auto strongSelf = weakSelf;
              if (!strongSelf) {
                return;
              }
              if (strongSelf->_scheduledOptions == options) {
                strongSelf->_scheduledOptions = 0;
              }
            }];
    }

    [self _play];
  } else if (playFalling) {
    [self _pause];
  }

  AVAudioIONode *const mainMixerNode =
    (AVAudioIONode *)([_engine.mainMixerNode respondsToSelector:@selector(audioUnit)] ? _engine.mainMixerNode : nil);
  if (_player.playing && (mainMixerNode != nil) && needsAudioMetering) {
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

  // Update current time, but persist previous time if done.
  if (_player.isPlaying) {
    const NSTimeInterval currentTime = self.playerTime - _playerTimeAtLastPlay;
    if (_lastLoop || loopRising) {
      _currentTime = std::max(0., std::fmod(currentTime, _duration));
    } else {
      // When loop is disabled while the sound is being played.
      // we do our best effort to try to complete that loop and then end it.
      // Since this Audio API doesn't have a reliable way to do this we try to check if the time is
      // within a tolerance range to detect when it has reached the end of the loop.
      constexpr NSTimeInterval kTolerance = 1. / 60.;
      _currentTime = std::max(0., std::fmod(currentTime, _duration));
      if (currentTime >= _duration || (_duration - currentTime) <= kTolerance) {
        if (std::abs(_currentTime - _duration) <= kTolerance || _currentTime <= kTolerance) {
          [self _reset];
          _hasFinishedPlaying = YES;
        }
      }
    }
  }

  _lastPlay = settings.play;
  _lastLoop = settings.loop;
  _lastReset = settings.reset;
}

/// Returns the time of the player, which does not reset when it starts playing the sound,
/// but rather keeps increasing whenever any playback happens.
- (NSTimeInterval)playerTime
{
  AVAudioTime *const nodeTime = _player.lastRenderTime;
  if (!nodeTime.hostTimeValid && !nodeTime.sampleTimeValid) {
    return 0.;
  }
  AVAudioTime *const playerTime = [_player playerTimeForNodeTime:nodeTime];
  const NSTimeInterval sampleRate = playerTime.sampleRate;
  const NSTimeInterval currentTime = sampleRate > 0. ? ((NSTimeInterval)playerTime.sampleTime / sampleRate) : 0.;
  // This can be slightly negative somehow, so make sure greater than zero
  return std::max(0., currentTime);
}

#pragma mark - Misc

- (NSString *)description
{
  return [NSString stringWithFormat:@"<DRAVAudioPlayer: %p, resource:%llu>", self, _resourceIdentifier];
}

@end
