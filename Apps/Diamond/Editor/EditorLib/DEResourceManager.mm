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

#include <algorithm>

#include <unordered_set>

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+DecodedImage.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DEStyle.h>
#import <EditorUtils/DEEditorDefines.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <EditorUtils/NSURL+ContentTypes.h>
#import <EditorUtils/NSURL+ImageScale.h>
#import <EngineBridge/DEEngineBridge.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <LottieInteropObjcSwift/LottieInteropObjcSwift-Swift.h>
#import <Model/DEIdentifier.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <RendererBase/DRContentMode.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSData+DEAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>
#import <Utils/NSImage+DEAdditions.h>
#import <Utils/NSInputStream+DEAdditions.h>
#import <diamond/foundation/media_capture.h>
#import <diamond/foundation/resource_file.h>
#import <folly/container/F14Map.h>
#import <folly/container/F14Set.h>

#import "DEDocument.h"
#import "DEFileTracker.h"
#import "DEModelController.h"
#import "DEResourceManagerDataProvider.h"
#import "DEUTTypes.h"

NS_ASSUME_NONNULL_BEGIN

#pragma mark - _DELiveResourceBookmark
@interface _DELiveResourceBookmark : NSObject
@property (nonatomic, strong) NSData *bookmarkData;
@property (nonatomic, strong) NSData *contentHash;
@end
@implementation _DELiveResourceBookmark
@end

@interface DEResourceManager ()

@property (nonatomic, readonly, weak) DEDocument *document;

@end

@implementation DEResourceManager {
  /* Contains a map of resources by their opaque */
  DIdentifierMutableDictionary<DEResourceInfo *> *_resourcesByOpaque;
  /* Contains a map of resources by their optional key */
  NSMutableDictionary<NSString *, DEResourceInfo *> *_resourcesByKey;
  /* Contains a map of NSImage previews by resource/previewType string */
  NSCache<NSString *, NSImage *> *_previewCache;
  /* For live resources this contains a cache of bookmark data and the content hash by resource opaque
   * We need both of these things to know if we should update a resource when the file changes
   */
  DIdentifierMutableDictionary<_DELiveResourceBookmark *> *_resourceBookmarkByOpaque;
  // Keeps track of the hashes (to determine external changes) for all scripts.
  NSMutableDictionary<NSURL *, NSData *> *_scriptHashesMap;
  DEFileTracker *_fileTracker;
  NSMapTable<DEResourceInfo *, NSNumber *> *_pendingUpdateCounts;

  // Used to extract resource data from either a bundle or a zip or on disk
  id<DEResourceDataProvider> _dataProvider;

  dispatch_queue_t _consistencyQueue; // Serial queue
  dispatch_queue_t _resourceLoadingQueue;

  folly::F14FastMap<unsigned long long, folly::F14FastSet<DEIdentifier>> _fileSizeResourceIdMap;
  DIdentifierDictionary<NSData *> *_resourceHashes;
  folly::F14FastSet<DEIdentifier> _privateResources;

  BOOL _checkingDuplicateFiles;
  BOOL _needsToCheckDuplicateFilesAgain;
}

@synthesize document = _document;

- (instancetype)initWithInitialDevice:(nullable DEDeviceInfo *)initialDevice document:(nullable DEDocument *)document
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _consistencyQueue = dispatch_queue_create("com.facebook.Diamond.resourceManager", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(_consistencyQueue);

  _resourcesByOpaque = [DIdentifierMutableDictionary new];
  _resourcesByKey = [NSMutableDictionary new];
  _fileTracker = [DEFileTracker new];
  _resourceHashes = [DIdentifierDictionary new];
  _pendingUpdateCounts = [NSMapTable weakToStrongObjectsMapTable];
  _previewCache = [NSCache new];
  _resourceBookmarkByOpaque = [DIdentifierMutableDictionary new];
  _scriptHashesMap = [NSMutableDictionary dictionary];
  _device = initialDevice;

  _dataProvider = [DEResourceManagerDataProvider new];

  _document = document;

  _resourceLoadingQueue =
    dispatch_queue_create("DEResourceManagerResolvingQueue",
                          dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_BACKGROUND, 0));

  return self;
}

- (BOOL)hasResources
{
  return _resourcesByOpaque.count > 0;
}

- (NSArray<DEResourceInfo *> *)resourcesBySize
{
  auto *const nonPreviewResources = [NSMutableArray<DEResourceInfo *> new];
  [_resourcesByOpaque
    enumerateObjects:^(DEIdentifier identifier, DEResourceInfo *_Nonnull object, BOOL *_Nonnull stop) {
      if (!object.isImagePreview) {
        [nonPreviewResources addObject:object];
      }
    }];
  return [nonPreviewResources sortedArrayUsingComparator:^NSComparisonResult(DEResourceInfo *a, DEResourceInfo *b) {
    return [b.fileSize compare:(a.fileSize ?: @(0))]; // Descending sorting.
  }];
}

- (void)resolveProspectiveResources:(NSArray<DEProspectiveResource *> *)resources
                         completion:(void (^)(NSArray<DEResourceInfo *> *processedResources,
                                              NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                              NSArray<DEProspectiveResource *> *failures))completion
{
  [self resolveProspectiveResources:resources completionQueue:dispatch_get_main_queue() completion:completion];
}

- (void)resolveProspectiveResources:(NSArray<DEProspectiveResource *> *)resources
                    completionQueue:(dispatch_queue_t)completionQueue
                         completion:(void (^)(NSArray<DEResourceInfo *> *processedResources,
                                              NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                              NSArray<DEProspectiveResource *> *failures))completion
{
  if (resources.count == 0) {
    // Nothing to do
    if (completion) {
      dispatch_async(completionQueue, ^{
        completion(@[], @ {}, @[]);
      });
    }
    return;
  }

  auto __weak weakSelf = self;
  // Someone is waiting for these files (a drop, a script, an agent's edit), so this runs at user-initiated priority rather
  // than the loading queue's background priority, which macOS throttles while the Mac is busy.
  dispatch_async(_resourceLoadingQueue,
                 dispatch_block_create_with_qos_class(DISPATCH_BLOCK_ENFORCE_QOS_CLASS, QOS_CLASS_USER_INITIATED, 0, ^{
                   auto strongSelf = weakSelf;
                   if (strongSelf == nil) {
                     return;
                   }

                   NSMutableArray<DEResourceInfo *> *processed = [NSMutableArray array];
                   NSMutableArray<DEProspectiveResource *> *failed = [NSMutableArray array];
                   NSMutableDictionary<NSNumber *, DEValue *> *valuesByOpaque = [NSMutableDictionary dictionary];

                   for (DEProspectiveResource *prospective in resources) {
                     [strongSelf
                       _processProspectiveResource:prospective
                                        completion:^(DEResourceInfo *reference, DEValue *value) {
                                          // Completion could be on any thread, so synchronize on main
                                          dispatch_async(completionQueue, ^{
                                            // Handle item
                                            if (reference && value) {
                                              [processed addObject:reference];
                                              valuesByOpaque[@(reference.opaque)] = value;
                                            } else {
                                              DECReportMustFix(@"Failed to create a resource reference from %@",
                                                               prospective.URL);
                                              [failed addObject:prospective];
                                            }

                                            // Check if we've processed all the items
                                            if (processed.count + failed.count == resources.count) {
                                              if (completion) {
                                                completion(processed, valuesByOpaque, failed);
                                              }
                                            }
                                          });
                                        }];
                   }
                 }));
}

- (void)uploadResourcesToEngine:(NSArray<DEResourceInfo *> *)infos
                     completion:(void (^_Nullable)(NSArray<DEResourceInfo *> *_Nullable processedResources))completion
{
  if (infos.count == 0) {
    if (completion) {
      completion(nil);
    }
    return;
  }

  // If resources are already in the engine, we don't need to process them again.
  // It's also possible that we have "duplicated" ids that we need to filter out too.
  __block std::unordered_set<DEIdentifier> uniqueOpaques;
  auto resources = [infos filter:^BOOL(DEResourceInfo *obj) {
    if (uniqueOpaques.count(obj.opaque) > 0) {
      return NO;
    }
    uniqueOpaques.emplace(obj.opaque);
    return [self resourceInfoForOpaque:obj.opaque] == nil;
  }];

  // If we have no new resources, return an empty array.
  if (resources.count == 0) {
    if (completion) {
      completion(@[]);
    }
    return;
  }

  // Copy all the resource references into our cache
  // And make sure to do this before uploading resources to engine
  // Some files are lazily loaded like images, but others need to be present immediately like JavaScript and Data file
  resources = [resources map:^id _Nullable(DEResourceInfo *_Nonnull obj) {
    return [self copyResource:obj toNewLocation:self->_cacheDirectoryURL error:nil];
  }];

  // Immediately send info to the engine. We don't want to do this on our other queue
  // because callers might submit more tasks to the engineBridge without waiting
  // for the completion block of this method.
  __block DIdentifierMutableDictionary<DEResourceInfo *> *processedResources = [DIdentifierMutableDictionary new];
  auto __weak weakSelf = self;
  for (DEResourceInfo *info in resources) {
    [self.engineBridge uploadResourceInfo:info
                          replacingOpaque:DEIdentifierInvalid
                               completion:^(DEResourceInfo *uploadedInfo) {
                                 // NOTE: This is called back on the engine bridge's serial callback queue, so safe to mutate and
                                 // check array size of processedResources here.

                                 // If the result array is nil, we already failed and handled the failure.
                                 if (processedResources == nil) {
                                   return;
                                 }

                                 // If the upload fails, we want to ignore everything else and just call the callback with nil now.
                                 if (uploadedInfo == nil) {
                                   // Make processed resouces nil to indicate that we failed, so all subsequent callbacks will just no-op.
                                   processedResources = nil;

                                   // Call the completion block, if any.
                                   if (completion) {
                                     completion(nil);
                                   }
                                   return;
                                 }

                                 // Store result.
                                 if (uploadedInfo.opaque) {
                                   processedResources[uploadedInfo.opaque] = uploadedInfo;
                                 }

                                 // Check if we are done; if any failed, we would already have bailed.
                                 if (processedResources.count == resources.count) {
                                   DIdentifierDictionary<DEResourceInfo *> *processedResourcesCopy =
                                     processedResources.immutableCopy;
                                   [weakSelf addResourcesAlreadyInEngine:processedResourcesCopy];

                                   if (completion) {
                                     completion(processedResourcesCopy.allValues);
                                   }
                                 }
                               }];
  }
}

- (BOOL)blockMainThreadUploadResourcesToEngine:(NSArray<DEResourceInfo *> *)infos
{
  __block BOOL uploadedResourcesSuccessfully = YES;

  dispatch_semaphore_t sema = dispatch_semaphore_create(0);
  [self uploadResourcesToEngine:infos
                     completion:^(NSArray<DEResourceInfo *> *processedResources) {
                       uploadedResourcesSuccessfully = (processedResources != nil);
                       dispatch_semaphore_signal(sema);
                     }];

  // 60s is a lot of time to block the main thread but hopefully we never need to get there.
  // However this should give ample space to process all the resources even if we're getting hundreds like from copying a large composition.
  bool ok = dispatch_semaphore_wait(sema, dispatch_time(DISPATCH_TIME_NOW, 60 * NSEC_PER_SEC)) == 0;
  if (!ok) {
    uploadedResourcesSuccessfully = NO;
  }

  return uploadedResourcesSuccessfully;
}

