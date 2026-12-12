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

#import "DRAVPlayerLayer.h"

#import <algorithm>

#import <DEReportObjC/DEReportObjC.h>
#import <Renderer/DRPhotoLibrary.h>
#import <RendererBase/DRCALayerReuseKey.h>
#import <RendererBase/DRImage.h>
#import <Utils/CGImageHelpers.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/PatchIndexPath.h>

#import "DRAVPlayerItemCreator.h"
#import "DRImageDetector.h"
#import "DRVideoPlayerAudioTapProcessor.h"

#define ENABLE_VIDEO_PLAYBACK_LOGGING DEBUG

#if ENABLE_VIDEO_PLAYBACK_LOGGING
#define DEVideoPlaybackLog(...) NSLog(__VA_ARGS__)
#else
#define DEVideoPlaybackLog(...)
#endif

// This indicates the granularity per second for seeking. Apple recommends 600 as it is a multiple of
// the common 24, 25, and 30 FPS.
static const int32_t kPreferredTimeScale = 600;

// The amount of time we are allowed to be out of sync. Any skew above this amount will result in us
// taking action to get back in sync.
static const CGFloat kDefaultTolerance = 30.0 / 60.0;

// When we are scrubbing, make sure that we are no more than one renderer frame away from the desired
// time, since we seek accurately and want to allow seeking as close to what could possibly be
// displayed as possible. The video likely has a lower FPS, but the player will not have a problem
// with that.
static const CGFloat kScrubbingTolerance = 1.0 / 60.0;
static const CMTime kScrubbingToleranceCMTime = CMTimeMakeWithSeconds(kScrubbingTolerance, kPreferredTimeScale);

// The threshold under which we will adjust the player rate to get back in sync and over which we will
// seek to get back in sync. This is also the amount of time over which we will adjust playback to get
// back in sync.
static const CGFloat kDefaultSeekThreshold = 1.0;

// We sometimes have to adjust the playback to get back in sync with the engine, so this lets us know
// whether we are adjusting and which type of adjustment we are in (so we know when it is done).
typedef NS_ENUM(NSUInteger, DRAVPlayerLayerAdjustment) {
  DRAVPlayerLayerAdjustmentNone = 0,
  DRAVPlayerLayerAdjustmentUntilTime,
  DRAVPlayerLayerAdjustmentUntilInvalidated,
};

// TODO: Remove this method.
static DRImage *_blackImage()
{
  // Create a black image.
  CGImageRef cgImage = diamond::cgImage::createSolidColorImage({1., 1.}, 1., {0., 0., 0., 1.});
  DRImage *image;
  image = [DRImage imageWithCGImage:cgImage scale:1.0];
  CGImageRelease(cgImage);
  return image;
}

// TODO: Remove this method.
static DRImage *_videoPreviewFromURL(NSURL *videoURL, CMTime atTime)
{
  AVURLAsset *const asset = [[AVURLAsset alloc] initWithURL:videoURL
                                                    options:@{
                                                      AVURLAssetPreferPreciseDurationAndTimingKey : @YES
                                                    }];

  NSArray<AVAssetTrack *> *const visualTracks = [asset tracksWithMediaCharacteristic:AVMediaCharacteristicVisual];

  // If we don't have any visual tracks, then there's no point in trying to get a preview, instead we just return a black image.
  if (visualTracks.count == 0) {
    return _blackImage();
  }

  AVAssetImageGenerator *const videoPreviewGenerator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
  videoPreviewGenerator.appliesPreferredTrackTransform = YES;
  NSError *error = NULL;

  CMTime time = atTime;

  if (CMTIME_IS_INVALID(time)) {
    // If we pass an invalid time, we try to find the best time for the 'Screenshot'
    // The very beginning or end of most videos, are usually black frames, so we aren't getting great previews from those parts.
    // Any other part of the video seems arbitrary, it could be at half, but right now we're getting the 20% of the video
    // hoping to get a good piece about the early beginnings on the video, and skipping the black frames at the beginning.
    const Float64 duration = CMTimeGetSeconds([asset duration]);
    time = CMTimeMakeWithSeconds(duration / 5, 600);
  }

  CGImageRef imgRef = [videoPreviewGenerator copyCGImageAtTime:time actualTime:NULL error:&error];

  DRImage *image;

  if (!error) {
    image = [DRImage imageWithCGImage:imgRef scale:1.0];
    CGImageRelease(imgRef);
  } else {
    return _blackImage();
  }

  return image;
}

