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

#import <AVFoundation/AVFoundation.h>

#import <RendererBase/DRImage.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DRAVPlayerItemCreatorBlock)(AVPlayerItem *_Nullable item,
                                           CFTimeInterval duration,
                                           AVPlayerItemStatus status);

typedef void (^DRAVGetImageBlock)(DRImage *_Nullable image, CMTime actualTime, AVAssetImageGeneratorResult result);

/// The use case for this is to handle the creation of AVPlayerItems and the image snapshot generation
/// in a way that we don't oversaturate the internals of the system.
/// This is the reason for this being a singleton instead of per-renderer or per-document.
///
/// Note: This class is not thread-safe.
D_FINAL_CLASS
@interface DRAVPlayerItemCreator : NSObject
D_INIT_AND_NEW_UNAVAILABLE

// This object needs to be global unfortunately :(
+ (instancetype)sharedCreator;

- (void)createAVPlayerItemWithURL:(NSURL *)url
                           player:(AVPlayer *)player
                       completion:(DRAVPlayerItemCreatorBlock)completionBlock;

- (void)getDRImageFromURL:(NSURL *)url atTime:(CMTime)atTime completion:(DRAVGetImageBlock)completionBlock;

- (void)getDRImageFromItem:(AVPlayerItem *)item atTime:(CMTime)atTime completion:(DRAVGetImageBlock)completionBlock;

- (nullable DRImage *)getDRImageSyncFromURL:(NSURL *)url atTime:(CMTime)atTime;
@end

NS_ASSUME_NONNULL_END