- (void)_generatePreviewForResourceIfNeeded:(DEResourceInfo *)info
                       mainThreadCompletion:(void (^_Nonnull)(NSImage *_Nullable image))completion
{
  auto __weak weakSelf = self;
  if (info.type == DEResourceTypeVideo) {
    auto videoPreviewURL = [info URLForType:DEResourceInfoURLTypePreview];
    auto videoURL = [info URLForType:DEResourceInfoURLTypeFile];
    // If it's a video and lacks a preview. We need to generate the thumbnail.
    if (!videoURL || videoPreviewURL) {
      dispatch_async(dispatch_get_main_queue(), ^{
        completion(nil);
      });
      return;
    }
    [self loadAVAsset:videoURL
           completion:^(AVURLAsset *asset,
                        CGSize size,
                        NSString *type,
                        NSImage *previewImage,
                        NSData *previewImageData,
                        CGFloat durationInSeconds) {
             auto strongSelf = weakSelf;
             if (!strongSelf) {
               return;
             }
             if (previewImageData) {
               (void)[strongSelf writeData:previewImageData toCacheForID:info.opaque extension:@"preview.png"];
               NSURL *previewURL = [strongSelf _fileURLForID:info.opaque extension:@"preview.png"];
               NSMutableDictionary<NSNumber *, NSURL *> *referenceURLs = [info.urlsForType mutableCopy];
               referenceURLs[@(DEResourceInfoURLTypePreview)] = previewURL;
               auto newResourceInfo = [info infoWithUrls:referenceURLs];

               dispatch_async(strongSelf->_consistencyQueue, ^{
                 [weakSelf _addResource:newResourceInfo];
               });
             }
             dispatch_async(dispatch_get_main_queue(), ^{
               completion(previewImage);
             });
           }];
  }
}

- (void)addResourcesAlreadyInEngine:(DIdentifierDictionary<DEResourceInfo *> *)infos
{
  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    if (auto strongSelf = weakSelf) {
      for (DEResourceInfo *info in infos.objectEnumerator) {
        [strongSelf _addResource:info];
      }

      [strongSelf _checkDuplicateFiles];

      dispatch_async(dispatch_get_main_queue(), ^{
        if (auto strongSelf2 = weakSelf) {
          [strongSelf2.delegate resourceManagerDidUpdatedResources];
        }
      });
    }
  });
}

- (void)registerPrivateResources:(NSArray<DEResourceInfo *> *)privateResources
{
  for (DEResourceInfo *resource in privateResources) {
    _privateResources.emplace(resource.opaque);
  }
}

#pragma mark - Add Resource Pipeline

- (void)_processProspectiveResource:(DEProspectiveResource *)resource
                         completion:(void (^)(DEResourceInfo *, DEValue *value))completion
{
  switch (resource.type) {
    case DEResourceTypeImage:
      [self _processImageProspectiveResource:resource completion:completion];
      break;
    case DEResourceTypeVideo:
      [self _processVideoProspectiveResource:resource completion:completion];
      break;
    case DEResourceTypeSound:
      [self _processSoundProspectiveResource:resource completion:completion];
      break;
    case DEResourceTypeDataFile:
      [self _processDataProspectiveResource:resource completion:completion];
      break;
    case DEResourceTypeScript:
      [self _processScriptProspectiveResource:resource completion:completion];
      break;
    case DEResourceTypeKeyframes:
      [self _processKeyframesResource:resource completion:completion];
      break;
    case DEResourceTypeLottieAnimation:
      [self _processLottieAnimationResource:resource completion:completion];
      break;
    case DEResourceTypeModel3D:
      [self _process3DModelResource:resource completion:completion];
      break;
    case DEResourceTypeSparkEffect:
    case DEResourceTypeUnknown:
    default:
      completion(nil, nil);
      break;
  }
}

typedef void (^_DEProcessProspectiveResourceCompletionBlock)(DEResourceInfo *_Nullable, DEValue *_Nullable value);

- (void)_processImageProspectiveResource:(DEProspectiveResource *)resource
                              completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *imageFileURL = resource.URL;
  NSData *originalImageData = resource.data;
  if (resource.source == DEProspectiveResourceSourceURL) {
    originalImageData = [NSData dataWithContentsOfURL:imageFileURL];
  }

  if (!originalImageData) {
    // We failed to open this file so we can't import it
    completion(nil, nil);
    return;
  }

  auto __weak weakSelf = self;
  CGFloat originScale = resource.originScale;
  if (originScale == DEProspectiveResourceNativeDeviceScale) {
    originScale = _device.screenScale;
  }

  CGFloat screenScale = _device.screenScale;

  [self
    convertImageDataIfNecessary:originalImageData
                    originScale:originScale
                    targetScale:screenScale
                           type:[imageFileURL UTTypeIdentifier]
                       fileName:[imageFileURL lastPathComponent]
                       callback:^(BOOL converted, NSData *imageData, NSString *type, NSString *fileName) {
                         auto strongSelf = weakSelf;
                         if (!strongSelf) {
                           completion(nil, nil);
                           return;
                         }

                         // If we've scaled the resource we need to tell the engine the new scale
                         CGFloat resourceScale = converted ? strongSelf->_device.screenScale : originScale;

                         // NOTE: If the image was converted, then we must write the new data to the cache instead of copying the original.
                         NSString *imageCacheFileName;
                         if (resource.source == DEProspectiveResourceSourceURL && imageFileURL && !converted) {
                           imageCacheFileName = [strongSelf copyFileURL:imageFileURL
                                                           toCacheForID:resource.opaque
                                                              extension:nil];
                         } else {
                           imageCacheFileName = [strongSelf writeData:imageData
                                                         toCacheForID:resource.opaque
                                                            extension:[fileName pathExtension]];
                         }
                         // Make sure we got a file name to write to since later usage can crash if we don't.
                         if (imageCacheFileName.length == 0) {
                           completion(nil, nil);
                           return;
                         }

                         NSURL *newURL = [strongSelf _fileURLForID:resource.opaque extension:[fileName pathExtension]];
                         NSMutableDictionary *referenceURLs = [@{@(DEResourceInfoURLTypeFile) : newURL} mutableCopy];

                         if (resource.liveResource) {
                           NSData *bookmarkData = nil;
                           bookmarkData = [strongSelf bookmarkDataForFileURL:imageFileURL];
                           [strongSelf writeData:bookmarkData toCacheForID:resource.opaque extension:@"bookmark"];
                           NSURL *bookmarkURL = [strongSelf _fileURLForID:resource.opaque extension:@"bookmark"];
                           referenceURLs[@(DEResourceInfoURLTypeBookmark)] = bookmarkURL;
                         }

                         NSImage *image = [NSImage de_imageWithData:imageData type:type];
                         if (!image) {
                           completion(nil, nil);
                           return;
                         }

                         CGSize size = image.size;
                         if (![[resource.URL UTTypeIdentifier] isEqualToString:UTTypePDF.identifier]) {
                           // For bitmap images, we are going to scale up/down the image, so we need to scale up/down the size.
                           CGFloat adjustment = screenScale / originScale;
                           size = (CGSize) {image.size.width * adjustment, image.size.height * adjustment};
                         }

                         DEIdentifier containerType = (DEIdentifier)diamond::engine::imageFormatForExtension(
                           diamond::fromNSString(imageCacheFileName.pathExtension));
                         if (containerType == (DEIdentifier)diamond::engine::ImageFormat::INVALID) {
                           completion(nil, nil);
                           return;
                         }

                         completion([[DEResourceInfo alloc] initWithOpaque:resource.opaque
                                                                      type:resource.type
                                                             containerType:containerType
                                                                      size:size
                                                                     scale:resourceScale
                                                                  duration:0
                                                                      name:fileName
                                                                       key:nil
                                                              documentType:nil
                                                               urlsForType:referenceURLs
                                                                  fileSize:@(imageData.length)
                                                                fileUTType:resource.URL.UTTypeIdentifier],
                                    [DEValue valueWithImage:resource.opaque]);
                       }];
}

- (void)_processVideoProspectiveResource:(DEProspectiveResource *)resource
                              completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *videoFileURL = resource.URL;

  auto __weak weakSelf = self;
  [self loadAVAsset:videoFileURL
         completion:^(AVURLAsset *asset,
                      CGSize size,
                      NSString *type,
                      NSImage *previewImage,
                      NSData *previewImageData,
                      CGFloat durationInSeconds) {
           auto strongSelf = weakSelf;
           if (!strongSelf || !asset) {
             completion(nil, nil);
             return;
           }

           NSString *videoCacheFileName = [strongSelf copyFileURL:videoFileURL
                                                     toCacheForID:resource.opaque
                                                        extension:nil];
           NSURL *fileURL = [strongSelf _fileURLForID:resource.opaque extension:[videoCacheFileName pathExtension]];
           NSMutableDictionary *referenceURLs = [@{@(DEResourceInfoURLTypeFile) : fileURL} mutableCopy];

           DEIdentifier containerType = (DEIdentifier)diamond::engine::mediaContainerForExtension(
             diamond::fromNSString(videoCacheFileName.pathExtension));
           if (containerType == (DEIdentifier)diamond::engine::MediaContainer::INVALID) {
             completion(nil, nil);
             return;
           }

           if (resource.liveResource) {
             NSData *bookmarkData = nil;
             bookmarkData = [strongSelf bookmarkDataForFileURL:videoFileURL];
             [strongSelf writeData:bookmarkData toCacheForID:resource.opaque extension:@"bookmark"];
             NSURL *bookmarkURL = [strongSelf _fileURLForID:resource.opaque extension:@"bookmark"];
             referenceURLs[@(DEResourceInfoURLTypeBookmark)] = bookmarkURL;
           }

           if (previewImageData) {
             (void)[strongSelf writeData:previewImageData toCacheForID:resource.opaque extension:@"preview.png"];
             NSURL *previewURL = [strongSelf _fileURLForID:resource.opaque extension:@"preview.png"];
             referenceURLs[@(DEResourceInfoURLTypePreview)] = previewURL;
           }

           completion([[DEResourceInfo alloc] initWithOpaque:resource.opaque
                                                        type:resource.type
                                               containerType:containerType
                                                        size:size
                                                       scale:strongSelf->_device.screenScale
                                                    duration:durationInSeconds
                                                        name:[videoFileURL lastPathComponent]
                                                         key:nil
                                                documentType:nil
                                                 urlsForType:referenceURLs
                                                    fileSize:nil
                                                  fileUTType:resource.URL.UTTypeIdentifier],
                      [DEValue valueWithVideo:resource.opaque]);
         }];
}

