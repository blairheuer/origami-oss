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

#import "DRAVPlayerItemCreator.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/CGImageHelpers.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DPair.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DRAVRequestItemPlayerItemRequestMatchHandler)(NSURL *url,
                                                             AVPlayer *player,
                                                             DRAVPlayerItemCreatorBlock completion);

typedef void (^DRAVRequestItemImageRequestMatchHandler)(AVAsset *asset, CMTime time, DRAVGetImageBlock);

typedef NS_ENUM(NSUInteger, DRAVRequestItemSubtypes) {
  DRAVRequestItemSubtypesPlayerItemRequest,
  DRAVRequestItemSubtypesImageRequest,
};

// Private object to enqueue the request.
//
// Unfortunately we can't use remodel because blocks are not NSCoding nor have equality so we need to implement that manually.
@interface _DRAVRequestItem : NSObject
D_INIT_AND_NEW_UNAVAILABLE
+ (instancetype)imageRequestWithAsset:(AVAsset *)asset atTime:(CMTime)atTime completion:(DRAVGetImageBlock)block;

+ (instancetype)playerItemRequestWithUrl:(NSURL *)url
                                  player:(AVPlayer *)player
                              completion:(DRAVPlayerItemCreatorBlock)completion;

- (void)matchPlayerItemRequest:(nullable NS_NOESCAPE __unsafe_unretained DRAVRequestItemPlayerItemRequestMatchHandler)
                                 playerItemRequestMatchHandler
                  imageRequest:(nullable NS_NOESCAPE __unsafe_unretained DRAVRequestItemImageRequestMatchHandler)
                                 imageRequestMatchHandler;

@end

@implementation _DRAVRequestItem {
  DRAVRequestItemSubtypes _subtype;
  NSURL *_url;
  AVAsset *_asset;
  CMTime _time;
  AVPlayer *_player;
  DRAVPlayerItemCreatorBlock _playerItemCompletion;
  DRAVGetImageBlock _imageRequestCompletion;
  NSUUID *_uid;
}

+ (instancetype)imageRequestWithAsset:(AVAsset *)asset atTime:(CMTime)atTime completion:(DRAVGetImageBlock)block
{
  _DRAVRequestItem *object = [(Class)self new];
  object->_subtype = DRAVRequestItemSubtypesImageRequest;
  object->_asset = asset;
  object->_time = atTime;
  object->_imageRequestCompletion = [block copy];
  object->_uid = [NSUUID UUID];
  return object;
}

+ (instancetype)playerItemRequestWithUrl:(NSURL *)url
                                  player:(AVPlayer *)player
                              completion:(DRAVPlayerItemCreatorBlock)completion
{
  _DRAVRequestItem *object = [(Class)self new];
  object->_subtype = DRAVRequestItemSubtypesPlayerItemRequest;
  object->_url = url;
  object->_playerItemCompletion = [completion copy];
  object->_player = player;
  object->_uid = [NSUUID UUID];
  return object;
}

- (void)matchPlayerItemRequest:(nullable NS_NOESCAPE __unsafe_unretained DRAVRequestItemPlayerItemRequestMatchHandler)
                                 playerItemRequestMatchHandler
                  imageRequest:(nullable NS_NOESCAPE __unsafe_unretained DRAVRequestItemImageRequestMatchHandler)
                                 imageRequestMatchHandler
{
  switch (_subtype) {
    case DRAVRequestItemSubtypesPlayerItemRequest: {
      DESafeCallBlock(playerItemRequestMatchHandler, _url, _player, _playerItemCompletion);
      break;
    }
    case DRAVRequestItemSubtypesImageRequest: {
      DESafeCallBlock(imageRequestMatchHandler, _asset, _time, _imageRequestCompletion);
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DRAVRequestItemSubtypes, _subtype);
      break;
  }
}

- (NSUInteger)hash
{
  return _uid.hash;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToAVRequest:object];
}

- (BOOL)isEqualToAVRequest:(_DRAVRequestItem *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_uid == other->_uid || [_uid isEqual:other->_uid]);
}

@end

static NSString *const DRAVPlayerStatusKeyPath = @"status";
static const NSInteger kDRAVMaxProcessingRequests = 3;

@implementation DRAVPlayerItemCreator {
  NSMutableArray<_DRAVRequestItem *> *_queue;
  NSMutableArray<DPair<AVPlayerItem *, _DRAVRequestItem *> *> *_playerItems;
  NSCache<NSString *, DRImage *> *_cacheImages;
  NSMutableArray<_DRAVRequestItem *> *_processingItems;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _queue = [NSMutableArray array];
  _processingItems = [NSMutableArray array];
  _playerItems = [NSMutableArray array];
  _cacheImages = [NSCache new];

  return self;
}

+ (instancetype)sharedCreator
{
  static DRAVPlayerItemCreator *creator = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    creator = [[self alloc] init];
  });
  return creator;
}