@implementation DRAVPlayerLayer {
  DRAVPlayerLayerAdjustment _adjustment;
  CGFloat _adjustUntilTime;
  CGFloat _adjustFromTime;
  diamond::engine::VideoSettings _adjustForSettings;
  CFTimeInterval _length;

  BOOL _readyToPlay;
  BOOL _loop;
  CGFloat _rate;
  AVPlayerItem *_observedPlayerItem;
  CGFloat _volume;
  DRVideoPlayerAudioTapProcessor *_audioProcessor;
}

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.player = [AVPlayer new];
  self.player.actionAtItemEnd = AVPlayerActionAtItemEndNone;
  _volume = 1.0; // Default
  _readyToPlay = NO;

  return self;
}

- (void)invalidate
{
  _audioProcessor = nil;
  [self setObservedPlayerItem:nil];
  _rate = 0.;
  self.player.rate = 0.;
}

- (void)_updateLength:(CMTime)duration
{
  if (CMTIME_IS_NUMERIC(duration)) {
    _length = CMTimeGetSeconds(duration);
  } else {
    _length = 0.0;
  }
}

- (void)setLibraryAsset:(diamond::engine::ID)libraryAsset
{
  if (libraryAsset == _libraryAsset) {
    return;
  }

  _libraryAsset = libraryAsset;

  if (libraryAsset == diamond::engine::IDInvalid) {
    if (self.player.currentItem) {
      _rate = 0.;
      self.player.rate = 0.0;
      [self setObservedPlayerItem:nil];
      _audioProcessor = nil;
      [self.player replaceCurrentItemWithPlayerItem:nil];
    }
    return;
  }

  _videoURL = nil;

  auto __weak weakSelf = self;
  [[DRPhotoLibrary sharedLibrary] videoWithIdentifier:libraryAsset
                                        resultHandler:^(AVPlayerItem *_Nullable item) {
                                          const CMTime time = item.duration;
                                          CFTimeInterval duration = 0.0;
                                          if (CMTIME_IS_NUMERIC(time)) {
                                            duration = CMTimeGetSeconds(time);
                                          }
                                          [weakSelf _setPlayerItem:item duration:duration status:item.status];
                                        }];
}

- (void)_setPlayerItem:(AVPlayerItem *)item duration:(CFTimeInterval)duration status:(AVPlayerItemStatus)status
{
  _length = duration;
  _readyToPlay = (status == AVPlayerItemStatusReadyToPlay);
  [self setObservedPlayerItem:item];
  if (![self.player.currentItem isEqual:item]) {
    [self.player replaceCurrentItemWithPlayerItem:item];
  }
  self.player.rate = static_cast<float>(_rate);
  _audioProcessor = [[DRVideoPlayerAudioTapProcessor alloc] initWithPlayer:self.player];
}

- (void)setVideoURL:(NSURL *)videoURL
{
  if (_videoURL == videoURL || [_videoURL isEqual:videoURL]) {
    return;
  }

  _videoURL = videoURL;
  _libraryAsset = diamond::engine::IDInvalid;

  [self _invalidateAdjustment];

  if (videoURL && videoURL.scheme && videoURL.resourceSpecifier) {
    auto __weak weakSelf = self;
    [[DRAVPlayerItemCreator sharedCreator]
      createAVPlayerItemWithURL:videoURL
                         player:self.player
                     completion:^(AVPlayerItem *_Nullable item, CFTimeInterval duration, AVPlayerItemStatus status) {
                       [weakSelf _setPlayerItem:item duration:duration status:status];
                     }];
  } else {
    if (self.player.currentItem) {
      self.player.rate = 0.0;
      [self setObservedPlayerItem:nil];
      [self.player replaceCurrentItemWithPlayerItem:nil];
      _audioProcessor = nil;
    }
  }
}