- (void)_processSoundProspectiveResource:(DEProspectiveResource *)resource
                              completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *soundFileURL = resource.URL;

  auto __weak weakSelf = self;
  [self loadAudioAVAsset:soundFileURL
              completion:^(AVURLAsset *asset, NSString *type) {
                auto strongSelf = weakSelf;
                if (!strongSelf) {
                  completion(nil, nil);
                  return;
                }
                NSString *soundCacheFileName = [strongSelf copyFileURL:soundFileURL
                                                          toCacheForID:resource.opaque
                                                             extension:nil];
                NSURL *fileURL = [strongSelf _fileURLForID:resource.opaque
                                                 extension:[soundCacheFileName pathExtension]];
                NSDictionary *referenceURLs = @{@(DEResourceInfoURLTypeFile) : fileURL};

                DEIdentifier containerType = (DEIdentifier)diamond::engine::mediaContainerForExtension(
                  diamond::fromNSString(soundCacheFileName.pathExtension));
                if (containerType == (DEIdentifier)diamond::engine::MediaContainer::INVALID) {
                  completion(nil, nil);
                  return;
                }
                completion([[DEResourceInfo alloc] initWithOpaque:resource.opaque
                                                             type:resource.type
                                                    containerType:containerType
                                                             size:CGSizeZero
                                                            scale:0
                                                         duration:CMTimeGetSeconds(asset.duration)
                                                             name:[soundFileURL lastPathComponent]
                                                              key:nil
                                                     documentType:nil
                                                      urlsForType:referenceURLs
                                                         fileSize:nil
                                                       fileUTType:soundFileURL.UTTypeIdentifier],
                           [DEValue valueWithSound:resource.opaque]); // Don't actually need the data here
              }];
}

- (void)_processKeyframesResource:(DEProspectiveResource *)resource
                       completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  // Importing Keyframes files needs the Keyframes library, which the open-source build does not include.
  completion(nil, nil);
}

- (void)_processDataProspectiveResource:(DEProspectiveResource *)resource
                             completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *resourceFileURL = resource.URL;
  NSData *fileData = resource.data;
  if (resource.source == DEProspectiveResourceSourceURL) {
    fileData = [NSData dataWithContentsOfURL:resourceFileURL];
  }

  if (!fileData) {
    // We failed to open this file so we can't import it
    completion(nil, nil);
    return;
  }

  if ([resourceFileURL.UTTypeIdentifier isEqualToString:UTTypeJSON.identifier]) {
    NSError *jsonReadError;
    NSDictionary *parsed = [NSJSONSerialization JSONObjectWithData:fileData
                                                           options:NSJSONReadingAllowFragments
                                                             error:&jsonReadError];
    if (!parsed) {
      // We failed to parse the JSON so we can't import it
      // TODO: return an error from the json here?
      DEReportMustFix(@"JSON parse error: %@", jsonReadError);
      completion(nil, nil);
      return;
    }

    NSString *cacheFileName = [self copyFileURL:resourceFileURL toCacheForID:resource.opaque extension:nil];
    NSURL *fileURL = [self _fileURLForID:resource.opaque extension:[cacheFileName pathExtension]];

    NSDictionary *referenceURLs = @{@(DEResourceInfoURLTypeFile) : fileURL};

    if (resource.liveResource) {
      NSData *bookmarkData = nil;
      bookmarkData = [self bookmarkDataForFileURL:resourceFileURL];
      [self writeData:bookmarkData toCacheForID:resource.opaque extension:@"bookmark"];
      NSURL *bookmarkURL = [self _fileURLForID:resource.opaque extension:@"bookmark"];

      referenceURLs = [referenceURLs dictionaryByAddingDictionary:@{@(DEResourceInfoURLTypeBookmark) : bookmarkURL}];
    }

    completion([[DEResourceInfo alloc] initWithOpaque:resource.opaque
                                                 type:resource.type
                                        containerType:0
                                                 size:CGSizeZero
                                                scale:0
                                             duration:0
                                                 name:resourceFileURL.lastPathComponent
                                                  key:nil
                                         documentType:nil
                                          urlsForType:referenceURLs
                                             fileSize:@(fileData.length)
                                           fileUTType:resourceFileURL.UTTypeIdentifier],
               [DEValue valueWithDataFileForOpaque:resource.opaque]);
  } else {
    DEReportMustFix(@"Unhandled file type: %@", resourceFileURL.absoluteString);

    // We don't handle this type yet
    completion(nil, nil);
  }
}

- (void)_processScriptProspectiveResource:(DEProspectiveResource *)resource
                               completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *resourceFileURL = resource.URL;
  NSData *fileData = resource.data;
  if (resource.source == DEProspectiveResourceSourceURL) {
    fileData = [NSData dataWithContentsOfURL:resourceFileURL];
  }

  if (!fileData) {
    // We failed to open this file so we can't import it
    completion(nil, nil);
    return;
  }

  if ([resourceFileURL.UTTypeIdentifier isEqualToString:UTTypeJavaScript.identifier]) {
    NSString *cacheFileName;
    if (resource.source == DEProspectiveResourceSourceURL && resourceFileURL) {
      cacheFileName = [self copyFileURL:resourceFileURL toCacheForID:resource.opaque extension:nil];
    } else {
      cacheFileName = [self writeData:fileData toCacheForID:resource.opaque extension:[resourceFileURL pathExtension]];
    }
    NSURL *fileURL = [self _fileURLForID:resource.opaque extension:[cacheFileName pathExtension]];

    NSDictionary *referenceURLs = @{@(DEResourceInfoURLTypeFile) : fileURL};

    completion([[DEResourceInfo alloc] initWithOpaque:resource.opaque
                                                 type:resource.type
                                        containerType:0
                                                 size:CGSizeZero
                                                scale:0
                                             duration:0
                                                 name:resourceFileURL.lastPathComponent
                                                  key:nil
                                         documentType:nil
                                          urlsForType:referenceURLs
                                             fileSize:@(fileData.length)
                                           fileUTType:resourceFileURL.UTTypeIdentifier],
               [DEValue valueWithScriptForOpaque:resource.opaque]);
  } else {
    DEReportMustFix(@"Unhandled file type: %@", resourceFileURL.absoluteString);
    // We don't handle this type yet
    completion(nil, nil);
  }
}

- (void)_processLottieAnimationResource:(DEProspectiveResource *)resource
                             completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *lottieFileURL = resource.URL;
  auto __weak weakSelf = self;

  [DotLottieOrigami
    loadPreviewAsPNGDataWithFilepath:lottieFileURL.path
                            progress:0.5 // Get the frame in the middle.
                                size:{256., 256.} // Size of the preview generated.
                       dispatchQueue:_resourceLoadingQueue
                          completion:^(CGSize size,
                                       double duration,
                                       NSData *_Nullable previewImageData,
                                       NSError *_Nullable error) {
                            auto strongSelf = weakSelf;
                            if (!strongSelf) {
                              completion(nil, nil);
                              return;
                            }

                            if (error) {
                              // We failed to open this file so we can't import it
                              completion(nil, nil);
                              return;
                            }

                            NSString *lottieCacheFileName = [strongSelf copyFileURL:lottieFileURL
                                                                       toCacheForID:resource.opaque
                                                                          extension:nil];
                            NSURL *fileURL = [strongSelf _fileURLForID:resource.opaque
                                                             extension:[lottieCacheFileName pathExtension]];
                            NSMutableDictionary *referenceURLs = [@{
                              @(DEResourceInfoURLTypeFile) : fileURL
                            } mutableCopy];

                            if (previewImageData) {
                              (void)[strongSelf writeData:previewImageData
                                             toCacheForID:resource.opaque
                                                extension:@"preview.png"];
                              NSURL *previewURL = [strongSelf _fileURLForID:resource.opaque extension:@"preview.png"];
                              referenceURLs[@(DEResourceInfoURLTypePreview)] = previewURL;
                            }

                            completion(
                              [[DEResourceInfo alloc]
                                initWithOpaque:resource.opaque
                                          type:resource.type
                                 containerType:static_cast<DEIdentifier>(diamond::engine::LottieFileFormat::DOT_LOTTIE)
                                          size:size
                                         scale:strongSelf->_device.screenScale
                                      duration:duration
                                          name:[lottieFileURL lastPathComponent]
                                           key:nil
                                  documentType:nil
                                   urlsForType:referenceURLs
                                      fileSize:nil
                                    fileUTType:resource.URL.UTTypeIdentifier],
                              [DEValue valueWithLottieAnimation:resource.opaque]);
                          }];
}

- (void)_process3DModelResource:(DEProspectiveResource *)resource
                     completion:(_DEProcessProspectiveResourceCompletionBlock)completion
{
  NSURL *resourceFileURL = resource.URL;
  NSData *fileData = resource.data;
  if (resource.source == DEProspectiveResourceSourceURL) {
    fileData = [NSData dataWithContentsOfURL:resourceFileURL];
  }

  if (!fileData) {
    completion(nil, nil);
    return;
  }

  NSString *cacheFileName = [self copyFileURL:resourceFileURL toCacheForID:resource.opaque extension:nil];
  NSURL *fileURL = [self _fileURLForID:resource.opaque extension:[cacheFileName pathExtension]];
  NSMutableDictionary *referenceURLs = [@{@(DEResourceInfoURLTypeFile) : fileURL} mutableCopy];

  if (resource.liveResource) {
    NSData *bookmarkData = [self bookmarkDataForFileURL:resourceFileURL];
    [self writeData:bookmarkData toCacheForID:resource.opaque extension:@"bookmark"];
    NSURL *bookmarkURL = [self _fileURLForID:resource.opaque extension:@"bookmark"];
    referenceURLs[@(DEResourceInfoURLTypeBookmark)] = bookmarkURL;
  }

  completion([[DEResourceInfo alloc] initWithOpaque:resource.opaque
                                               type:resource.type
                                      containerType:0
                                               size:CGSizeZero
                                              scale:0
                                           duration:0
                                               name:resourceFileURL.lastPathComponent
                                                key:nil
                                       documentType:nil
                                        urlsForType:referenceURLs
                                           fileSize:@(fileData.length)
                                         fileUTType:resourceFileURL.UTTypeIdentifier],
             [DEValue valueWith3DModel:resource.opaque]);
}

- (void)_removeResource:(DEResourceInfo *)info
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  const auto opaque = info.opaque;

  _resourcesByOpaque[opaque] = nil;

  {
    auto *const resourceHashes = [DIdentifierMutableDictionary mutableCopyOf:_resourceHashes];
    resourceHashes[opaque] = nil;
    _resourceHashes = [resourceHashes immutableCopy];
  }

  if (info.key.length > 0) {
    [_resourcesByKey removeObjectForKey:info.key];
  }

  auto it = _fileSizeResourceIdMap.find([info.fileSize unsignedIntegerValue]);
  if (it != _fileSizeResourceIdMap.end()) {
    it->second.erase(opaque);
    if (it->second.empty()) {
      _fileSizeResourceIdMap.erase(it);
    }
  }

  [self _resetResourcePendingUpdateCount:info];

  if ([info hasURLForType:DEResourceInfoURLTypeBookmark]) {
    // Remove cached bookmark data
    if (_DELiveResourceBookmark *const bookmark = _resourceBookmarkByOpaque[info.opaque]) {
      NSURL *const fileURL = [self _fileURLForBookmarkData:bookmark.bookmarkData];
      // Stop tracking changes to this file
      [_fileTracker stopTrackingFileURL:fileURL forResourceID:info.opaque];
      // Remove any caches
      _resourceBookmarkByOpaque[info.opaque] = nil;
    }

    // Remove any preview of normal or preview size.
    [self _clearCachedImagesForResourceID:info.opaque];
  }

  if (info.type == DEResourceTypeScript) {
    NSURL *const fileURL = [info URLForType:DEResourceInfoURLTypeFile];
    [_fileTracker stopTrackingFileURL:fileURL forResourceID:opaque];
    _scriptHashesMap[fileURL] = nil;
  }
}

