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

#import <Foundation/Foundation.h>

#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/detected_feature.h>
#import <diamond/foundation/image_detector_request_generated.h>
#import <diamond/foundation/map_view_output.h>
#import <diamond/foundation/renderer_haptic.h>
#import <diamond/foundation/timed_asset_info.h>
#import <folly/container/F14Set.h>

NS_ASSUME_NONNULL_BEGIN

@class DREvaluator;

namespace diamond::engine {
struct MediaCaptures;
struct MouseCursorInfo;
struct PatchIndexPath;
struct PlayingSounds;
struct RenderState;
struct WireGetLayersResponse;
struct WireGetResourceResponse;
}

/*
 Any object conforming to this protocol can be added to DRDisplayLink and
 will drive the evaluator to tick 60 times per second.
 If multiple Renderers share the same evaluator, then the displayLink knows
 to group them all together and step only once.
 If all renderers for a given evaluator are paused, then the evaluator will
 not be stepped.
 */
@protocol DREvaluatorRenderer <NSObject>

/*
 This property should never change!
 */
@property (atomic, readonly) DREvaluator *evaluator;

@property (atomic, readonly) BOOL paused;

/// Whether this evaluator can handle media playback and capture, such as audio playback, video
/// recording, audio recording, and haptic feedback, which should only be done by ONE renderer
/// across the entire app at a time.
@property (nonatomic, readonly) BOOL shouldHandleMediaPlaybackAndCapture;
@property (nonatomic, readonly) BOOL isRunning;
@property (nonatomic, readonly) BOOL needsRendererReset;

@property (nonatomic, readonly) const diamond::engine::TimedAssetInfoMap timedAssetInfos;
@property (nonatomic, readonly) const diamond::engine::MapViewOutputMap mapViewOutputs;
@property (nonatomic, readonly) const diamond::engine::DetectedFeatureMap detectedFeatures;
@property (nonatomic, readonly) const diamond::engine::AudioMeteringInfoMap audioMeteringInfos;
@property (nonatomic, readonly) const diamond::engine::AudioStreamingInfoMap audioStreamingInfos;

- (void)requestsHaveFinishedForFrame:(int64_t)frameNumber;

- (void)updateWithLayersResponse:(const diamond::engine::WireGetLayersResponse &)r
                     renderState:(const diamond::engine::RenderState &)renderState;
- (void)updateWithSounds:(const diamond::engine::PlayingSounds &)sounds;
- (void)updateWithHaptics:(const diamond::engine::ReadyAndPlayingHaptics &)sounds;
- (void)updateWithMediaCaptures:(const diamond::engine::MediaCaptures &)mediaCaptures;
- (void)updateWithImageDetectorRequests:
  (const folly::F14FastMap<diamond::engine::PatchIndexPath, diamond::engine::ImageDetectorRequest> &)
    imageDetectorRequests;
- (void)updateWithAudioMeteringRequests:
  (const folly::F14FastSet<diamond::engine::PatchIndexPath> &)audioMeteringRequests;
- (void)updateNeedsPhotoLibrary:(BOOL)needsPhotoLibrary;
- (void)updateNeedsGPS:(BOOL)needsGPS;
- (void)updateWithMouseCursor:(const diamond::engine::MouseCursorInfo &)mouseCursorInfo;
- (void)updateOpenURL:(NSString *)urlString;

/*
 This is usually called on a background thread!
 This is called when the messages to the engine for stepping a frame have been sent (but almost certainly before they have returned)
 */
- (void)evaluatorDidSendFrameRequests;

@end

NS_ASSUME_NONNULL_END
