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
#import <Photos/Photos.h>

#import <Model/DEIdentifier.h>
#import <RendererBase/DRImage.h>
#import <RendererBase/DRImageResponse.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/photo_library_generated.h>
#import <folly/memory/not_null.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DRPhotoLibraryDelegate <NSObject>
- (void)photoLibraryHasBeenUpdated:(const diamond::engine::PhotoLibrary &)photoLibrary;
@end

D_FINAL_CLASS
@interface DRPhotoLibrary : NSObject

+ (instancetype)sharedLibrary;

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, weak) id<DRPhotoLibraryDelegate> delegate;

/// Tells the photo library to fetch all the the Photo Assets.
/// If access hasn't been granted yet, this method will also trigger the flow to ask the user for permission.
- (void)fetchAndAuthorize;

/// Returns an image (if any) based on the identifier of the photo asset.
/// @param identifier for the photo asset.
/// @param size the approximate size in points of the image the caller needs. Since the Asset could have a much bigger original size, this is done for performance.
/// @param scale mixed with the size it gets the right pixel size to create the image.
- (folly::not_null_unique_ptr<diamond::renderer::DRImageResponse>)imageWithIdentifier:(DEIdentifier)identifier
                                                                                 size:(CGSize)size
                                                                                scale:(CGFloat)scale;

/// Fetchs a video (if any) based on the identifier of the photo library asset.
/// @param identifier for the Video asset
/// @param resultHandler a block to receive asynchronously the playerItem of the video.
- (void)videoWithIdentifier:(DEIdentifier)identifier
              resultHandler:(void (^)(AVPlayerItem *_Nullable playerItem))resultHandler;

/// Fetchs a video (if any) based on the identifier of the photo library asset.
/// @param identifier for the Video asset
/// @param resultHandler a block to receive asynchronously the URL of the video.
- (void)videoURLWithIdentifier:(DEIdentifier)identifier
                 resultHandler:(void (^)(NSURL *_Nullable videoURL))resultHandler;

/// Checks if a resource identifier is part of the Photo library or not.
- (BOOL)resourceIsFromPhotoLibrary:(DEIdentifier)resource;

/// Checks if a resource identifier exists in the Photo library and is also of video type.
- (BOOL)resourceIsVideoFromPhotoLibrary:(DEIdentifier)resource;

@end

NS_ASSUME_NONNULL_END