- (void)_createPlayerItem:(_DRAVRequestItem *)request
                      url:(NSURL *)url
                   player:(AVPlayer *)player
               completion:(DRAVPlayerItemCreatorBlock)completion
{
  AVURLAsset *asset = [[AVURLAsset alloc] initWithURL:url options:nil];
  AVPlayerItem *item = [[AVPlayerItem alloc] initWithAsset:asset
                              automaticallyLoadedAssetKeys:@[ @"duration", @"playable" ]];

  [player replaceCurrentItemWithPlayerItem:item];
  [_playerItems addObject:[DPair newWithFirst:item second:request]];

  [item addObserver:self forKeyPath:DRAVPlayerStatusKeyPath options:NSKeyValueObservingOptionNew context:nil];
}

- (void)_finishedLoadingPlayerItem:(AVPlayerItem *)item
{
  [item removeObserver:self forKeyPath:DRAVPlayerStatusKeyPath];
  auto pair =
    [_playerItems de_firstObjectPassingTest:^BOOL(
                    DPair<AVPlayerItem *, _DRAVRequestItem *> *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      return [obj.first isEqual:item];
    }];
  if (!pair) {
    DEReportMustFix(@"Unexpected error, AVPlayerItem was not found in the array");
    return;
  }
  CFTimeInterval duration = 0.0;
  if (CMTIME_IS_NUMERIC(item.duration)) {
    duration = CMTimeGetSeconds(item.duration);
  }
  [pair.second
    matchPlayerItemRequest:^(
      NSURL *_Nonnull url, AVPlayer *_Nonnull player, DRAVPlayerItemCreatorBlock _Nonnull completion) {
      completion(item, duration, item.status);
    }
              imageRequest:nil];

  [_playerItems removeObject:pair];
  [_processingItems removeObject:pair.second];
  // Once this is finished we can keep processing the queue if there are remaining items.
  [self _processQueue];
}

static DRImage *_blackImage()
{
  static DRImage *image = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    // Create a black image.
    CGImageRef cgImage = diamond::cgImage::createSolidColorImage({1., 1.}, 1., {0., 0., 0., 1.});
    image = [DRImage imageWithCGImage:cgImage scale:1.0];
    CGImageRelease(cgImage);
  });
  return image;
}

- (void)_finishImageGeneration:(_DRAVRequestItem *)request
                        atTime:(CMTime)atTime
                       cgImage:(nullable CGImageRef)cgImage
                         error:(nullable NSError *)error
{
  DRImage *image;
  if (!error) {
    image = [DRImage imageWithCGImage:cgImage scale:1.0];
  } else {
    image = _blackImage();
  }

  [request matchPlayerItemRequest:nil
                     imageRequest:^(AVAsset *_Nonnull asset, CMTime time, DRAVGetImageBlock _Nonnull completion) {
                       completion(image, atTime, error ? AVAssetImageGeneratorFailed : AVAssetImageGeneratorSucceeded);
                     }];

  [_processingItems removeObject:request];
  [self _processQueue];
}

- (void)_getImageFromAsset:(_DRAVRequestItem *)request
                     asset:(AVAsset *)asset
                    atTime:(CMTime)atTime
                completion:(DRAVGetImageBlock)completion
{
  AVURLAsset *urlAsset = DESafeCastToClass(asset, AVURLAsset);
  if (urlAsset) {
    NSString *key = stringKeyFromURLAndTime(urlAsset.URL, atTime);
    if (DRImage *img = [_cacheImages objectForKey:key]) {
      [_processingItems removeObject:request];
      completion(img, atTime, AVAssetImageGeneratorSucceeded);
      return;
    }
  }

  NSArray<AVAssetTrack *> *visualTracks = [asset tracksWithMediaCharacteristic:AVMediaCharacteristicVisual];

  // If we don't have any visual tracks, then there's no point in trying to get a preview, instead we just return a black image.
  if (visualTracks.count == 0) {
    completion(_blackImage(), atTime, AVAssetImageGeneratorFailed);
    [_processingItems removeObject:request];
    [self _processQueue];
    return;
  }

  AVAssetImageGenerator *videoPreviewGenerator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
  videoPreviewGenerator.appliesPreferredTrackTransform = YES;

  CMTime time = atTime;

  if (CMTIME_IS_INVALID(time)) {
    // If we pass an invalid time, we try to find the best time for the 'Screenshot'
    // The very beginning or end of most videos, are usually black frames, so we aren't getting great previews from those parts.
    // Any other part of the video seems arbitrary, it could be at half, but right now we're getting the 20% of the video
    // hoping to get a good piece about the early beginnings on the video, and skipping the black frames at the beginning.
    Float64 duration = CMTimeGetSeconds([asset duration]);
    time = CMTimeMakeWithSeconds(duration / 5, 600);
  }

  if (@available(macOS 13.0, iOS 16, *)) {
    auto __weak weakSelf = self;
    [videoPreviewGenerator
      generateCGImageAsynchronouslyForTime:time
                         completionHandler:^(CGImageRef _Nullable image, CMTime actualTime, NSError *_Nullable error) {
                           [weakSelf _finishImageGeneration:request atTime:actualTime cgImage:image error:error];
                         }];
  } else {
    NSError *error = nil;
    CMTime actualTime;
    CGImageRef imgRef = [videoPreviewGenerator copyCGImageAtTime:time actualTime:&actualTime error:&error];
    [self _finishImageGeneration:request atTime:actualTime cgImage:imgRef error:error];
    CGImageRelease(imgRef);
  }
}

