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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <RendererBase/DRIdentifier.h>
#import <diamond/foundation/PatchIndexPath.h>

@class DRMediaCaptureRecorder;

@protocol DRMediaCaptureRecorderDelegate

// Common

- (NSURL *)recorder:(DRMediaCaptureRecorder *)recorder fileURLForWritingFileName:(NSString *)videoFileName;
- (CGSize)recorderSizeForVideo:(DRMediaCaptureRecorder *)recorder;
- (BOOL)recorder:(DRMediaCaptureRecorder *)recorder
  needsAudioMeteringForRecorderPath:(const diamond::engine::PatchIndexPath &)recorderPath;

// Image

- (void)recorder:(DRMediaCaptureRecorder *)recorder
  capturedImageData:(NSData *)imageData
          imageSize:(CGSize)imageSize
      forRequestNum:(NSInteger)requestNum;
- (void)recorder:(DRMediaCaptureRecorder *)recorder captureImageFailedForRequestNum:(NSInteger)requestNum;

// Video

- (void)recorder:(DRMediaCaptureRecorder *)recorder
  capturedVideoID:(DRIdentifier)videoID
  toCacheFileName:(NSString *)cacheFileName
    forRequestNum:(NSInteger)requestNum;
- (void)recorder:(DRMediaCaptureRecorder *)recorder captureVideoFailedForRequestNum:(NSInteger)requestNum;

// Sound

- (void)recorder:(DRMediaCaptureRecorder *)recorder
  capturedSoundID:(DRIdentifier)videoID
  toCacheFileName:(NSString *)cacheFileName
    forRequestNum:(NSInteger)requestNum;
- (void)recorder:(DRMediaCaptureRecorder *)recorder captureSoundFailedForRequestNum:(NSInteger)requestNum;

@end