- (void)setObservedPlayerItem:(AVPlayerItem *)item
{
  if (_observedPlayerItem == item) {
    return;
  }
  if (_observedPlayerItem) {
    [[NSNotificationCenter defaultCenter] removeObserver:self
                                                    name:AVPlayerItemDidPlayToEndTimeNotification
                                                  object:_observedPlayerItem];
    [_observedPlayerItem removeObserver:self forKeyPath:@"status"];
  }

  _observedPlayerItem = item;

  if (_observedPlayerItem) {
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(playerItemDidPlayToEndTime:)
                                                 name:AVPlayerItemDidPlayToEndTimeNotification
                                               object:_observedPlayerItem];
    [_observedPlayerItem addObserver:self forKeyPath:@"status" options:0 context:nil];
  }
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context
{
  if ([keyPath isEqualToString:@"status"] && object == _observedPlayerItem) {
    AVPlayerItem *const playerItem = DESafeCastToClass(object, AVPlayerItem);
    _readyToPlay = (playerItem.status == AVPlayerItemStatusReadyToPlay);
  } else {
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
  }
}

- (BOOL)isReadyToPlay
{
  return _readyToPlay;
}

- (void)dealloc
{
  _audioProcessor = nil;
  [self.player replaceCurrentItemWithPlayerItem:nil];
  [self setObservedPlayerItem:nil];
}

- (void)playerItemDidPlayToEndTime:(NSNotification *)notification
{
  // If we reached the end and the video is supposed to be loop, start looping now
  if (_loop) {
    const CMTime seekTime = _rate > 0 ? kCMTimeZero : self.player.currentItem.duration;

    auto __weak weakSelf = self;
    [self.player seekToTime:seekTime
            toleranceBefore:kScrubbingToleranceCMTime
             toleranceAfter:kScrubbingToleranceCMTime
          completionHandler:^(BOOL finished) {
            auto strongSelf = weakSelf;
            if (!strongSelf) {
              return;
            }

            if (finished) {
              strongSelf.player.rate = static_cast<float>(strongSelf->_rate);
            }
          }];
  }
}

- (void)reset
{
  if (!_readyToPlay) {
    return;
  }

  _audioProcessor = nil;
  [self.player replaceCurrentItemWithPlayerItem:nil];
  [self setObservedPlayerItem:nil];
  _videoURL = nil;
  _adjustForSettings = {};
  _length = 0.0;
  _readyToPlay = NO;
  _loop = NO;
  _rate = 0.0;
  _volume = 1.0;
}

- (void)_processImageDetectorIfNeeded:(AVPlayer *)player
{
  AVPlayerItem *const item = player.currentItem;
  if (!item) {
    return;
  }

  if ([self.imageDetector needsImageDetectionForLayerPath:self.associatedLayerPath]) {
    AVAsset *const asset = item.asset;
    if (!asset) {
      return;
    }

    // If we already have a videoComposition for the image detector don't overwrite the existing one.
    if (item.videoComposition) {
      return;
    }

    auto __weak weakSelf = self;
    item.videoComposition =
      [AVVideoComposition videoCompositionWithAsset:asset
                       applyingCIFiltersWithHandler:^(AVAsynchronousCIImageFilteringRequest *_Nonnull request) {
                         CIImage *const source = request.sourceImage;
                         [weakSelf _runImageDetectorOnImage:source];
                         [request finishWithImage:source context:nil];
                       }];
  } else {
    // If there's already a videoComposition for the image detector, remove it to save resources.
    if (item.videoComposition) {
      item.videoComposition = nil;
    }
  }
}

- (void)_runImageDetectorOnImage:(CIImage *)image
{
  [self.imageDetector runDetectorOnImage:image forLayerPath:self.associatedLayerPath];
}

