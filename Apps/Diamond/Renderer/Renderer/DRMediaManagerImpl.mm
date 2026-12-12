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

#import "DRMediaManagerImpl.h"

#import <mutex>
#import <vector>

#import <CoreGraphics/CoreGraphics.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Renderer/DRPhotoLibrary.h>
#import <RendererBase/CGImageRendererUtils.h>
#import <RendererBase/DRImage.h>
#import <RendererBase/DRImageResponse.h>
#import <RendererBase/DRImageUtils.h>
#import <Utils/DESafeAccess.h>
#import <diamond/MediaCore/DRPixelBuffer.h>
#import <diamond/MediaCore/RGBAPixelBuffer.h>
#import <diamond/foundation/Model3DResource.h>
#import <folly/MapUtil.h>
#import <folly/container/F14Map.h>

NS_ASSUME_NONNULL_BEGIN

class BufferPoolHolder {
public:
  std::shared_ptr<diamond::media::BufferPool> bufferPool;

  BufferPoolHolder()
    : bufferPool(diamond::media::BufferPool::createBufferPool()) { };
};

@implementation DRMediaManagerImpl {
  std::mutex _resourceLock;
  DIdentifierMutableDictionary<DRImage *> *_images;
  DIdentifierMutableDictionary<NSURL *> *_videos;
  DIdentifierMutableDictionary<NSURL *> *_sounds;
  DIdentifierMutableDictionary<NSURL *> *_keyframes;
  DIdentifierMutableDictionary<NSURL *> *_lottieAnimations;
  DIdentifierMutableDictionary<NSURL *> *_model3Ds;
  NSMutableSet<NSNumber *> *_desiredResources;

  BufferPoolHolder _bufferPoolHolder;
  std::map<diamond::engine::ID, std::pair<NSInteger, std::shared_ptr<diamond::media::RGBAPixelBuffer>>>
    _cachedImageBuffers;
}

@synthesize cacheDirectoryURL = _cacheDirectoryURL;

@synthesize screenScale = _screenScale;

@synthesize screenSize = _screenSize;

#pragma mark - Initializer

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _images = [DIdentifierMutableDictionary new];
  _videos = [DIdentifierMutableDictionary new];
  _sounds = [DIdentifierMutableDictionary new];
  _keyframes = [DIdentifierMutableDictionary new];
  _lottieAnimations = [DIdentifierMutableDictionary new];
  _model3Ds = [DIdentifierMutableDictionary new];
  _desiredResources = [NSMutableSet set];

  return self;
}

- (void)dealloc
{
  _cachedImageBuffers.clear();
}

#pragma mark - File URL Utils

- (nullable NSURL *)fileURLForResourceFile:(const diamond::engine::ResourceFile &)file
{
  NSURL *fileURL = [self cacheFileURLForResourceFile:file];

  BOOL fileExists = [[NSFileManager defaultManager] fileExistsAtPath:[fileURL path]];
  if (!fileExists) {
    // Have to cast our data to (void *) to get around the fact that it is const; this is safe because we just write it to a
    // file atomically, so the data will not move and we don't clear it.
    NSData *fileData = [NSData dataWithBytesNoCopy:(void *)file.data.data() length:file.data.size() freeWhenDone:NO];
    NSError *err = nil;
    BOOL success = [fileData writeToURL:fileURL options:NSDataWritingAtomic error:&err];
    if (!success) {
      DEReportWarning(@"Could not write file to url %@ due to error: %@", fileURL, err);
      fileURL = nil;
    }
  }

  return fileURL;
}

- (NSURL *)fileURLForCacheFileName:(NSString *)cacheFileName
{
  return [_cacheDirectoryURL URLByAppendingPathComponent:cacheFileName];
}

- (NSURL *)cacheFileURLForResourceFile:(const diamond::engine::ResourceFile &)file
{
  NSString *fileName = diamond::toNSString(file.cacheFileName);
  return [self fileURLForCacheFileName:fileName];
}

#pragma mark - Add & Get Resources