- (void)_addResource:(DEResourceInfo *)info
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Register this resource if not present already
  if ([_resourcesByOpaque[info.opaque] isEqual:info]) {
    return;
  }

  // Get the file size to track it and detect duplicates.
  const DEIdentifier identifier = info.opaque;
  NSURL *const url = [info URLForType:DEResourceInfoURLTypeFile];
  const auto urlPath = url.path;
  if (!urlPath) {
    return;
  }

  // Get file kind if needed.
  if (info.fileUTType.length == 0) {
    NSString *fileUTType = url.UTTypeIdentifier;
    if (fileUTType.length > 0) {
      info = [info infoWithfileUTType:fileUTType];
    }
  }

  NSError *fileSizeError = nil;
  const auto attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:urlPath error:&fileSizeError];
  const unsigned long long fileSize = [attributes fileSize];
  NSNumber *const infoFileSize = info.fileSize;

  // Update info to contain file size if has not being assigned yet.
  // We are not tracking the size for bookmark files,
  // otherwise, we expect to have a size for each resource.
  if ([info hasURLForType:DEResourceInfoURLTypeFile]) {
    if (!infoFileSize && fileSizeError) {
      DEReportMustFix(@"Resource has an unknown file size %@", fileSizeError);
    }
    if (fileSize != [infoFileSize unsignedIntegerValue]) {
      info = [info infoWithFileSize:@(fileSize)];
    }
  }

  if (fileSize > 0 &&
      ([info hasURLForType:DEResourceInfoURLTypeFile] && ![info hasURLForType:DEResourceInfoURLTypeBookmark])) {
    // Add to file size map for duplication detection.
    _fileSizeResourceIdMap[fileSize].emplace(identifier);
  }

  // Add to dictionaries.
  _resourcesByOpaque[info.opaque] = info;
  NSString *infoKey = info.key ?: @"";
  if (infoKey.length > 0) {
    _resourcesByKey[infoKey] = info;
  }

  // Track live resources (Bookmark Type).
  if ([info hasURLForType:DEResourceInfoURLTypeBookmark]) {
    [self _resetResourcePendingUpdateCount:info];

    NSURL *bookmarkURL = [info URLForType:DEResourceInfoURLTypeBookmark];
    NSData *bookmarkData = [NSData dataWithContentsOfURL:bookmarkURL];
    NSURL *fileURL = [self _fileURLForBookmarkData:bookmarkData];

    // Calculate hash and bookmark data
    NSData *fileData = [NSData dataWithContentsOfURL:fileURL];
    NSData *contentHash = [fileData hashData];

    _DELiveResourceBookmark *bookmark = [_DELiveResourceBookmark new];
    bookmark.bookmarkData = bookmarkData;
    bookmark.contentHash = contentHash;
    _resourceBookmarkByOpaque[info.opaque] = bookmark;

    dispatch_queue_t consistencyQueue = _consistencyQueue;
    __weak DEResourceManager *weakSelf = self;
    [_fileTracker startTrackingFileURL:fileURL
                         forResourceID:info.opaque
                          withCallback:^(NSURL *trackedFileURL) {
                            dispatch_async(consistencyQueue, ^{
                              [weakSelf
                                _updateLiveResource:info
                                          atFileURL:trackedFileURL
                                         completion:^(DEResourceInfo *newInfo, _DELiveResourceBookmark *newBookmark) {
                                           [weakSelf _liveResource:info
                                                 didUpdateWithInfo:newInfo
                                                         atFileURL:fileURL
                                                          bookmark:newBookmark];
                                         }];
                            });
                          }];
  } else if (info.type == DEResourceTypeScript) {
    // We also want to track scripts.
    NSURL *fileURL = [info URLForType:DEResourceInfoURLTypeFile];
    NSData *fileData = [NSData dataWithContentsOfURL:fileURL];
    _scriptHashesMap[fileURL] = [fileData hashData];

    auto weakSelf = self;
    dispatch_queue_t consistencyQueue = _consistencyQueue;
    [_fileTracker startTrackingFileURL:fileURL
                         forResourceID:info.opaque
                          withCallback:^(NSURL *trackedFileURL) {
                            dispatch_async(consistencyQueue, ^{
                              [weakSelf _updateScript:info atFileURL:trackedFileURL];
                            });
                          }];
  }
}

- (BOOL)_shouldCheckForDuplicates:(nullable DEResourceInfo *)resource
{
  return resource
    // Private resources should be left alone
    && !_privateResources.contains(resource.opaque)
    // We don't validate duplication of JS assets since they are kind of special compared to images/videos
    && resource.type != DEResourceTypeScript;
}

- (void)_checkPotentiallyDuplicateResources:(NSArray<DEResourceInfo *> *)potentiallyDuplicateResources
                     existingResourceHashes:(DIdentifierDictionary<NSData *> *)existingResourceHashes
{
  dispatch_queue_t globalQueue = dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0);
  dispatch_queue_t ioQueue = dispatch_queue_create("", nullptr);
  dispatch_group_t group = dispatch_group_create();

  // Handle this concurrently with 4 threads.
  // Why 4? It seemed like a good number
  dispatch_semaphore_t jobSemaphore = dispatch_semaphore_create(4);
  auto *const resourceHashes = [DIdentifierMutableDictionary new];
  __block DIdentifierMutableDictionary *updatedResourceHashes = nil; // Create only if needed
  for (DEResourceInfo *resource in potentiallyDuplicateResources) {
    if (![self _shouldCheckForDuplicates:resource]) {
      continue;
    }
    // Hash exists, so just reuse it.
    if (auto *const existingResourceHash = existingResourceHashes[resource.opaque]) {
      resourceHashes[resource.opaque] = existingResourceHash;
      continue;
    }
    NSURL *const url = [resource URLForType:DEResourceInfoURLTypeFile];
    if (!url) {
      continue;
    }
    dispatch_semaphore_wait(jobSemaphore, DISPATCH_TIME_FOREVER);
    dispatch_group_async(group, globalQueue, ^{
      NSData *fileData = [NSData dataWithContentsOfURL:url];
      NSData *contentHash = [fileData hashData];
      dispatch_group_async(group, ioQueue, ^{
        resourceHashes[resource.opaque] = contentHash;
        // Store the hash for later reuse if necessary.
        if (updatedResourceHashes == nil) {
          updatedResourceHashes = [DIdentifierMutableDictionary mutableCopyOf:existingResourceHashes];
        }
        updatedResourceHashes[resource.opaque] = contentHash;
        dispatch_semaphore_signal(jobSemaphore);
      });
    });
  }

  dispatch_group_wait(group, DISPATCH_TIME_FOREVER);
  __block std::vector<std::pair<DEIdentifier, DEIdentifier>> duplicates;
  NSMutableDictionary<NSData *, NSNumber *> *const reverseMap = [NSMutableDictionary dictionary];
  [resourceHashes enumerateObjects:^(DEIdentifier identifier, id _Nonnull obj, BOOL *_Nonnull stop) {
    NSNumber *const existingObj = reverseMap[obj];
    if (existingObj != nil) {
      // This is a duplicate.
      duplicates.emplace_back(existingObj.deIdentifierValue, identifier);
    } else {
      reverseMap[obj] = @(identifier);
    }
  }];

  auto __weak weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    for (const auto &duplicate : duplicates) {
      DEResourceInfo *const info = strongSelf->_resourcesByOpaque[duplicate.first];
      DEResourceInfo *const oldInfo = strongSelf->_resourcesByOpaque[duplicate.second];
      if (!info || !oldInfo) {
        DECReportWarningIfNil(info, @"Resources %llu is missing", duplicate.first);
        DECReportWarningIfNil(oldInfo, @"Resources %llu is missing", duplicate.second);
        continue;
      }
      [strongSelf.engineBridge uploadResourceInfo:info replacingOpaque:oldInfo.opaque completion:nullptr];

      [strongSelf _removeResource:oldInfo];

      if (updatedResourceHashes == nil) {
        updatedResourceHashes = [DIdentifierMutableDictionary mutableCopyOf:existingResourceHashes];
      }
      updatedResourceHashes[oldInfo.opaque] = nil;
    }

    // If we updated the hashes, then copy that now.
    if (updatedResourceHashes != nil) {
      strongSelf->_resourceHashes = [updatedResourceHashes immutableCopy];
    }

    // Mark that we are no longer checking duplicates to allow subsequent checks.
    strongSelf->_checkingDuplicateFiles = NO;
    // If a request for checking came in while we were running, run again now.
    if (strongSelf->_needsToCheckDuplicateFilesAgain) {
      strongSelf->_needsToCheckDuplicateFilesAgain = NO;
      [strongSelf _checkDuplicateFiles];
    }
  });
}

// The basic approach for checking for duplicate here:
//
// We create a map of all resources with the file size as key
// this is our first 'hint' of a duplicate resource, we mark those as 'suspicious'
//
// The second step we take those suspicious resources and compute their md5 hash
// to be certain about being duplicates.
// Finally we replace the duplicated ones.
//
// Notes:
// We avoid going through 'Private' resources, meaning resources that come from External components
// as we cannot (should not) update them even if there are duplicates.
// We also avoid in the original count all 'live' resources as those are more meant to change overtime
// eventually if they become non-live and they are duplicated, this method will take care of them.
- (void)_checkDuplicateFiles
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // If already checking, then mark that we need to run again when done.
  if (_checkingDuplicateFiles) {
    _needsToCheckDuplicateFilesAgain = YES;
    return;
  }

  // Mark that we are checking duplicates so we only do this once at a time.
  _checkingDuplicateFiles = YES;

  // gather all the URLs that are suspicious
  NSMutableArray<DEResourceInfo *> *const suspiciousResources = [NSMutableArray new];
  for (auto const &[fileSize, identifiers] : _fileSizeResourceIdMap) {
    for (auto const &identifier : identifiers) {
      auto *const resource = _resourcesByOpaque[identifier];
      if ([self _shouldCheckForDuplicates:resource]) {
        [suspiciousResources addObject:resource];
      }
    }
  }

  // If nothing to check, then just stop.
  if (suspiciousResources.count == 0) {
    _checkingDuplicateFiles = NO;
    return;
  }

  auto __weak weakSelf = self;
  auto *const existingResourceHashes = _resourceHashes;
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
    [weakSelf _checkPotentiallyDuplicateResources:suspiciousResources existingResourceHashes:existingResourceHashes];
  });
}

- (void)_liveResource:(DEResourceInfo *)info
    didUpdateWithInfo:(DEResourceInfo *)newInfo
            atFileURL:(NSURL *)fileURL
             bookmark:(_DELiveResourceBookmark *)bookmark
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Re-add this resource so we are tracking the file with the right resource info
  [self _removeResource:info];
  [self _addResource:newInfo];

  _resourceBookmarkByOpaque[newInfo.opaque] = bookmark;

  // Mark the document as updated.
  // NOTE: We have to make sure we do this on the main thread, since it can trigger other things
  // to happen which must happen on the main thread!
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      [strongSelf.document updateChangeCount:NSChangeDone];
    }
  });

  // If the old resource had multiple pending updates, then there was at least one request
  // that was ignored while waiting for this request to finish, so we should now start
  // another update for the new resource to make sure we have the latest version.
  if ([self _resourceHasMultiplePendingUpdates:info]) {
    [self _resetResourcePendingUpdateCount:newInfo];
    [self _updateLiveResource:newInfo
                    atFileURL:fileURL
                   completion:^(DEResourceInfo *newInfo2, _DELiveResourceBookmark *newBookmark2) {
                     [weakSelf _liveResource:newInfo
                           didUpdateWithInfo:newInfo2
                                   atFileURL:fileURL
                                    bookmark:newBookmark2];
                   }];
  }
}

