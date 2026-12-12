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

#ifdef __cplusplus
#import <optional>

#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/audio_metering_info.h>
#import <diamond/foundation/audio_streaming_info.h>
#import <diamond/foundation/media_capture.h>
#endif

#import <RendererBase/DRIdentifier.h>

@class DRMediaCapture;

@protocol DRMediaCaptureDelegate <NSObject>

#ifdef __cplusplus

// Can be called on a background thread
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
  updateAudioMeteringInfo:(const std::optional<diamond::engine::AudioMeteringInfo> &)audioMeteringInfo
             recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath;

- (void)mediaCapture:(DRMediaCapture *)mediaCapture
  updateAudioStreamingInfo:(const std::optional<diamond::engine::AudioStreamingInfo> &)audioStreamingInfo
              recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath;
#endif

// Can be called on a background thread
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
   capturedImageData:(NSData *)imageData
           imageSize:(CGSize)imageSize
          resourceID:(DRIdentifier)imageIdentifier
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum;

// Can be called on a background thread
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
     capturedVideoID:(DRIdentifier)resourceID
     toCacheFileName:(NSString *)cacheFileName
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum;

// Can be called on a background thread
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
     capturedSoundID:(DRIdentifier)resourceID
     toCacheFileName:(NSString *)cacheFileName
        recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
   captureRequestNum:(uint16_t)captureRequestNum;

// Can be called on a background thread
- (NSURL *)fileURLForCacheFileName:(NSString *)cacheFileName;

// Called on the renderer thread (usually main)
- (void)mediaCapture:(DRMediaCapture *)mediaCapture
  prepareSnapshotForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
                 recorderPath:(const diamond::engine::PatchIndexPath &)recorderPath
            captureRequestNum:(uint16_t)captureRequestNum;

/// Whether the media capture needs audio metering for the path.
- (BOOL)mediaCapture:(DRMediaCapture *)mediaCapture
  needsAudioMeteringForRecorderPath:(const diamond::engine::PatchIndexPath &)recorderPath;

@end