- (void)addImage:(const diamond::engine::ImageResourceData &)imageResource forOpaque:(diamond::engine::ID)opaque
{
  NSURL *fileURL = [self fileURLForResourceFile:imageResource.file];
  if (!fileURL) {
    return;
  }

  CGImageRef image = diamond::renderer::CGImageCreateWithResourceData(imageResource, fileURL);

  if (image) {
    DRImage *drImage = [DRImage imageWithCGImage:image scale:imageResource.scale];
    if (imageResource.format == diamond::engine::ImageFormat::GIF) {
      [drImage unpackAnimatedImagesIfNeeded:[NSData dataWithContentsOfURL:fileURL
                                                                  options:NSDataReadingMappedIfSafe
                                                                    error:nil]];
    }

    std::lock_guard<std::mutex> l(_resourceLock);
    _images[opaque] = drImage;

    CGImageRelease(image);
  } else {
    DEReportMustFix(@"Renderer failed to add image for identifier %llu.", opaque);
  }
}

- (folly::not_null_unique_ptr<diamond::renderer::DRImageResponse>)imageWithId:(diamond::engine::ID)opaque
                                                                      forSize:(CGSize)size
                                                                    withScale:(CGFloat)scale
{
  using namespace diamond::renderer;
  using namespace diamond::media;

  folly::not_null_unique_ptr<DRImageResponse> imageResponse =
    [[DRPhotoLibrary sharedLibrary] imageWithIdentifier:opaque size:size scale:scale];
  if (imageResponse->status() != ImageRequestStatus::NotFound) {
    return imageResponse;
  }

  std::lock_guard<std::mutex> l(_resourceLock);
  DRImage *image = _images[opaque];

  return DRImageResponse::fromStatusAndImage(image ? ImageRequestStatus::Ready : ImageRequestStatus::NotFound, image);
}

- (void)addVideo:(const diamond::engine::VideoResourceData &)videoResource forOpaque:(diamond::engine::ID)opaque
{
  if (auto video = [self fileURLForResourceFile:videoResource.file]) {
    std::lock_guard<std::mutex> l(_resourceLock);
    _videos[opaque] = video;
  }
}

- (nullable NSURL *)videoURLWithId:(diamond::engine::ID)opaque
{
  std::lock_guard<std::mutex> l(_resourceLock);
  return _videos[opaque];
}

- (void)addSound:(const diamond::engine::SoundResourceData &)soundResource forOpaque:(diamond::engine::ID)opaque
{
  // Create an audio file for this sound.
  NSURL *fileURL = [self fileURLForResourceFile:soundResource.file];

  if (fileURL) {
    std::lock_guard<std::mutex> l(_resourceLock);
    _sounds[opaque] = fileURL;
  } else {
    DEReportMustFix(@"Renderer failed to add sound for identifier %llu.", opaque);
  }
}

- (nullable NSURL *)soundURLWithId:(diamond::engine::ID)opaque
{
  std::lock_guard<std::mutex> l(_resourceLock);
  return _sounds[opaque];
}

- (void)addKeyframes:(const diamond::engine::KeyframesResourceData &)keyframesResource
           forOpaque:(diamond::engine::ID)opaque
{
  if (auto keyframeURL = [self fileURLForResourceFile:keyframesResource.file]) {
    std::lock_guard<std::mutex> l(_resourceLock);
    _keyframes[opaque] = keyframeURL;
  }
}

- (nullable NSURL *)keyframesURLWithId:(diamond::engine::ID)opaque
{
  std::lock_guard<std::mutex> l(_resourceLock);
  return _keyframes[opaque];
}

- (void)addLottieAnimation:(const diamond::engine::LottieAnimationResourceData &)lottieAnimationData
                 forOpaque:(diamond::engine::ID)opaque
{
  if (auto lottieURL = [self fileURLForResourceFile:lottieAnimationData.file]) {
    std::lock_guard<std::mutex> l(_resourceLock);
    _lottieAnimations[opaque] = lottieURL;
  }
}

- (nullable NSURL *)lottieAnimationURLWithId:(diamond::engine::ID)opaque
{
  std::lock_guard<std::mutex> l(_resourceLock);
  return _lottieAnimations[opaque];
}

- (void)addModel3D:(const diamond::engine::Model3DResourceData &)model3DData forOpaque:(diamond::engine::ID)opaque
{
  if (diamond::engine::model3DFileFormatForFileName(model3DData.file.cacheFileName) ==
      diamond::engine::Model3DFileFormat::INVALID) {
    return;
  }
  if (auto model3DURL = [self fileURLForResourceFile:model3DData.file]) {
    std::lock_guard<std::mutex> l(_resourceLock);
    _model3Ds[opaque] = model3DURL;
  }
}