- (void)_finishScriptUpdateFromOldResource:(DEResourceInfo *)info
                               newResource:(DEResourceInfo *)newInfo
                                    script:(NSString *)script
                            internalUpdate:(BOOL)internalUpdate
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  // Add this resource so we are tracking the file with the right resource info
  // Note: We don't remove the old resource here since undo/redo might need it for this
  // session. Once the file is saved and closed we will lose undo history and only need
  // the scripts referenced from values in the prototype
  [self _addResource:newInfo];

  // Mark the document as updated. And also notify the delegate of the script being updated.
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      [strongSelf.document updateChangeCount:NSChangeDone];
      [strongSelf.delegate scriptUpdatedByExternalEditor:script
                                         fromOldResource:info
                                           toNewResource:newInfo
                                          internalUpdate:internalUpdate];
    }
  });

  // If the old resource had multiple pending updates, then there was at least one request
  // that was ignored while waiting for this request to finish, so we should now start
  // another update for the new resource to make sure we have the latest version.
  if ([self _resourceHasMultiplePendingUpdates:info]) {
    [self _resetResourcePendingUpdateCount:newInfo];
    [self _updateScript:newInfo atFileURL:[newInfo URLForType:DEResourceInfoURLTypeFile]];
  }
}

- (void)__updateScript:(DEResourceInfo *)info
             atFileURL:(NSURL *)fileURL
                  data:(NSData *)fileData
        internalUpdate:(BOOL)internalUpdate
{
  const DEIdentifier newIdentifier = DEIdentifierCreate();

  NSDictionary<NSNumber *, NSURL *> *urlsForType = @{
    @(DEResourceInfoURLTypeFile) : fileURL,
  };

  DEResourceInfo *newInfo = [[DEResourceInfo alloc] initWithOpaque:newIdentifier
                                                              type:DEResourceTypeScript
                                                     containerType:info.containerType
                                                              size:CGSizeZero
                                                             scale:0
                                                          duration:0
                                                              name:fileURL.lastPathComponent
                                                               key:nil
                                                      documentType:nil
                                                       urlsForType:urlsForType
                                                          fileSize:@(fileData.length)
                                                        fileUTType:fileURL.UTTypeIdentifier];

  NSString *script = [[NSString alloc] initWithData:fileData encoding:NSUTF8StringEncoding];
  dispatch_queue_t consistencyQueue = _consistencyQueue;
  auto __weak weakSelf = self;
  [self.engineBridge uploadResourceInfo:newInfo
                        replacingOpaque:info.opaque
                             completion:^(DEResourceInfo *newInfoFromEngine) {
                               dispatch_async(consistencyQueue, ^{
                                 [weakSelf _finishScriptUpdateFromOldResource:info
                                                                  newResource:newInfoFromEngine
                                                                       script:script
                                                               internalUpdate:internalUpdate];
                               });
                             }];
}

- (void)updateScript:(DEResourceInfo *)script toResourceAtURL:(NSURL *)updatedURL
{
  NSData *const data = [NSData dataWithContentsOfURL:updatedURL];
  if (!data) {
    DEReportMustFix(@"Failed to load script data for path %@", updatedURL);
    return;
  }
  // This code path is triggered by product code and we should consider it an internal update
  [self __updateScript:script atFileURL:updatedURL data:data internalUpdate:YES];
}

- (void)_updateScript:(DEResourceInfo *)info atFileURL:(NSURL *)fileURL
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  [self _incrementResourcePendingUpdateCount:info];

  // If the pending update count is greater than one, then another request is still pending
  // so we should just return now. When that request finishes, it will see the pending update
  // count and trigger another update.
  if ([self _resourceHasMultiplePendingUpdates:info]) {
    return;
  }

  if (info.type != DEResourceTypeScript) {
    DEReportMustFix(@"Error The file type must be a script: %@", info);
  }

  NSData *prevHash = _scriptHashesMap[fileURL];

  dispatch_queue_t consistencyQueue = _consistencyQueue;
  auto __weak weakSelf = self;

  [_fileTracker performBlockOnThread:^{
    NSString *filePath = fileURL.path;
    if (!filePath) {
      return;
    }
    NSData *fileData = [NSData dataWithContentsOfFile:filePath];

    // Bail early if the file hasn't actually changed!
    DECReportMustFixIfMainThread(); // do not compute hash on main thread
    auto contentHash = [fileData hashData];
    if ([contentHash isEqualToData:prevHash]) {
      dispatch_async(consistencyQueue, ^{
        auto strongSelf = weakSelf;
        if (!strongSelf) {
          return;
        }

        // If any updates came in while this was running, we have to reschedule an update.
        BOOL reschedule = [strongSelf _resourceHasMultiplePendingUpdates:info];

        // Regardless of whether we have to reschedule, we should reset the count now.
        [strongSelf _resetResourcePendingUpdateCount:info];

        if (reschedule) {
          [strongSelf _updateScript:info atFileURL:fileURL];
        }
      });
      return;
    }

    dispatch_async(consistencyQueue, ^{
      // This call comes from watching an external file change so flag it as an external edit
      [weakSelf __updateScript:info atFileURL:fileURL data:fileData internalUpdate:NO];
    });
  }];
}

- (void)_updateLiveResource:(DEResourceInfo *)info
                  atFileURL:(NSURL *)fileURL
                 completion:(void (^)(DEResourceInfo *newInfo, _DELiveResourceBookmark *newBookmark))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  [self _incrementResourcePendingUpdateCount:info];

  // If the pending update count is greater than one, then another request is still pending
  // so we should just return now. When that request finishes, it will see the pending update
  // count and trigger another update.
  if ([self _resourceHasMultiplePendingUpdates:info]) {
    return;
  }

  BOOL forceUpdate = NO; // Whether to update regardless of whether the content changed (e.g. a move).

  // Check whether the file was deleted or moved.
  _DELiveResourceBookmark *const bookmark = _resourceBookmarkByOpaque[info.opaque];
  if (!bookmark) {
    // Bookmark no longer exists, so this was already handled, don't forcibly stop tracking.
    return;
  }
  NSURL *currentURL = [self _fileURLForBookmarkData:bookmark.bookmarkData];
  if (currentURL == nil) {
    // File was deleted or does not exist on this system, so just stop tracking it and abort.
    [_fileTracker stopTrackingFileURL:fileURL forResourceID:info.opaque];
    return;
  }

  // If the file moved, then we need to force an update.
  if (![fileURL isEqualTo:currentURL]) {
    // File was moved, so force us to update and use the new url.
    forceUpdate = YES;
    fileURL = currentURL;
  }

  // Branch to the code necessary to do each type.
  // This should really get better factored so the fundamental logic is more similar
  if (info.type == DEResourceTypeImage) {
    [self _updateLiveImageResource:info
                       forceUpdate:forceUpdate
                         atFileURL:fileURL
                        currentURL:currentURL
                          bookmark:bookmark
                        completion:completion];
  } else if (info.type == DEResourceTypeDataFile || info.type == DEResourceTypeModel3D) {
    [self _updateLiveFileResource:info
                      forceUpdate:forceUpdate
                        atFileURL:fileURL
                       currentURL:currentURL
                         bookmark:bookmark
                       completion:completion];
  } else {
    DEReportMustFix(@"Attempted update live resource of unsupported type: %@", info);
  }
}

- (void)_updateLiveImageResource:(DEResourceInfo *)info
                     forceUpdate:(BOOL)forceUpdate
                       atFileURL:(NSURL *)fileURL
                      currentURL:(NSURL *)currentURL
                        bookmark:(_DELiveResourceBookmark *)bookmark
                      completion:(void (^)(DEResourceInfo *newInfo, _DELiveResourceBookmark *newBookmark))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  dispatch_queue_t consistencyQueue = _consistencyQueue;
  auto __weak weakSelf = self;
  [_fileTracker performBlockOnThread:^{
    auto strongSelf1 = weakSelf;
    if (!strongSelf1) {
      return;
    }

    NSString *filePath = fileURL.path;
    NSData *originalImageData = [NSData dataWithContentsOfFile:filePath];

    [strongSelf1
      convertImageDataIfNecessary:originalImageData
                      originScale:1
                      targetScale:1
                             type:nil
                         fileName:filePath.lastPathComponent
                         callback:^(BOOL converted, NSData *imageData, NSString *type, NSString *fileName) {
                           auto strongSelf2 = weakSelf;
                           if (!strongSelf2) {
                             return;
                           }

                           // Bail early if the file hasn't actually changed!
                           DECReportMustFixIfMainThread(); // do not compute hash on main thread
                           NSData *contentHash = [imageData hashData];
                           if (!forceUpdate && [contentHash isEqualToData:bookmark.contentHash]) {
                             dispatch_async(consistencyQueue, ^{
                               auto strongSelf3 = weakSelf;
                               if (!strongSelf3) {
                                 return;
                               }

                               // If any updates came in while this was running, we have to reschedule an update.
                               BOOL reschedule = [strongSelf3 _resourceHasMultiplePendingUpdates:info];

                               // Regardless of whether we have to reschedule, we should reset the count now.
                               [strongSelf3 _resetResourcePendingUpdateCount:info];

                               if (reschedule) {
                                 [strongSelf3 _updateLiveResource:info atFileURL:fileURL completion:completion];
                               }
                             });
                             return;
                           }

                           NSImage *image = [[NSImage alloc] initWithData:imageData];
                           if (!image) {
                             DECReportMustFix(@"Failed to initialize an NSImage from data: %@", imageData);
                             return;
                           }
                           NSImageRep *imageRep = [[image representations] firstObject];
                           CGSize size = CGSizeMake(static_cast<CGFloat>(imageRep.pixelsWide),
                                                    static_cast<CGFloat>(imageRep.pixelsHigh));

                           CGFloat scale = [fileURL scaleForImageURL];
                           if (scale == DEProspectiveResourceNativeDeviceScale) {
                             scale = 1.0;
                           }

                           const DEIdentifier newIdentifier = DEIdentifierCreate();

                           NSString *imageCacheFileName =
                             [strongSelf2 writeData:imageData
                                       toCacheForID:newIdentifier
                                          extension:[strongSelf2.class extensionForContentType:type]];

                           NSData *newBookmarkData = [strongSelf2 bookmarkDataForFileURL:fileURL];
                           NSString *bookmarkCacheFileName = [strongSelf2 writeData:newBookmarkData
                                                                       toCacheForID:newIdentifier
                                                                          extension:@"bookmark"];

                           NSDictionary<NSNumber *, NSURL *> *urlsForType = @{
                             @(DEResourceInfoURLTypeFile) : [NSURL URLWithString:imageCacheFileName],
                             @(DEResourceInfoURLTypeBookmark) :
                               [strongSelf2->_cacheDirectoryURL URLByAppendingPathComponent:bookmarkCacheFileName],
                           };
                           DEResourceInfo *newInfo = [[DEResourceInfo alloc] initWithOpaque:newIdentifier
                                                                                       type:DEResourceTypeImage
                                                                              containerType:info.containerType
                                                                                       size:size
                                                                                      scale:scale
                                                                                   duration:0
                                                                                       name:fileName
                                                                                        key:nil
                                                                               documentType:nil
                                                                                urlsForType:urlsForType
                                                                                   fileSize:@(imageData.length)
                                                                                 fileUTType:fileURL.UTTypeIdentifier];

                           dispatch_async(consistencyQueue, ^{
                             [weakSelf.engineBridge
                               uploadResourceInfo:newInfo
                                  replacingOpaque:info.opaque
                                       completion:^(DEResourceInfo *newInfoFromEngine) {
                                         dispatch_async(consistencyQueue, ^{
                                           auto strongSelf3 = weakSelf;
                                           if (!strongSelf3) {
                                             return;
                                           }

                                           // We can warm the cache as we already have the image here
                                           [strongSelf3 _setCachedImage:image
                                                          forResourceID:newInfoFromEngine.opaque
                                                            previewType:DEResourceManagerImagePreviewTypeFull];

                                           if (completion) {
                                             _DELiveResourceBookmark *newBookmark = [_DELiveResourceBookmark new];
                                             newBookmark.bookmarkData = newBookmarkData;
                                             newBookmark.contentHash = contentHash;

                                             completion(newInfoFromEngine, newBookmark);
                                           }
                                         });
                                       }];
                           });
                         }];
  }];
}