- (void)updateVideoSettings:(const diamond::engine::VideoSettings &)settings
               audioEnabled:(BOOL)audioEnabled
                  isRunning:(BOOL)running
         needsAudioMetering:(BOOL)needsAudioMetering
                      reset:(BOOL)reset
{
  if (reset) {
    // NB: Changing the video URL effectively resets the video player, so we change the URL to nil and to back to reset video playback.
    NSURL *const currentURL = self.videoURL;
    self.videoURL = nil;
    self.videoURL = currentURL;
  }

  // Grab this once since it has a lock to grab and can be expensive.
  AVPlayer *const player = self.player;

  // When the rendering is not running, stop the video playback, and don't process the settings.
  if (!running) {
    _audioProcessor.meteringEnabled = NO;
    _rate = 0.;
    player.rate = 0.0;
    _adjustment = DRAVPlayerLayerAdjustmentNone;
    return;
  }

  // Set anything here that can just be set directly.

  // Set volume if changed. This can be expensive to set every frame.
  const CGFloat volume = audioEnabled ? settings.volume : 0.0;
  if (!diamond::math::FloatsEqual(_volume, volume)) {
    _volume = volume;
    player.volume = static_cast<float>(_volume);
  }

  [self _processImageDetectorIfNeeded:player];

  // We don't do any audio processing if the volume is 0, is scrubbing or if we're at a different playback speed than the cannonical one.
  _audioProcessor.meteringEnabled = needsAudioMetering && !diamond::math::FloatIsZero(volume) && !settings.scrubbing &&
    settings.playing && diamond::math::FloatsEqual(settings.rate, 1.0);

  // First, check if we are currently involved in an adjustment. If we are and that adjustment is still
  // valid, then we don't want to do anything so that the adjusment can finish before we try to do any
  // further adjustments.
  if (_adjustment != DRAVPlayerLayerAdjustmentNone) {
    if ([self _adjustmentIsValidForSettings:settings]) {
      // Still valid, so nothing to adjust on this pass.
      return;
    } else {
      // No longer valid, so clear it and keep processing.
      DEVideoPlaybackLog(@"VIDEO: Adjustment completed or no longer valid.");
      [self _invalidateAdjustment];
    }
  }

  // Async determines whether we keep the video time in sync with the engine time.
  switch (settings.playbackType) {
    case diamond::engine::VideoPlaybackType::ASYNCHRONOUS:
      [self _updateVideoSettingsAsynchronous:settings player:player];
      break;

    case diamond::engine::VideoPlaybackType::SYNCHRONOUS:
      [self _updateVideoSettingsSynchronous:settings player:player];
      break;

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::VideoPlaybackType, settings.playbackType);
      break;
  }
}

// Allow video time to skew from engine time; do not try to keep in sync.
- (void)_updateVideoSettingsAsynchronous:(const diamond::engine::VideoSettings &)settings player:(AVPlayer *)player
{
  if (!_readyToPlay) {
    return;
  }

  CGFloat rate = settings.rate;

  const CGFloat minimumEpsilon = std::numeric_limits<CGFloat>::epsilon();
  if (std::abs(rate) < minimumEpsilon || !settings.playing || settings.scrubbing) {
    // When playback is paused, we are scrubbing, or rate is effectively zero, we should make sure that we
    // are seeked to the proper time and not playing.
    rate = 0;

    // If scrubbing, then seek to the desired scrubbing time.
    if (settings.scrubbing) {
      const CMTime seekToTime = CMTimeMakeWithSeconds(settings.scrubTime, kPreferredTimeScale);
      [player seekToTime:seekToTime toleranceBefore:kScrubbingToleranceCMTime toleranceAfter:kScrubbingToleranceCMTime];
    }
  } else if (settings.loop && !_loop) {
    // If looping was turned on and we were at the start or end, make sure to seek to the other end to resume looping.
    const CGFloat playerCurrentTime = CMTimeGetSeconds(player.currentTime);
    if (_rate < 0 && playerCurrentTime < minimumEpsilon) {
      const CMTime seekToTime = CMTimeMakeWithSeconds(settings.duration, kPreferredTimeScale);
      [player seekToTime:seekToTime toleranceBefore:kScrubbingToleranceCMTime toleranceAfter:kScrubbingToleranceCMTime];
    } else if (_rate > 0 && playerCurrentTime > settings.duration - minimumEpsilon) {
      [player seekToTime:kCMTimeZero
         toleranceBefore:kScrubbingToleranceCMTime
          toleranceAfter:kScrubbingToleranceCMTime];
    }
  }

  // Set the rate to whatever was specified or computed above.
  _rate = rate;
  player.rate = static_cast<float>(_rate);
  _loop = settings.loop;

  // Since we are async, whatever we set here is good until a setting changes.
  [self _shouldAdjustUntilSettingsInvalidated:settings];
}

