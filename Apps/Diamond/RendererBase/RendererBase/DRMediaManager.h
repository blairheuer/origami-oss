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

#import <RendererBase/DRIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/resource_file.h>
#import <diamond/foundation/resource_generated.h>
#import <diamond/foundation/types.h>
#include <folly/memory/not_null.h>

NS_ASSUME_NONNULL_BEGIN

namespace diamond::renderer {
class DRImageResponse;
}

namespace diamond::media {
class DRPixelBuffer;
}

/// This Interface is a definition of a Resource manager for the Renderer (similar to what DEResourceManager is for Editor)
/// However Renderer needs are more centered around Media (videos, images, sounds, etc)
/// Also, there's an interesting case where we have some "virtual media".
/// This is a type of media that is not actually backed by a file, but for all intents and purposes behaves like one
/// the main examples of these virtual media are Images/Videos from the Photo Library and streaming coming from the camera.
///
/// The main responsibilites for this object are:
/// * Keep a registry of all media that is needed by the Renderer.
/// * Provide access to the different media resources.
/// * Determine where/how to get the media if it's backed by a file or by something else like the Photo Library

@protocol DRMediaManager <NSObject>

@property (nonatomic, copy) NSURL *cacheDirectoryURL;

/// Screen size of associated renderer for default sizing.
@property (nonatomic, assign) CGSize screenSize;
/// Screen scale of associated renderer for default scaling.
@property (nonatomic, assign) CGFloat screenScale;

#pragma mark - File URL Utils

/// Meant to be called once for each resource when first seen; not thread-safe.
- (nullable NSURL *)fileURLForResourceFile:(const diamond::engine::ResourceFile &)file;

- (NSURL *)cacheFileURLForResourceFile:(const diamond::engine::ResourceFile &)file;

- (NSURL *)fileURLForCacheFileName:(NSString *)cacheFileName;

#pragma mark - Add & Get Resources

- (void)addImage:(const diamond::engine::ImageResourceData &)imageResource forOpaque:(diamond::engine::ID)opaque;

/// Returns the image corresponding to the opaque identifier in case it exists.
/// @param opaque the identifier of the resource that must be an image type
/// @param size & scale determine the pixel size that we expect from the image
/// in case we have multiple images with different sizes for that same resource.
- (folly::not_null_unique_ptr<diamond::renderer::DRImageResponse>)imageWithId:(diamond::engine::ID)opaque
                                                                      forSize:(CGSize)size
                                                                    withScale:(CGFloat)scale;

- (void)addVideo:(const diamond::engine::VideoResourceData &)videoResource forOpaque:(diamond::engine::ID)opaque;

- (nullable NSURL *)videoURLWithId:(diamond::engine::ID)opaque;

- (void)videoWithIdentifier:(DRIdentifier)identifier resultHandler:(void (^)(NSURL *_Nullable videoURL))resultHandler;

- (void)addSound:(const diamond::engine::SoundResourceData &)soundResource forOpaque:(diamond::engine::ID)opaque;

- (nullable NSURL *)soundURLWithId:(diamond::engine::ID)opaque;

- (void)addKeyframes:(const diamond::engine::KeyframesResourceData &)keyframesResource
           forOpaque:(diamond::engine::ID)opaque;

- (nullable NSURL *)keyframesURLWithId:(diamond::engine::ID)opaque;

- (void)addLottieAnimation:(const diamond::engine::LottieAnimationResourceData &)lottieAnimationData
                 forOpaque:(diamond::engine::ID)opaque;

- (nullable NSURL *)lottieAnimationURLWithId:(diamond::engine::ID)opaque;

- (void)addModel3D:(const diamond::engine::Model3DResourceData &)model3DData forOpaque:(diamond::engine::ID)opaque;

- (nullable NSURL *)model3DURLWithId:(diamond::engine::ID)opaque;

#pragma mark - Pixel Buffer

/// Returns the pixel buffer for the given image identifier.
/// If not loaded, it will request it and return nullptr until loaded.
/// If no image with the given identifier, it will return nullptr.
- (std::shared_ptr<diamond::media::DRPixelBuffer>)pixelBufferFromImageID:(diamond::engine::ID)opaque;

#pragma mark - Desired Resources

/// Returns true if the resource is not part of the Photo Library and is not available in any of the resources.
- (BOOL)needsToRequestResource:(diamond::engine::ID)resourceID;

- (void)requireResource:(diamond::engine::ID)resourceID;

- (NSSet<NSNumber *> *)desiredResources;

- (void)resetDesiredResources;

@end

NS_ASSUME_NONNULL_END