- (void)_updateLiveFileResource:(DEResourceInfo *)info
                    forceUpdate:(BOOL)forceUpdate
                      atFileURL:(NSURL *)fileURL
                     currentURL:(NSURL *)currentURL
                       bookmark:(_DELiveResourceBookmark *)bookmark
                     completion:(void (^)(DEResourceInfo *newInfo, _DELiveResourceBookmark *newBookmark))completion
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  dispatch_queue_t consistencyQueue = _consistencyQueue;
  auto __weak weakSelf = self;
  [_fileTracker performBlockOnThread:^{
    auto strongSelf1 = weakSelf;
    if (!strongSelf1) {
      return;
    }

    NSString *filePath = fileURL.path;
    NSData *fileData = [NSData dataWithContentsOfFile:filePath];

    // Bail early if the file hasn't actually changed!
    DECReportMustFixIfMainThread(); // do not compute hash on main thread
    NSData *contentHash = [fileData hashData];
    if (!forceUpdate && [contentHash isEqualToData:bookmark.contentHash]) {
      dispatch_async(consistencyQueue, ^{
        auto strongSelf3 = weakSelf;
        if (!strongSelf3) {
          return;
        }

        // If any updates came in while this was running, we have to reschedule an update.
        BOOL reschedule = [strongSelf3 _resourceHasMultiplePendingUpdates:info];

        // Regardless of whether we have to reschedule, we should reset the count now.
        [strongSelf3 _resetResourcePendingUpdateCount:info];

        if (reschedule) {
          [strongSelf3 _updateLiveResource:info atFileURL:fileURL completion:completion];
        }
      });
      return;
    }

    const DEIdentifier newIdentifier = DEIdentifierCreate();
    NSString *cacheFileName = [strongSelf1 writeData:fileData
                                        toCacheForID:newIdentifier
                                           extension:fileURL.pathExtension];

    NSData *newBookmarkData = [strongSelf1 bookmarkDataForFileURL:fileURL];
    NSString *bookmarkCacheFileName = [strongSelf1 writeData:newBookmarkData
                                                toCacheForID:newIdentifier
                                                   extension:@"bookmark"];

    dispatch_async(consistencyQueue, ^{
      auto strongSelf2 = weakSelf;
      if (!strongSelf2) {
        return;
      }

      NSDictionary<NSNumber *, NSURL *> *urlsForType = @{
        @(DEResourceInfoURLTypeFile) : [NSURL URLWithString:cacheFileName],
        @(DEResourceInfoURLTypeBookmark) :
          [strongSelf2->_cacheDirectoryURL URLByAppendingPathComponent:bookmarkCacheFileName],
      };

      DEResourceInfo *newInfo = [[DEResourceInfo alloc] initWithOpaque:newIdentifier
                                                                  type:info.type
                                                         containerType:info.containerType
                                                                  size:CGSizeZero
                                                                 scale:0
                                                              duration:0
                                                                  name:fileURL.lastPathComponent
                                                                   key:nil
                                                          documentType:nil
                                                           urlsForType:urlsForType
                                                              fileSize:@(fileData.length)
                                                            fileUTType:fileURL.UTTypeIdentifier];

      [strongSelf2.engineBridge uploadResourceInfo:newInfo
                                   replacingOpaque:info.opaque
                                        completion:^(DEResourceInfo *newInfoFromEngine) {
                                          if (completion) {
                                            dispatch_async(consistencyQueue, ^{
                                              _DELiveResourceBookmark *newBookmark = [_DELiveResourceBookmark new];
                                              newBookmark.bookmarkData = newBookmarkData;
                                              newBookmark.contentHash = contentHash;
                                              completion(newInfoFromEngine, newBookmark);
                                            });
                                          }
                                        }];
    });
  }];
}

- (NSURL *)_fileURLForBookmarkData:(NSData *)bookmarkData
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);

  BOOL bookmarkIsStale = NO;
  NSError *theError = nil;

  // TODO: This may need something like NSURLBookmarkResolutionWithSecurityScope to handle sandboxing.
  NSURL *bookmarkURL = [NSURL URLByResolvingBookmarkData:bookmarkData
                                                 options:NSURLBookmarkResolutionWithoutUI
                                           relativeToURL:self.document.fileURL
                                     bookmarkDataIsStale:&bookmarkIsStale
                                                   error:&theError];

  // TODO: If bookmarkIsStale is correct, then we are supposed to regenerate the bookmark that we store.

  if (theError || !bookmarkURL) {
    return nil;
  }

  return bookmarkURL;
}

- (nullable NSData *)bookmarkDataForFileURL:(NSURL *)fileURL
{
  DEReportMustFixIfNotMainThread();
  NSError *theError;
  NSData *bookmarkData = [fileURL bookmarkDataWithOptions:NSURLBookmarkCreationSuitableForBookmarkFile
                           includingResourceValuesForKeys:nil
                                            relativeToURL:self.document.fileURL
                                                    error:&theError];
  DECReportMustFixIfNotNil(theError, @"Failure when reading bookmark data for url %@ error: %@", fileURL, theError);
  return bookmarkData;
}

- (NSString *)debugDescription
{
  return [[super debugDescription] stringByAppendingString:_resourcesByOpaque.debugDescription];
}

#pragma mark - Resource Helpers

- (void)convertImageDataIfNecessary:(NSData *)originalImageData
                        originScale:(CGFloat)originScale
                        targetScale:(CGFloat)targetScale
                               type:(nullable NSString *)originalType
                           fileName:(NSString *)originalFileName
                           callback:
                             (void (^)(BOOL converted, NSData *imageData, NSString *type, NSString *fileName))callback
{
  BOOL adjusted = NO;
  if (originalImageData) {
    // Figure out the type if not provided.
    if (!originalType) {
      originalType = [DEResourceManager _contentTypeForImageData:originalImageData];
    }

    BOOL preservesHDRData =
      [originalType isEqualToString:@"public.radiance"] || [originalType isEqualToString:@"com.ilm.openexr-image"];

    // Convert incorrect scale or unsupported types to PNG of correct scale.
    if (!preservesHDRData &&
        (originScale != targetScale || [originalType isEqualToString:UTTypeTIFF.identifier] ||
         [originalType isEqualToString:(id)kUTTypePhotoshop] || [originalType isEqualToString:UTTypePDF.identifier])) {
      // Do the conversion on the file tracker thread to keep off of the main thread.
      [_fileTracker performBlockOnThread:^{
        // We don't want to use these images directly, but convert them to 32-bit PNG.
        NSImage *image = [[NSImage alloc] initWithData:originalImageData];

        CGFloat amountToScale = targetScale / originScale;
        CGSize desiredSize = CGSizeMake(image.size.width * amountToScale, image.size.height * amountToScale);

        // According to the documentation, setting this hint will cause CGImageForProposedRect to interpret the size
        NSDictionary *hints = @ {NSImageHintCTM : [NSAffineTransform transform]};

        CGRect inputRect = (CGRect) {.size = desiredSize};
        CGImageRef cgImage = [image CGImageForProposedRect:&inputRect context:nil hints:hints];
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithCGImage:cgImage];
        [rep setSize:desiredSize];

        NSData *adjustedImageData = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@ {}];
        NSString *adjustedType = UTTypePNG.identifier;

        // Change extension on fileName to png.
        NSString *adjustedFileName = originalFileName;
        if (adjustedFileName) {
          NSString *extension = [self.class extensionForContentType:adjustedType];
          adjustedFileName =
            [[adjustedFileName stringByDeletingPathExtension] stringByAppendingPathExtension:extension];
        }

        DCLogDebug(@"Converted image from %@ to %@.", originalType, adjustedType);
        callback(YES, adjustedImageData, adjustedType, adjustedFileName);
      }];

      adjusted = YES;
    }
  }

  // Perform callback with inputs if we did not adjust the data.
  if (!adjusted) {
    callback(NO, originalImageData, originalType, originalFileName);
  }
}

- (void)loadAVAsset:(NSURL *)fileURL
         completion:(void (^)(AVURLAsset *_Nullable asset,
                              CGSize size,
                              NSString *_Nullable type,
                              NSImage *_Nullable previewImage,
                              NSData *_Nullable previewImageData,
                              CGFloat durationInSeconds))completion
{
  AVURLAsset *asset = [AVURLAsset URLAssetWithURL:fileURL options:nil];
  [asset loadValuesAsynchronouslyForKeys:@[ @"tracks", @"duration" ]
                       completionHandler:^{
                         AVAssetTrack *track = [[asset tracksWithMediaType:AVMediaTypeVideo] firstObject];

                         // Sanity check to make sure we were able to get required info from this video file. If not we should bail now
                         AVKeyValueStatus durationStatus = [asset statusOfValueForKey:@"duration" error:nil];
                         if (durationStatus != AVKeyValueStatusLoaded || CMTimeGetSeconds(asset.duration) == 0) {
                           DECReportMustFix(@"Failed to parse video file. Duration status was %lu and duration is %f",
                                            durationStatus,
                                            CMTimeGetSeconds(asset.duration));
                           completion(nil, CGSizeZero, nil, nil, nil, 0);
                           return;
                         }

                         CGFloat duration = CMTimeGetSeconds(asset.duration);

                         CGSize size = CGSizeApplyAffineTransform(track.naturalSize, track.preferredTransform);
                         size = CGSizeMake(fabs(size.width), fabs(size.height));

                         NSString *type = [fileURL pathExtension];

                         // Generate a prevew image for the video, using the middle of the video.
                         CMTime midpoint = CMTimeMultiplyByRatio(track.asset.duration, 1, 2);
                         AVAssetImageGenerator *previewGenerator = [[AVAssetImageGenerator alloc] initWithAsset:asset];
                         // These are used in the patch graph at approximately 68x68 and in the layer inspector
                         // at approximately 168x32, so round up to 256x256 so it should fit anywhere we need, but
                         // not be massive if the video file itself is massive.
                         previewGenerator.maximumSize = CGSizeMake(256, 256.);
                         previewGenerator.appliesPreferredTrackTransform = YES;
                         CGImageRef gImage = [previewGenerator copyCGImageAtTime:midpoint actualTime:NULL error:NULL];

                         if (!gImage) {
                           completion(nil, CGSizeZero, nil, nil, nil, 0);
                           return;
                         }

                         CGSize previewSize = CGSizeMake(static_cast<CGFloat>(CGImageGetWidth(gImage)),
                                                         static_cast<CGFloat>(CGImageGetHeight(gImage)));
                         NSImage *previewImage = [[NSImage alloc] initWithCGImage:gImage size:previewSize];
                         NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithCGImage:gImage];
                         CGImageRelease(gImage);
                         [rep setSize:previewSize];
                         NSData *previewImageData = [rep representationUsingType:NSBitmapImageFileTypePNG
                                                                      properties:@ {}];

                         completion(asset, size, type, previewImage, previewImageData, duration);
                       }];
}