// Keep video time in sync with engine time, as best as possible.
- (void)_updateVideoSettingsSynchronous:(const diamond::engine::VideoSettings &)settings player:(AVPlayer *)player
{
  _loop = settings.loop;
  if (!_readyToPlay) {
    return;
  }

  // We will try to keep the video in sync with the engine, by either adjusting the playback speed or
  // seeking to the right time. The logic from here on is to that end.
  CGFloat rate = settings.rate;

  const CGFloat rateMultiplier = std::max(static_cast<CGFloat>(1.0), std::abs(rate));

  // Compute tolerance based on default tolerance and our rate. If the rate is fast, then we need to
  // increase the threshold to give us a fighting chance.
  const CGFloat tolerance = kDefaultTolerance * rateMultiplier;

  // Adjust the default seek threshold to make sure that this is less than the duration of the clip so
  // that looping seeks. Also adjust based on the rate to give us a fighting chance.
  const CGFloat seekThreshold =
    std::min(kDefaultSeekThreshold * rateMultiplier, static_cast<CGFloat>(settings.duration) - tolerance);

  CGFloat playerCurrentTime = CMTimeGetSeconds(player.currentTime);
  // If a bug resurfaces where we tell the player to play outside the duration of the clip, this value
  // could exceed the duration, which can result in us trying to set the rate to -Inf in order to get
  // back to where we need to be and getting into a very stuttery state. Clip this value to avoid this.
  playerCurrentTime =
    std::max(static_cast<CGFloat>(0.), std::min(static_cast<CGFloat>(settings.duration), playerCurrentTime));

  const CGFloat engineCurrentTime = settings.currentTime;

  const BOOL forwards = rate > 0.0;

  CGFloat diff = forwards ? playerCurrentTime - engineCurrentTime : engineCurrentTime - playerCurrentTime;
  CGFloat diffAbs = std::abs(diff);

  // If the video is looping, then we want to consider the difference wrapping around the ends of the video.
  if (settings.loop) {
    // Consider the case where the player is ahead and may have looped but the engine may have not yet looped.
    const CGFloat playerLoopedDiff = forwards ? (playerCurrentTime + settings.duration) - engineCurrentTime
                                              : engineCurrentTime - (playerCurrentTime + settings.duration);
    const CGFloat playerLoopedDiffAbs = std::abs(playerLoopedDiff);
    if (playerLoopedDiffAbs < diffAbs) {
      diff = playerLoopedDiff;
      diffAbs = playerLoopedDiffAbs;
    }

    // Consider the case where the engine is ahead and may have looped while the player may have not yet looped.
    const CGFloat engineLoopedDiff = forwards ? (playerCurrentTime - settings.duration) - engineCurrentTime
                                              : engineCurrentTime - (playerCurrentTime - settings.duration);
    const CGFloat engineLoopedDiffAbs = std::abs(engineLoopedDiff);
    if (engineLoopedDiffAbs < diffAbs) {
      diff = engineLoopedDiff;
      diffAbs = engineLoopedDiffAbs;
    }
  }

  // When playback is paused, we are scrubbing, or rate is effectively zero, we should make sure that we
  // are seeked to the proper time.
  const CGFloat minimumEpsilon = std::numeric_limits<CGFloat>::epsilon();
  if (std::abs(rate) < minimumEpsilon || !settings.playing || settings.scrubbing) {
    // If we are scrubbing, then we need to seek if outside the (tighter) scrubbing tolerance. Otherwise,
    // we are paused and want to use the (looser) seek threshold so that we have the same tolerance as
    // when playing and won't seek just because we paused.
    if ((settings.scrubbing && diffAbs > kScrubbingTolerance) || (!settings.scrubbing && diffAbs > seekThreshold)) {
      DEVideoPlaybackLog(@"VIDEO: Scrubbing to %f from %f.", engineCurrentTime, playerCurrentTime);

      // Register that we are adjusting playback; this will be valid until a settings change invalidates it, so
      // we don't keep scrubbing to the same point (since the player may not be able to scrub to the precise
      // time, so we cannot trust the difference to let us know if we should stop scrubbing).
      [self _shouldAdjustUntilSettingsInvalidated:settings];

      // NOTE: We have to seek with zero tolerance before or after to better have the video scrub to the proper
      // time. Otherwise, it will scrub to the closest key frame which could be quite different than what is desired.
      // This still isn't always perfect, but is as close as we can scrub.
      const CMTime seekToTime = CMTimeMakeWithSeconds(engineCurrentTime, kPreferredTimeScale);
      [player seekToTime:seekToTime toleranceBefore:kScrubbingToleranceCMTime toleranceAfter:kScrubbingToleranceCMTime];
    }

    // We are stopped, so set the zero the rate and stop processing.
    rate = 0.0;
  } else if (diffAbs > tolerance) {
    // When playing, if we are off by more than the desired tolerance, we have to make adjustments to get back in sync.

    if (diffAbs < seekThreshold) {
      // If we are off by less than our seekThreshold, then we should get back in sync by speeding up
      // or slowing down playback for the specified adjustment.

      CGFloat duration = seekThreshold;

      // If we are not looping, then we need to make sure that we don't try to adjust the speed past the end of the clip.
      if (!_loop) {
        const CGFloat timeLeft = forwards ? settings.duration - engineCurrentTime : engineCurrentTime;
        duration = std::min(duration, timeLeft);
      }

      // This formula gives us the rate at which to adjust playback over seekThreshold seconds to get playback
      // back in sync with the engine. Speeding up if behind and slowing down if ahead.
      const CGFloat newRate = (duration - diff) / duration * (forwards ? 1.0 : -1.0);
      DEVideoPlaybackLog(
        @"VIDEO: Playback off by %fs so adjusting rate from %f to %f for %fs.", diff, rate, newRate, duration);
      rate = newRate;

      // Register that we are adjusting playback until the end of the adjustment duration.
      CGFloat adjustUntilTime = engineCurrentTime + duration * (forwards ? 1.0 : -1.0);
      if (_loop) {
        // NOTE: adjustUntilTime can be negative, so we need to do a real modulus here to get a result in [0, settings.duration],
        // since mod(adjustUntilTime, settings.duration) will return a negative remainder instead.
        adjustUntilTime = adjustUntilTime - settings.duration * floor(adjustUntilTime / settings.duration);
      }
      [self _shouldAdjustUntilTime:adjustUntilTime fromTime:engineCurrentTime forSettings:settings];
    } else {
      // If we are off by more than our seekThreshold, then we should seek to the current time to get back in sync.

      // NOTE: This will take some time to execute, so instead of seeking to the current engine time, we will
      // seek to the current engine time plus half the tolerance to improve our odds of being in sync.
      CGFloat seekToTime = engineCurrentTime + tolerance / 2.0 * (forwards ? 1.0 : -1.0);
      // Since we include tolerance in our seek time, make sure we are not seeking beyond the ends of the clip.
      seekToTime = std::max(static_cast<CGFloat>(0.), std::min(static_cast<CGFloat>(settings.duration), seekToTime));
      DEVideoPlaybackLog(@"VIDEO: Playback is off by %fs so seeking to %fs.", diff, seekToTime);

      // Register that we are adjusting playback; we will manually invalidate this when seeking is completed.
      [self _shouldAdjustUntilSettingsInvalidated:settings];

      // Seek to the desired time, manually clearing the adjustment when completed.
      auto __weak weakSelf = self;
      [player seekToTime:CMTimeMakeWithSeconds(seekToTime, kPreferredTimeScale)
        completionHandler:^(BOOL finished) {
          DEVideoPlaybackLog(@"VIDEO: Seek to sync completed.");
          [weakSelf _invalidateAdjustment];
        }];
    }
  }

  // Set the rate to whatever was specified or computed above.
  _rate = rate;
  player.rate = static_cast<float>(_rate);
}