- (nullable NSURL *)model3DURLWithId:(diamond::engine::ID)opaque
{
  std::lock_guard<std::mutex> l(_resourceLock);
  return _model3Ds[opaque];
}

- (void)videoWithIdentifier:(DEIdentifier)identifier resultHandler:(void (^)(NSURL *_Nullable videoURL))resultHandler
{
  if ([[DRPhotoLibrary sharedLibrary] resourceIsFromPhotoLibrary:identifier]) {
    [[DRPhotoLibrary sharedLibrary] videoURLWithIdentifier:identifier resultHandler:resultHandler];
  } else {
    NSURL *videoURL = [self videoURLWithId:identifier];
    DESafeCallBlock(resultHandler, videoURL);
  }
}

#pragma mark - Pixel Buffers

- (std::shared_ptr<diamond::media::DRPixelBuffer>)_pixelBufferFromImageBuffer:
                                                    (std::shared_ptr<diamond::media::RGBAPixelBuffer>)imageBuffer
                                                               forFrameNumber:(NSInteger)frameNumber
{
  return std::make_shared<diamond::media::DRPixelBuffer>(
    frameNumber,
    imageBuffer,
    diamond::engine::CameraType::FrontFacing, // Just say it is front facing
    false // Does not need mirroring
  );
}

- (std::shared_ptr<diamond::media::DRPixelBuffer>)pixelBufferFromImageID:(diamond::engine::ID)opaque
{
  if (auto it = _cachedImageBuffers.find(opaque); it != _cachedImageBuffers.end()) {
    // We have a cached image buffer, so reuse it with the next frame/time.
    NSInteger &frame = it->second.first;
    auto imageBuffer = it->second.second;

    // Increment the frame
    frame++;

    return [self _pixelBufferFromImageBuffer:imageBuffer forFrameNumber:frame];
  } else {
    folly::not_null_unique_ptr<diamond::renderer::DRImageResponse> imageResponse = [self imageWithId:opaque
                                                                                             forSize:_screenSize
                                                                                           withScale:_screenScale];
    if (DRImage *image = imageResponse->image()) {
      // Cache the the image as rgba buffer so we can reuse it on subsequent frames.
      const diamond::media::PresentationTime presentationTime(0ll);
      auto buff =
        diamond::renderer::RGBAPixelBufferFromDRImage(image, false, presentationTime, _bufferPoolHolder.bufferPool);
      _cachedImageBuffers[opaque] = std::make_pair(0, buff);
      return [self _pixelBufferFromImageBuffer:buff forFrameNumber:0];
    } else {
      // Not found, so try to load it so it will be available in a future frame.
      [self requireResource:opaque];
      return nullptr;
    }
  }
}

#pragma mark - Desired Resources

- (BOOL)needsToRequestResource:(diamond::engine::ID)resourceID
{
  // Check that resource has not already been required.
  if ([self checkResourceAdded:resourceID]) {
    return NO;
  }

  // Do not request resources provided by the photo library directly.
  if ([[DRPhotoLibrary sharedLibrary] resourceIsFromPhotoLibrary:resourceID]) {
    return NO;
  }

  return YES;
}

- (void)requireResource:(diamond::engine::ID)resourceID
{
  if ([self needsToRequestResource:resourceID]) {
    [_desiredResources addObject:@(resourceID)];
  }
}

- (BOOL)checkResourceAdded:(diamond::engine::ID)resourceID
{
  return [_images objectForIdentifier:resourceID] != nil || [_videos objectForIdentifier:resourceID] != nil ||
    [_sounds objectForIdentifier:resourceID] != nil || [_keyframes objectForIdentifier:resourceID] != nil ||
    [_lottieAnimations objectForIdentifier:resourceID] != nil || [_model3Ds objectForIdentifier:resourceID] != nil;
}

- (NSSet<NSNumber *> *)desiredResources
{
  return [_desiredResources copy];
}

- (void)resetDesiredResources
{
  [_desiredResources removeAllObjects];
}

@end

NS_ASSUME_NONNULL_END