- (void)loadAudioAVAsset:(NSURL *)fileURL completion:(void (^)(AVURLAsset *asset, NSString *type))completion
{
  AVURLAsset *asset = [AVURLAsset URLAssetWithURL:fileURL options:nil];
  [asset loadValuesAsynchronouslyForKeys:@[ @"tracks", @"duration" ]
                       completionHandler:^{
                         NSString *type = [fileURL pathExtension];

                         completion(asset, type);
                       }];
}

+ (NSString *)extensionForContentType:(NSString *)type
{
  // Use LaunchServices to find the extension for our UTI (png/jpeg)
  UTType *const utType = [UTType typeWithIdentifier:type];
  return DECCastNonnullOrReportWarning(utType.preferredFilenameExtension);
}

// Magic byte hack from http://stackoverflow.com/a/5042365
+ (NSString *)_contentTypeForImageData:(NSData *)data
{
  // Read the first bytes of the file to determine what it is. You can
  // reference https://www.garykessler.net/library/file_sigs.html if you
  // need to add new file types.
  uint8_t bytes[10] = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0};
  [data getBytes:&bytes length:std::min(data.length, sizeof(bytes))];

  // Uses a switch to jump based on the first byte and then compare the expected
  // following bytes just for that first byte to avoid repeatedly checking all
  // the bytes for each longer pattern.
  switch (bytes[0]) {
    case 0x23: {
      static const uint8_t radiance[10] = {0x23, 0x3F, 0x52, 0x41, 0x44, 0x49, 0x41, 0x4E, 0x43, 0x45}; // #?RADIANCE
      static const uint8_t rgbe[6] = {0x23, 0x3F, 0x52, 0x47, 0x42, 0x45}; // #?RGBE
      if (!memcmp(bytes, radiance, 10) || !memcmp(bytes, rgbe, 6)) {
        return @"public.radiance";
      }
      break;
    }
    case 0x25: {
      static const uint8_t pdf[4] = {0x25, 0x50, 0x44, 0x46}; // %PDF
      if (!memcmp(bytes, pdf, 4)) {
        return UTTypePDF.identifier;
      }
      break;
    }
    case 0x47: {
      static const uint8_t gif[3] = {0x47, 0x49, 0x46}; // GIF87a or GIF89a
      if (!memcmp(bytes, gif, 3)) {
        return UTTypeGIF.identifier;
      }
      break;
    }
    case 0xFF: {
      static const uint8_t jpg[2] = {0xFF, 0xD8};
      if (!memcmp(bytes, jpg, 2)) {
        return UTTypeJPEG.identifier;
      }
      break;
    }
    case 0x38: {
      static const uint8_t psd[4] = {0x38, 0x42, 0x50, 0x53}; // 8BPS
      if (!memcmp(bytes, psd, 4)) {
        return (id)kUTTypePhotoshop;
      }
      break;
    }
    case 0x52: {
      static const uint8_t webp[4] = {0x52, 0x49, 0x46, 0x46}; // RIFF
      if (!memcmp(bytes, webp, 4)) {
        return UTTypeWebP.identifier;
      }
      break;
    }
    case 0x76: {
      static const uint8_t exr[4] = {0x76, 0x2F, 0x31, 0x01};
      if (!memcmp(bytes, exr, 4)) {
        return @"com.ilm.openexr-image";
      }
      break;
    }
    case 0x57: {
      static const uint8_t webp[4] = {0x57, 0x45, 0x42, 0x50}; // WEBP
      if (!memcmp(bytes, webp, 4)) {
        return UTTypeWebP.identifier;
      }
      break;
    }
    case 0x49: {
      static const uint8_t tif_ii[4] = {0x49, 0x49, 0x2A, 0x00}; // II*.
      if (!memcmp(bytes, tif_ii, 4)) {
        return UTTypeTIFF.identifier;
      }
      break;
    }
    case 0x40: {
      static const uint8_t tif_mm[4] = {0x4D, 0x4D, 0x00, 0x2A}; // MM.*
      if (!memcmp(bytes, tif_mm, 4)) {
        return UTTypeTIFF.identifier;
      }
      break;
    }
    case 0x89: {
      static const uint8_t png[8] = {0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A}; // %PNG....
      if (!memcmp(bytes, png, 8)) {
        return UTTypePNG.identifier;
      }
      break;
    }
    default:
      break;
  }

  return nil;
}

#pragma mark - pending update count

- (void)_incrementResourcePendingUpdateCount:(DEResourceInfo *)info
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  NSInteger pendingUpdateCount = [[_pendingUpdateCounts objectForKey:info] integerValue];
  [_pendingUpdateCounts setObject:@(pendingUpdateCount + 1) forKey:info];
}

- (void)_resetResourcePendingUpdateCount:(DEResourceInfo *)info
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  [_pendingUpdateCounts removeObjectForKey:info];
}

- (BOOL)_resourceHasMultiplePendingUpdates:(DEResourceInfo *)info
{
  DEReportMustFixIfNotOnMarkedQueue(_consistencyQueue);
  NSNumber *pendingUpdateCount = [_pendingUpdateCounts objectForKey:info];
  return [pendingUpdateCount unsignedIntegerValue] > 1;
}

#pragma mark - Image Preview Cache

static BOOL _cannotPreviewResourceID(const DEIdentifier resourceID)
{
  return resourceID == DEIdentifierInvalid || diamond::engine::identifierIsVideoStreamState(resourceID);
}

static NSURL *_Nullable _previewURL(DEResourceInfo *const info)
{
  NSURL *previewURL = nil;
  if (info.type == DEResourceTypeImage) {
    previewURL = [info URLForType:DEResourceInfoURLTypeFile];
  } else if (info.type == DEResourceTypeVideo || info.type == DEResourceTypeLottieAnimation) {
    previewURL = [info URLForType:DEResourceInfoURLTypePreview];
  }
  return previewURL;
}

static NSImage *_Nullable _previewImage(DEResourceInfo *const info,
                                        NSURL *const previewURL,
                                        const DEResourceManagerImagePreviewType previewType)
{
  NSImage *preview = nil;
  NSData *const data = [NSData dataWithContentsOfURL:previewURL];
  if (!data || data.length == 0) {
    // If we cannot load the data for some reason, just render a red image the same size.
    preview = [NSImage de_placeholderImageWithSize:info.size scale:info.scale];
  } else {
    // Create the image with the data.
    preview = [NSImage de_imageWithData:data type:[DEResourceManager _contentTypeForImageData:data]];
  }

  // Scale down to fit within desired size, if specified.
  CGSize maxSize;
  switch (previewType) {
    case DEResourceManagerImagePreviewTypeFull:
    default:
      // Unconstrained
      maxSize = CGSizeZero;
      break;
    case DEResourceManagerImagePreviewTypePatchPort:
      // Use the same size as defined for patch graph at the maximum zoom, so that
      // it will look good no matter how far the user is zoomed in.
      maxSize = CGSizeScale([DEStyle mediaPortSize], [DEStyle patchGraphMaxZoom]);
      break;
    case DEResourceManagerImagePreviewTypeInspectorPort:
      // NOTE: I do not know how to figure out this actual size as it is determined
      // with contraints in the inspector and is based on the width of that panel,
      // but this seems to be the maximum width that it can be. It also does a fill,
      // so we do not really want to contrain the height, just the width, but I put
      // 4 times the width as the max, so that a SUPER skinny image doesn't hurt things.
      maxSize = CGSizeMake(122, 488);
      break;
  }
  if (!CGSizeEqualToSize(maxSize, CGSizeZero)) {
    CGSize updatedPreviewSize = preview.size;
    // Apply max width if specified and actual width is larger.
    if (maxSize.width > 0. && updatedPreviewSize.width > maxSize.width) {
      updatedPreviewSize =
        CGSizeMake(maxSize.width, updatedPreviewSize.height * maxSize.width / updatedPreviewSize.width);
    }
    // Apply max height if specified and actual height is larger.
    if (maxSize.height > 0. && updatedPreviewSize.height > maxSize.height) {
      updatedPreviewSize =
        CGSizeMake(updatedPreviewSize.width * maxSize.height / updatedPreviewSize.height, maxSize.height);
    }
    // Resize image if we changed desired preview size.
    if (!CGSizeEqualToSize(preview.size, updatedPreviewSize)) {
      preview = [preview withSize:updatedPreviewSize];
    }
  }
  return preview;
}

- (NSImage *)blockMainThreadImageForResourceID:(DEIdentifier)resourceID
                                   previewType:(DEResourceManagerImagePreviewType)previewType
{
  if (_cannotPreviewResourceID(resourceID)) {
    return nil;
  }

  // Look up the preview in the cache. If not found we need
  // to lazily load this data and fill the cache.
  NSImage *preview = [self _cachedImageForResourceID:resourceID previewType:previewType];
  if (preview) {
    return preview;
  }

  __block DEResourceInfo *info = [self resourceInfoForOpaque:resourceID];
  if (!info) {
    // If the resource does not exist, it might just exist in the engine, so attempt to request it.
    // this is done in a different thread so we just need to wait and block.
    dispatch_semaphore_t waitForCompletion = dispatch_semaphore_create(0);

    [self.engineBridge
      downloadResource:resourceID
            completion:^(DEResourceInfo *downloadedInfo) {
              if (downloadedInfo) {
                info = downloadedInfo;

                [self addResourcesAlreadyInEngine:[DIdentifierDictionary newWithSingleValue:downloadedInfo
                                                                              forIdentifier:downloadedInfo.opaque]];
              }
              dispatch_semaphore_signal(waitForCompletion);
            }];

    // Wait a few seconds for the resource, if it's not availabe at that time, jus bail. Don't block forever.
    bool ok = dispatch_semaphore_wait(waitForCompletion, dispatch_time(DISPATCH_TIME_NOW, 2.0 * NSEC_PER_SEC)) == 0;
    if (!ok) {
      return nil;
    }
  }

  NSURL *const previewURL = _previewURL(info);
  // If this resource isn't previewable in the editor return nil
  if (!previewURL) {
    return nil;
  }

  // Load the data for the preview
  preview = _previewImage(info, previewURL, previewType);

  if (preview) {
    // Cache this preview
    [self _setCachedImage:preview forResourceID:info.opaque previewType:previewType];
  }
  return preview;
}