- (void)_shouldAdjustUntilTime:(CGFloat)untilTime
                      fromTime:(CGFloat)fromTime
                   forSettings:(const diamond::engine::VideoSettings &)settings
{
  _adjustment = DRAVPlayerLayerAdjustmentUntilTime;
  _adjustUntilTime = untilTime;
  _adjustFromTime = fromTime;
  _adjustForSettings = settings;
}

- (void)_shouldAdjustUntilSettingsInvalidated:(const diamond::engine::VideoSettings &)settings
{
  _adjustment = DRAVPlayerLayerAdjustmentUntilInvalidated;
  _adjustForSettings = settings;
}

- (void)_invalidateAdjustment
{
  _adjustment = DRAVPlayerLayerAdjustmentNone;
}

- (BOOL)_adjustmentIsValidForSettings:(const diamond::engine::VideoSettings &)settings
{
  // If the rate, duration, playing, looping, or scrubbing has changed, then any adjustment would need to
  // be recalculated, so we are definitely no longer valid.
  if (_adjustForSettings.scrubbing != settings.scrubbing ||
      !diamond::math::FloatsEqual(_adjustForSettings.scrubTime, settings.scrubTime) ||
      _adjustForSettings.playing != settings.playing || _adjustForSettings.rate != settings.rate ||
      _adjustForSettings.duration != settings.duration || _adjustForSettings.loop != settings.loop ||
      _adjustForSettings.playbackType != settings.playbackType) {
    return NO;
  }

  const CGFloat now = settings.currentTime;

  switch (_adjustment) {
    case DRAVPlayerLayerAdjustmentUntilTime: {
      if (settings.rate > 0.0) {
        // Forwards playback
        if (_adjustFromTime > _adjustUntilTime) {
          // Ends after looping. Valid if haven't looped yet or looped and haven't reached untilTime.
          return now >= _adjustFromTime || now < _adjustUntilTime;
        } else {
          // Ends without looping. Valid if within time range.
          return now >= _adjustFromTime && now < _adjustUntilTime;
        }
      } else {
        // Backwards playback
        if (_adjustFromTime < _adjustUntilTime) {
          // Ends after looping. Valid if haven't looped yet or looped and haven't reached untilTime.
          return now <= _adjustFromTime || now > _adjustUntilTime;
        } else {
          // Ends without looping. Valid if within time range.
          return now > _adjustUntilTime && now <= _adjustFromTime;
        }
      }
    }

    case DRAVPlayerLayerAdjustmentUntilInvalidated: {
      // Not invalidated by playback, so check if the desired seek location has changed.
      const CGFloat minimumEpsilon = std::numeric_limits<CGFloat>::epsilon();

      if (std::abs(settings.rate) < minimumEpsilon || !settings.playing || settings.scrubbing) {
        // If stopped, then this is valid as long as the current time is unchanged, otherwise we need to reseek.
        return std::abs(now - _adjustForSettings.currentTime) < minimumEpsilon;
      } else {
        // If playing, then this is valid since this must be invalidated manually.
        return YES;
      }
    }

    case DRAVPlayerLayerAdjustmentNone:
      return NO; // This is not a valid adjustment, we shouldn't get here.

    default:
      return NO;
  }
}