- (void)_processQueue
{
  // Initialize the counter with the current count of processingItems not the queue
  // as we want to avoid processing more items than what we have defined in kDRAVMaxProcessingRequests.
  for (NSInteger i = _processingItems.count; i < kDRAVMaxProcessingRequests; i++) {
    _DRAVRequestItem *request = [_queue firstObject];
    if (request == nil) {
      continue;
    }

    [_queue removeObjectAtIndex:0];
    [_processingItems addObject:request];

    [request
      matchPlayerItemRequest:^(
        NSURL *_Nonnull url, AVPlayer *_Nonnull player, DRAVPlayerItemCreatorBlock _Nonnull completion) {
        [self _createPlayerItem:request url:url player:player completion:completion];
      }
      imageRequest:^(AVAsset *_Nonnull asset, CMTime time, DRAVGetImageBlock _Nonnull completion) {
        [self _getImageFromAsset:request asset:asset atTime:time completion:completion];
      }];
  }
}

- (void)createAVPlayerItemWithURL:(NSURL *)url
                           player:(AVPlayer *)player
                       completion:(void (^)(AVPlayerItem *_Nullable item,
                                            CFTimeInterval duration,
                                            AVPlayerItemStatus status))completionBlock
{
  [_queue addObject:[_DRAVRequestItem playerItemRequestWithUrl:url player:player completion:completionBlock]];
  [self _processQueue];
}

static NSString *stringKeyFromURLAndTime(NSURL *url, CMTime time)
{
  NSString *strTime = @"__INVALID__";
  if (CMTIME_IS_VALID(time)) {
    strTime = (NSString *)CFBridgingRelease(CMTimeCopyDescription(NULL, time));
  }
  return [NSString stringWithFormat:@"%@:%@", url.absoluteString, strTime];
}

- (void)_addImage:(nullable DRImage *)image toCache:(NSString *)key
{
  if (image) {
    [_cacheImages setObject:image forKey:key];
  } else {
    [_cacheImages setObject:_blackImage() forKey:key];
  }
}

- (nullable DRImage *)getDRImageSyncFromURL:(NSURL *)url atTime:(CMTime)atTime
{
  NSString *key = stringKeyFromURLAndTime(url, atTime);
  DRImage *img = [_cacheImages objectForKey:key];
  if (img) {
    return img;
  }

  _DRAVRequestItem *prevItem =
    [_queue de_firstObjectPassingTest:^BOOL(_DRAVRequestItem *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      __block BOOL match = NO;
      [obj matchPlayerItemRequest:nil
                     imageRequest:^(AVAsset *_Nonnull asset, CMTime time, DRAVGetImageBlock _Nonnull) {
                       AVURLAsset *urlAsset = DESafeCastToClass(asset, AVURLAsset);
                       match = [urlAsset.URL isEqual:url] && CMTimeCompare(time, atTime) == 0;
                     }];
      return match;
    }];

  // If we already have a request for an image for the same URL and time, just bail
  if (prevItem) {
    return nil;
  }

  AVURLAsset *asset = [[AVURLAsset alloc] initWithURL:url
                                              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  auto __weak weakSelf = self;
  [_queue addObject:[_DRAVRequestItem
                      imageRequestWithAsset:asset
                                     atTime:atTime
                                 completion:^(
                                   DRImage *_Nullable image, CMTime actualTime, AVAssetImageGeneratorResult result) {
                                   [weakSelf _addImage:image toCache:key];
                                 }]];
  [self _processQueue];

  return nil;
}

- (void)getDRImageFromURL:(NSURL *)url
                   atTime:(CMTime)atTime
               completion:(void (^)(DRImage *_Nullable image, CMTime actualTime, AVAssetImageGeneratorResult result))
                            completionBlock
{
  AVURLAsset *asset = [[AVURLAsset alloc] initWithURL:url
                                              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  [_queue addObject:[_DRAVRequestItem imageRequestWithAsset:asset atTime:atTime completion:completionBlock]];
  [self _processQueue];
}

- (void)getDRImageFromItem:(AVPlayerItem *)item
                    atTime:(CMTime)atTime
                completion:(void (^)(DRImage *_Nullable image, CMTime actualTime, AVAssetImageGeneratorResult result))
                             completionBlock
{
  [_queue addObject:[_DRAVRequestItem imageRequestWithAsset:item.asset atTime:atTime completion:completionBlock]];
  [self _processQueue];
}

- (void)observeValueForKeyPath:(nullable NSString *)keyPath
                      ofObject:(nullable id)object
                        change:(nullable NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *_Nullable)context
{
  if ([keyPath isEqualToString:DRAVPlayerStatusKeyPath]) {
    AVPlayerItem *playerItem = DESafeCastToClass(object, AVPlayerItem);
    [self _finishedLoadingPlayerItem:playerItem];
  } else {
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
  }
}

@end

NS_ASSUME_NONNULL_END