- (void)asyncImageForResourceID:(DEIdentifier)resourceID
                    previewType:(DEResourceManagerImagePreviewType)previewType
           mainThreadCompletion:(void (^_Nonnull)(NSImage *_Nullable image))completion
{
  if (_cannotPreviewResourceID(resourceID)) {
    dispatch_async(dispatch_get_main_queue(), ^{
      completion(nil);
    });
    return;
  }

  __weak auto weakSelf = self;
  dispatch_async(_consistencyQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      dispatch_async(dispatch_get_main_queue(), ^{
        completion(nil);
      });
      return;
    }

    // Look up the preview in the cache. If not found we need
    // to lazily load this data and fill the cache.
    NSImage *preview = [strongSelf _cachedImageForResourceID:resourceID previewType:previewType];
    if (preview) {
      dispatch_async(dispatch_get_main_queue(), ^{
        completion(preview);
      });
      return;
    }

    auto *const info = strongSelf->_resourcesByOpaque[resourceID];
    if (info) {
      [strongSelf _asyncImageForResourceInfo:info previewType:previewType mainThreadCompletion:completion];
      return;
    }

    // If the resource does not exist, it might just exist in the engine, so attempt to request it.
    [strongSelf.engineBridge
      downloadResource:resourceID
            completion:^(DEResourceInfo *downloadedInfo) {
              if (downloadedInfo) {
                [strongSelf
                  addResourcesAlreadyInEngine:[DIdentifierDictionary newWithSingleValue:downloadedInfo
                                                                          forIdentifier:downloadedInfo.opaque]];
                [strongSelf _asyncImageForResourceInfo:downloadedInfo
                                           previewType:previewType
                                  mainThreadCompletion:completion];
              } else {
                dispatch_async(dispatch_get_main_queue(), ^{
                  completion(nil);
                });
              }
            }];
  });
}

- (void)_asyncImageForResourceInfo:(DEResourceInfo *)info
                       previewType:(DEResourceManagerImagePreviewType)previewType
              mainThreadCompletion:(void (^_Nonnull)(NSImage *_Nullable image))completion
{
  NSURL *const previewURL = _previewURL(info);
  // If this resource isn't previewable in the editor return nil
  if (!previewURL) {
    if (info.type == DEResourceTypeVideo) {
      [self _generatePreviewForResourceIfNeeded:info mainThreadCompletion:completion];
    } else {
      dispatch_async(dispatch_get_main_queue(), ^{
        completion(nil);
      });
    }
    return;
  }

  // Load the data for the preview
  NSImage *const preview = _previewImage(info, previewURL, previewType);
  if (preview) {
    // Cache this preview
    [self _setCachedImage:preview forResourceID:info.opaque previewType:previewType];
  }

  dispatch_async(dispatch_get_main_queue(), ^{
    completion(preview);
  });
}

- (nullable DEResourceInfo *)resourceInfoForOpaque:(DEIdentifier)opaque
{
  __block DEResourceInfo *info;
  dispatch_barrier_sync(_consistencyQueue, ^{
    info = self->_resourcesByOpaque[opaque];
  });
  return info;
}

- (nullable DEResourceInfo *)resourceInfoForKey:(NSString *)key
{
  return _resourcesByKey[key];
}

- (CGSize)aspectRatioPreviewSizeForOpaque:(DEIdentifier)opaque
{
  DEResourceInfo *info = [self resourceInfoForOpaque:opaque];
  CGSize resourceSize = info.size;
  CGFloat aspectRatio = MAX(resourceSize.width, resourceSize.height) / MIN(resourceSize.width, resourceSize.height);
  CGFloat edgeWidth = MIN(300, MIN(resourceSize.width, resourceSize.height));
  if (resourceSize.width > resourceSize.height) {
    return {edgeWidth * aspectRatio, edgeWidth};
  } else {
    return {edgeWidth, edgeWidth * aspectRatio};
  }
}

#pragma mark - Tooltips

- (nullable NSString *)tooltipForResource:(DEIdentifier)opaque
{
  DEResourceInfo *info = [self resourceInfoForOpaque:opaque];
  if (!info) {
    return nil;
  }
  return info.name;
}

#pragma mark - Disk Cache

- (nullable NSString *)writeData:(NSData *)data toCacheForID:(DEIdentifier)identifier extension:(NSString *)extension
{
  NSURL *destFileURL = [self _fileURLForID:identifier extension:extension];
  BOOL written = [data writeToURL:destFileURL atomically:YES];
  DLogDebug(@"Writing data to %@: %hhd", destFileURL, written);
  return written ? [destFileURL lastPathComponent] : nil;
}

- (nullable NSData *)readDataFromCacheForID:(DEIdentifier)identifier extension:(NSString *)extension
{
  NSURL *destFileURL = [self _fileURLForID:identifier extension:extension];
  return [[NSFileManager defaultManager] contentsAtPath:[destFileURL path]];
}

- (nullable NSString *)copyFileURL:(NSURL *)fileURL
                      toCacheForID:(DEIdentifier)identifier
                         extension:(nullable NSString *)extension
{
  NSURL *destFileURL = [self _fileURLForID:identifier
                                 extension:extension ?: [[fileURL lastPathComponent] pathExtension]];
  BOOL copied = [[NSFileManager defaultManager] copyItemAtURL:fileURL toURL:destFileURL error:nil];
  NSError *existsError;
  BOOL reachable = [destFileURL checkResourceIsReachableAndReturnError:&existsError];
  if (!reachable) {
    DEReportMustFix(
      @"File %@ couldn't be copied to cache, and couldn't be found in cache with error: %@", fileURL, existsError);
    return nil;
  }

  // See if it's already in the cache
  if (!copied && reachable) {
    return [destFileURL lastPathComponent];
  }
  DLogDebug(@"Copying %@ to %@: %hhd", fileURL, destFileURL, copied);
  return copied ? [destFileURL lastPathComponent] : nil;
}

- (NSURL *)_fileURLForID:(DEIdentifier)identifier extension:(NSString *)extension
{
  DEReportMustFixIfNil(extension, @"Cannot reference cached file without an extension.");
  NSString *fileName = [NSString stringWithFormat:@"%llu.%@", identifier, extension];
  return [_cacheDirectoryURL URLByAppendingPathComponent:fileName];
}

static NSDictionary<NSNumber *, NSURL *> *_fileURLMapForResourceInfo(DEResourceInfo *resourceInfo, NSURL *tempDir)
{
  NSMutableDictionary *map = [NSMutableDictionary new];
  NSUInteger types[3] = {DEResourceInfoURLTypeFile, DEResourceInfoURLTypeBookmark, DEResourceInfoURLTypePreview};
  for (unsigned long &urlType : types) {
    if ([resourceInfo hasURLForType:(DEResourceInfoURLType)urlType]) {
      NSURL *origin = [resourceInfo URLForType:(DEResourceInfoURLType)urlType];
      map[@(urlType)] = [tempDir URLByAppendingPathComponent:[origin lastPathComponent]];
    }
  }
  return map;
}

static void _copyResourceInfoURLs(DEResourceInfo *info,
                                  NSDictionary<NSNumber *, NSURL *> *destinationURLs,
                                  id<DEResourceDataProvider> dataProvider,
                                  NSError **error)
{
  NSDictionary<NSNumber *, NSURL *> *originURLs = info.urlsForType;
  [originURLs enumerateKeysAndObjectsUsingBlock:^(NSNumber *_Nonnull key, NSURL *_Nonnull origin, BOOL *_Nonnull stop) {
    if (NSURL *destination = destinationURLs[key]) {
      // If this is the same destination we don't need to copy, we can just no-op
      const BOOL sameDestination = origin.path && [destination.path isEqualToString:origin.path];
      if (sameDestination) {
        return;
      }
      // We *always* want to copy the latest version of the resource, as we can update certain resources
      // via Origami but they will have the same filename. Without this, we can end up copying stale data
      if ([[NSFileManager defaultManager] fileExistsAtPath:destination.path]) {
        // Remove this file first
        NSError *deleteError = nil;
        if (![[NSFileManager defaultManager] removeItemAtPath:destination.path error:&deleteError]) {
          DECReportWarning(@"Failed to remove old cache file at path: %@ with error: %@",
                           destination.path,
                           deleteError.localizedDescription);
        }
      }

      BOOL copied = NO;
      NSError *localError = nil;
      // See if this file is accessable on disk - we can go the faster route of just copying
      // We don't care about the error here - if we get one then we'll fallback to reading the data from the input stream
      if ([origin checkResourceIsReachableAndReturnError:nil]) {
        copied = [[NSFileManager defaultManager] copyItemAtURL:origin toURL:destination error:&localError];
      } else {
        // Stream this file into our cache
        NSInputStream *inputStreamForFile = [dataProvider inputStreamForFileAtPath:origin.path info:info];
        copied = [inputStreamForFile streamToPath:destination.path error:&localError];
      }

      if (!copied) {
        *error = localError;
        DECReportMustFix(@"Failed to copy resource from %@ to %@ - error: %@", origin, destination, localError);
        return;
      }
    }
  }];
}

- (nullable DEResourceInfo *)copyResource:(DEResourceInfo *)resourceInfo
                            toNewLocation:(NSURL *)locationURL
                                    error:(NSError **_Nullable)error
{
  NSDictionary<NSNumber *, NSURL *> *newURLs = _fileURLMapForResourceInfo(resourceInfo, locationURL);
  NSError *localError;

  // If we don't have any URL, this means we're missing the associated file.
  if (newURLs.count == 0) {
    localError = [NSError resourceNameMissingURL:resourceInfo.name];
    DEReportWarning(@"Error %@", localError);
    if (error) {
      *error = localError;
    }
    return nil;
  }

  _copyResourceInfoURLs(resourceInfo, newURLs, _dataProvider, &localError);
  if (localError) {
    if (error) {
      *error = localError;
    }
    return nil;
  }
  return [resourceInfo infoWithUrls:newURLs];
}

- (nullable NSURL *)previewURLForMedia:(DEIdentifier)identifier
{
  DEResourceInfo *info = [self resourceInfoForOpaque:identifier];
  return [info URLForType:DEResourceInfoURLTypeFile];
}

- (NSString *)_cacheKeyForResourceID:(const DEIdentifier)resourceID
                         previewType:(const DEResourceManagerImagePreviewType)previewType
{
  return [NSString stringWithFormat:@"%llu:%lu", resourceID, static_cast<unsigned long>(previewType)];
}

- (nullable NSImage *)_cachedImageForResourceID:(const DEIdentifier)resourceID
                                    previewType:(const DEResourceManagerImagePreviewType)previewType
{
  auto *const key = [self _cacheKeyForResourceID:resourceID previewType:previewType];
  return [_previewCache objectForKey:key];
}

- (void)_setCachedImage:(NSImage *const)cachedImage
          forResourceID:(const DEIdentifier)resourceID
            previewType:(const DEResourceManagerImagePreviewType)previewType
{
  auto *const key = [self _cacheKeyForResourceID:resourceID previewType:previewType];
  [_previewCache setObject:cachedImage forKey:key];
}

- (void)_clearCachedImagesForResourceID:(const DEIdentifier)resourceID
{
  // Remove all the possible preview types for this resource.
  [_previewCache removeObjectForKey:[self _cacheKeyForResourceID:resourceID
                                                     previewType:DEResourceManagerImagePreviewTypeFull]];
  [_previewCache removeObjectForKey:[self _cacheKeyForResourceID:resourceID
                                                     previewType:DEResourceManagerImagePreviewTypePatchPort]];
  [_previewCache removeObjectForKey:[self _cacheKeyForResourceID:resourceID
                                                     previewType:DEResourceManagerImagePreviewTypeInspectorPort]];
}

@end

NS_ASSUME_NONNULL_END