- (DRImage *)snapshot
{
  if (!_readyToPlay) {
    return nil;
  }
  // TODO: Change this to use the async version on DRAVPlayerItemCreator.
  return _videoPreviewFromURL(_videoURL, self.player.currentTime);
}

#pragma mark - Outputs

- (CFTimeInterval)currentTime
{
  if (!_readyToPlay) {
    return 0.0;
  }

  const auto currentCMTime = self.player.currentTime;
  if (CMTIME_IS_NUMERIC(currentCMTime)) {
    return std::max(0., std::min(CMTimeGetSeconds(currentCMTime), _length));
  }
  return 0.0;
}

- (CFTimeInterval)length
{
  if (!_readyToPlay) {
    return 0.0;
  }

  return _length;
}

- (diamond::engine::FloatVec2)naturalSize
{
  if (!_readyToPlay) {
    return diamond::engine::FloatVec2Zero;
  }

  if (AVPlayerItem *const item = self.player.currentItem) {
    const CGSize size = item.presentationSize;
    return diamond::engine::FloatVec2 {size.width, size.height};
  }
  return diamond::engine::FloatVec2Zero;
}

- (std::optional<diamond::engine::AudioMeteringInfo>)audioMeteringInfo
{
  if (_audioProcessor && _readyToPlay) {
    return _audioProcessor.audioMeteringInfo;
  }
  return std::nullopt;
}

@end
