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

#import "DEAssetManagerImageFetcher.h"

#import <AppKit/AppKit.h>
#import <DesktopUIUtils/NSImage+Transformations.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSOperationQueue+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

/// The file an asset's preview is read from, or nil when it has no preview.
static NSURL *_Nullable _previewURL(DEResourceInfo *resource)
{
  switch (resource.type) {
    case DEResourceTypeVideo:
    case DEResourceTypeLottieAnimation:
      return resource.urlsForType[@(DEResourceInfoURLTypePreview)];
    case DEResourceTypeImage:
      return resource.urlsForType[@(DEResourceInfoURLTypeFile)];
    case DEResourceTypeUnknown:
    case DEResourceTypeSound:
    case DEResourceTypeDataFile:
    case DEResourceTypeScript:
    case DEResourceTypeKeyframes:
    case DEResourceTypeSparkEffect:
    case DEResourceTypeModel3D:
    default:
      return nil;
  }
}

@implementation DEAssetManagerImageFetcher {
  NSOperationQueue *_operationQueue;
  /// Loaded previews, and NSNull for files that have none, so they aren't read again.
  NSCache<NSNumber *, id> *_cache;
  /// The callers waiting for each preview being loaded, and its load.
  NSMutableDictionary<NSNumber *, NSMutableArray<void (^)(NSImage *_Nullable)> *> *_waiting;
  NSMutableDictionary<NSNumber *, NSOperation *> *_operations;
  CGFloat _imageResolution;
}

- (instancetype)initWithMaxImageResolution:(CGFloat)size
{
  self = [super init];
  if (self) {
    _imageResolution = size;
    _cache = [NSCache new];
    _waiting = [NSMutableDictionary dictionary];
    _operations = [NSMutableDictionary dictionary];
    _operationQueue = [NSOperationQueue new];
    _operationQueue.name = @"AssetManager.DEAssetManagerImageFetcher.imageFetch";
    // A few loads at a time; previews aren't the highest priority.
    _operationQueue.maxConcurrentOperationCount = 3;
    _operationQueue.qualityOfService = NSQualityOfServiceUtility;
  }
  return self;
}

- (void)fetchImageFromResource:(DEResourceInfo *)resource
   completionBlockOnMainThread:(void (^)(NSImage *_Nullable))completionBlock
{
  NSNumber *const key = @(resource.opaque);
  NSURL *const url = _previewURL(resource);
  if (!url) {
    completionBlock(nil);
    return;
  }
  if (id const cached = [_cache objectForKey:key]) {
    completionBlock(DESafeCastToClass(cached, NSImage));
    return;
  }
  if (NSMutableArray<void (^)(NSImage *_Nullable)> *const waiting = _waiting[key]) {
    [waiting addObject:[completionBlock copy]];
    return;
  }
  _waiting[key] = [NSMutableArray arrayWithObject:[completionBlock copy]];
  const CGFloat resolution = _imageResolution;
  auto __weak weakSelf = self;
  NSBlockOperation *const operation = [NSBlockOperation blockOperationWithBlock:^{
    NSImage *const image = [[[NSImage alloc] initWithContentsOfURL:url] scaleProportionally:resolution];
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf _completeImage:image key:key];
    });
  }];
  _operations[key] = operation;
  DScheduleOperations({operation}, {.queue = _operationQueue});
}

- (void)cancelFetchFromResource:(DEResourceInfo *)resource
{
  NSNumber *const key = @(resource.opaque);
  NSOperation *const operation = _operations[key];
  if (!operation || operation.isExecuting) {
    return;
  }
  [operation cancel];
  [_operations removeObjectForKey:key];
  NSArray<void (^)(NSImage *_Nullable)> *const waiting = _waiting[key];
  [_waiting removeObjectForKey:key];
  for (void (^completion)(NSImage *_Nullable) in waiting) {
    completion(nil);
  }
}

- (void)_completeImage:(nullable NSImage *)image key:(NSNumber *)key
{
  [_operations removeObjectForKey:key];
  [_cache setObject:image ?: NSNull.null forKey:key];
  NSArray<void (^)(NSImage *_Nullable)> *const waiting = _waiting[key];
  [_waiting removeObjectForKey:key];
  for (void (^completion)(NSImage *_Nullable) in waiting) {
    completion(image);
  }
}

@end

NS_ASSUME_NONNULL_END
