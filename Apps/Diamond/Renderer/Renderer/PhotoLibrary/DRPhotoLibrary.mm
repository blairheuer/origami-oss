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

#import "DRPhotoLibrary.h"

#import <algorithm>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/MapUtil.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRPhotoLibrary () <PHPhotoLibraryChangeObserver>
@end

@implementation DRPhotoLibrary {
  __weak id<DRPhotoLibraryDelegate> _delegate;
  diamond::engine::PhotoLibrary _photoLibrary;

  DIdentifierMutableDictionary<DRImage *> *_images;
  DIdentifierMutableDictionary<PHAsset *> *_assets;

  NSMutableDictionary<NSString *, PHFetchResult<PHAsset *> *> *_fetchResultsByAlbum;
  PHFetchResult<PHAsset *> *_allAssetsFetchResult;

  BOOL _fetchHasBeenCalled;
}

#pragma mark - Initializers

+ (instancetype)sharedLibrary
{
  static DRPhotoLibrary *library = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    library = [[self alloc] init];
  });
  return library;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _images = [DIdentifierMutableDictionary new];
  _assets = [DIdentifierMutableDictionary new];

  _fetchHasBeenCalled = NO;

  return self;
}

- (void)setDelegate:(nullable id<DRPhotoLibraryDelegate>)delegate
{
  _delegate = delegate;
  [_delegate photoLibraryHasBeenUpdated:_photoLibrary];
}

#pragma mark - Utilities

static DEIdentifier _identifierFromAsset(PHAsset *const asset)
{
  // strip the string for anything extra, and make it be just 36 characters.
  NSString *uuidString = [asset.localIdentifier substringToIndex:36];
  NSUUID *uuidObj = [[NSUUID alloc] initWithUUIDString:uuidString];
  union {
    uuid_t asUUID;
    uint64_t asInts[2];
  } ident;
  [uuidObj getUUIDBytes:ident.asUUID];

  DEIdentifier identifier = ident.asInts[0];
  return identifier;
}

static BOOL _sizeIsSmallerOrEqual(const CGSize &smallerSize, const CGSize &largerSize)
{
  return CGRectContainsRect(CGRectMake(0.0f, 0.0f, largerSize.width, largerSize.height),
                            CGRectMake(0.0f, 0.0f, smallerSize.width, smallerSize.height));
}

static BOOL _needsNewImageSize(CGSize requestedSize, CGSize currentSize, PHAsset *asset)
{
  const BOOL stretchToHeight = asset.pixelWidth <= asset.pixelHeight;
  CGFloat scaleFactor;

  if (stretchToHeight) {
    scaleFactor = static_cast<CGFloat>(asset.pixelHeight) / static_cast<CGFloat>(asset.pixelWidth);
  } else {
    scaleFactor = static_cast<CGFloat>(asset.pixelWidth) / static_cast<CGFloat>(asset.pixelHeight);
  }

  static const CGFloat factorPercentage = 0.9;

  const CGFloat component = std::min(requestedSize.width, requestedSize.height);
  const CGFloat adjustedWidth = stretchToHeight ? component / scaleFactor : component;
  const CGFloat adjustedHeight = stretchToHeight ? component : component / scaleFactor;
  const CGSize adjustedSize = CGSizeMake(adjustedWidth * factorPercentage, adjustedHeight * factorPercentage);
  return !_sizeIsSmallerOrEqual(adjustedSize, currentSize);
}

static diamond::engine::PhotoAlbumType _photoAlbumTypeFromCollectionType(PHAssetCollectionType type)
{
  switch (type) {
    case PHAssetCollectionTypeAlbum:
      return diamond::engine::PhotoAlbumType::ALBUM;
    case PHAssetCollectionTypeSmartAlbum:
      return diamond::engine::PhotoAlbumType::SMART_ALBUM;
    case (PHAssetCollectionType)3: // PHAssetCollectionTypeMoment, unavailable on macOS in newer SDKs
    default:
      return diamond::engine::PhotoAlbumType::ALBUM;
  }
}

static uint64_t _unixEpochTimeFromDate(NSDate *_Nullable date)
{
  return static_cast<uint64_t>(floor([date timeIntervalSince1970]));
}

static diamond::engine::PhotoAlbum _photoAlbumFromPHCollection(PHAssetCollection *const collection)
{
  return {
    .title = diamond::fromNSString(collection.localizedTitle),
    .type = _photoAlbumTypeFromCollectionType(collection.assetCollectionType),
    .estimatedCount = static_cast<uint32_t>(collection.estimatedAssetCount),
    .startDate = _unixEpochTimeFromDate(collection.startDate),
    .endDate = _unixEpochTimeFromDate(collection.endDate),
  };
}

static diamond::engine::PhotoLibraryAssetType _photoLibraryAssetTypeFrom(PHAssetMediaType type)
{
  switch (type) {
    case PHAssetMediaTypeImage:
      return diamond::engine::PhotoLibraryAssetType::IMAGE;
    case PHAssetMediaTypeVideo:
      return diamond::engine::PhotoLibraryAssetType::VIDEO;
    case PHAssetMediaTypeAudio: // Unsupported
      return diamond::engine::PhotoLibraryAssetType::UNKNOWN;
    case PHAssetMediaTypeUnknown:
      return diamond::engine::PhotoLibraryAssetType::UNKNOWN;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(PHAssetMediaType, type);
  }
}

static diamond::engine::PhotoLibraryAsset _photoLibraryAssetFromPHAsset(PHAsset *const asset)
{
  return {
    .identifier = _identifierFromAsset(asset),
    .type = _photoLibraryAssetTypeFrom(asset.mediaType),
    .naturalSize = diamond::engine::FloatVec2 {.x = static_cast<diamond::engine::Float>(asset.pixelWidth),
                                               .y = static_cast<diamond::engine::Float>(asset.pixelHeight)},
    .creationDate = _unixEpochTimeFromDate(asset.creationDate),
    .duration = asset.duration,
    .isFavorite = static_cast<bool>(asset.isFavorite),
  };
}

#pragma mark - Photo Library

- (void)fetchAndAuthorize
{
  if (_fetchHasBeenCalled) {
    return;
  }
  _fetchHasBeenCalled = YES;

  if (PHAuthorizationStatusAuthorized == [PHPhotoLibrary authorizationStatus]) {
    [self _getAllAssets];
    [[PHPhotoLibrary sharedPhotoLibrary] registerChangeObserver:self];
  } else {
    auto __weak weakSelf = self;
    [PHPhotoLibrary requestAuthorization:^(PHAuthorizationStatus status) {
      auto strongSelf = weakSelf;
      if (!strongSelf) {
        return;
      }

      switch (status) {
        case PHAuthorizationStatusAuthorized:
          [strongSelf _getAllAssets];
          [[PHPhotoLibrary sharedPhotoLibrary] registerChangeObserver:strongSelf];
          break;
        case PHAuthorizationStatusRestricted:
        case PHAuthorizationStatusDenied: {
          // User don't give us permission. Showing alert with redirection to settings
          // Getting description string from info.plist file
          dispatch_async(dispatch_get_main_queue(), ^{
#if TARGET_OS_IPHONE
            UIAlertController *alertController = [UIAlertController
              alertControllerWithTitle:@"Origami Needs Access to your Photo Library"
                               message:@"This prototype needs access to your photo library to work correctly."
                        preferredStyle:UIAlertControllerStyleAlert];

            UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:@"Cancel"
                                                                   style:UIAlertActionStyleCancel
                                                                 handler:nil];
            [alertController addAction:cancelAction];

            UIAlertAction *settingsAction = [UIAlertAction
              actionWithTitle:@"Open Settings"
                        style:UIAlertActionStyleDefault
                      handler:^(UIAlertAction *_Nonnull action) {
                        [[UIApplication sharedApplication]
                                    openURL:(NSURL *_Nonnull)[NSURL URLWithString:UIApplicationOpenSettingsURLString]
                                    options:@{ }
                          completionHandler:NULL];
                      }];
            [alertController addAction:settingsAction];

            UIViewController *vc = [UIApplication sharedApplication].delegate.window.rootViewController;
            while (vc.presentedViewController != nil) {
              vc = vc.presentedViewController;
            }
            [vc presentViewController:alertController animated:YES completion:nil];
#else
            NSAlert *alert = [NSAlert new];
            alert.messageText = NSLocalizedString(@"This prototype needs access to your photo library to work correctly.", nil);
            alert.informativeText = NSLocalizedString(@"Grant access to this application in Security & Privacy preferences, located in System Preferences.", nil);
            [alert addButtonWithTitle:NSLocalizedString(@"Open System Preferences", nil)];
            [alert addButtonWithTitle:NSLocalizedString(@"Cancel", nil)];

            NSModalResponse response = [alert runModal];
            if (response == NSAlertFirstButtonReturn) {
              // This will open system preferences right to where the Photo Library access is located.
              NSURL *url = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Photos"];
              [[NSWorkspace sharedWorkspace] openURL:url];
            }
#endif
          });
          break;
        }

        case PHAuthorizationStatusNotDetermined:
        case PHAuthorizationStatusLimited:
        default:
          break;
      }
    }];
  }
}

- (void)_pushAsset:(PHAsset *)asset onAlbum:(nullable NSString *)album
{
  diamond::engine::PhotoLibraryAsset newAsset = _photoLibraryAssetFromPHAsset(asset);

  if (_assets[newAsset.identifier] == nil) {
    _assets[newAsset.identifier] = asset;
  }

  if (album) {
    std::string strAlbum = diamond::fromNSString(album);
    auto it = _photoLibrary.assetsByAlbum.find(strAlbum);
    if (it != _photoLibrary.assetsByAlbum.end()) {
      it->second.push_back(newAsset);
    }
  } else {
    _photoLibrary.allAssets.insert(std::upper_bound(_photoLibrary.allAssets.begin(),
                                                    _photoLibrary.allAssets.end(),
                                                    newAsset,
                                                    [](const diamond::engine::PhotoLibraryAsset &r,
                                                       const diamond::engine::PhotoLibraryAsset &l) -> bool {
                                                      return (r.identifier < l.identifier);
                                                    }),
                                   newAsset);
  }
}

- (void)_removeAsset:(PHAsset *)asset onAlbum:(nullable NSString *)album
{
  diamond::engine::PhotoLibraryAsset assetToBeRemoved = _photoLibraryAssetFromPHAsset(asset);

  if (_assets[assetToBeRemoved.identifier]) {
    _assets[assetToBeRemoved.identifier] = nil;
  }

  auto removeFn = [assetToBeRemoved](const diamond::engine::PhotoLibraryAsset &a) {
    return (assetToBeRemoved.identifier == a.identifier);
  };

  if (album) {
    std::string strAlbum = diamond::fromNSString(album);
    auto it = _photoLibrary.assetsByAlbum.find(strAlbum);
    if (it != _photoLibrary.assetsByAlbum.end()) {
      auto &assetsVector = it->second;
      assetsVector.erase(std::remove_if(assetsVector.begin(), assetsVector.end(), removeFn), assetsVector.end());
    }
  } else {
    _photoLibrary.allAssets.erase(
      std::remove_if(_photoLibrary.allAssets.begin(), _photoLibrary.allAssets.end(), removeFn),
      _photoLibrary.allAssets.end());
  }
}

- (void)_addImage:(DRImage *)image withIdentifier:(DEIdentifier)identifier
{
  @synchronized(self) {
    _images[identifier] = image;
  }
}

- (void)_getAlbums
{
  _fetchResultsByAlbum = [NSMutableDictionary dictionary];
  _photoLibrary.albums.clear();
  _photoLibrary.assetsByAlbum.clear();

  PHFetchResult<PHAssetCollection *> *customAlbums =
    [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum
                                             subtype:PHAssetCollectionSubtypeAny
                                             options:nil];

  _photoLibrary.albums.reserve(customAlbums.count);
  _photoLibrary.assetsByAlbum.reserve(customAlbums.count);

  for (PHAssetCollection *collection in customAlbums) {
    auto album = _photoAlbumFromPHCollection(collection);
    _photoLibrary.albums.push_back(album);
    PHFetchResult<PHAsset *> *result = [PHAsset fetchAssetsInAssetCollection:collection options:nil];
    _fetchResultsByAlbum[collection.localizedTitle] = result;

    std::vector<diamond::engine::PhotoLibraryAsset> assets;
    assets.reserve(result.count);
    for (PHAsset *asset in result) {
      diamond::engine::PhotoLibraryAsset libraryAsset = _photoLibraryAssetFromPHAsset(asset);
      assets.push_back(libraryAsset);
    }

    _photoLibrary.assetsByAlbum[album.title] = assets;
  }
}

/// This method basically populates the whole Photo Library structs with "metadata"
/// It gets all the albums and the assets that correspond to each one of them
/// But this method does not query any actual image or video.
- (void)_getAllAssets
{
  // Clears any previous library information, to avoid inserting a duplicated asset.
  _photoLibrary = {};

  _photoLibrary.authorized = true;

  // Separately we get all the assets, in case there's no Album filtering we can safely get all assets.
  _allAssetsFetchResult = [PHAsset fetchAssetsWithOptions:nil];
  for (PHAsset *asset in _allAssetsFetchResult) {
    [self _pushAsset:asset onAlbum:nil];
  }

  // Then we get all the albums information and match the assets corresponding to each one.
  [self _getAlbums];

  [_delegate photoLibraryHasBeenUpdated:_photoLibrary];
}

- (void)requestNewImageForAssetIdentifier:(DEIdentifier)assetIdentifier withSize:(CGSize)targetSize
{
  if (PHAsset *asset = _assets[assetIdentifier]) {
    PHImageRequestOptions *requestOptions = [PHImageRequestOptions new];
#if !TARGET_OS_IPHONE && DEBUG
    // Seems to be a weird crash on `requestImageForAsset` due to some race condition that only happens on debug builds, on macOS
    // And when MetalKit framework is being linked among PhotoKit
    // More info: https://developer.apple.com/forums/thread/130746
    // All this calls are being scheduled from the main thread, but regardless of that, we need to set this as sync
    // in order to avoid that crash
    requestOptions.synchronous = YES;
#else
    requestOptions.synchronous = NO;
#endif
    requestOptions.deliveryMode = PHImageRequestOptionsDeliveryModeOpportunistic;
    auto contentMode = PHImageContentModeDefault;

    PHImageManager *manager = [PHImageManager defaultManager];
#if TARGET_OS_IPHONE
    [manager requestImageForAsset:asset
                       targetSize:targetSize
                      contentMode:contentMode
                          options:requestOptions
                    resultHandler:^void(UIImage *image, NSDictionary *info) {
                      if (image) {
                        DRImage *drImg = [DRImage imageWithCGImage:image.CGImage scale:image.scale];
                        [self _addImage:drImg withIdentifier:assetIdentifier];
                      }
                    }];
#else
    [manager requestImageForAsset:asset
                       targetSize:targetSize
                      contentMode:contentMode
                          options:requestOptions
                    resultHandler:^(NSImage *_Nullable image, NSDictionary *_Nullable info) {
                      if (image) {
                        NSRect bounds = (NSRect) {CGPointZero, image.size};
                        if (DRImage *convertedImage = [DRImage imageWithCGImage:[image CGImageForProposedRect:&bounds
                                                                                                      context:nil
                                                                                                        hints:nil]
                                                                          scale:1.0]) {
                          [self _addImage:convertedImage withIdentifier:assetIdentifier];
                        }
                      }
                    }];
#endif
  }
}

- (void)videoURLWithIdentifier:(DEIdentifier)identifier resultHandler:(void (^)(NSURL *_Nullable videoURL))resultHandler
{
  PHAsset *asset = _assets[identifier];
  if (asset == nil) {
    DESafeCallBlock(resultHandler, nil);
    return;
  }

  PHImageManager *manager = [PHImageManager defaultManager];
  [manager
    requestAVAssetForVideo:asset
                   options:nil
             resultHandler:^(AVAsset *_Nullable avAsset, AVAudioMix *_Nullable audioMix, NSDictionary *_Nullable info) {
               NSURL *url = [DESafeCastToClass(avAsset, AVURLAsset).URL fileReferenceURL];
               DESafeCallBlock(resultHandler, url);
             }];
}

- (void)videoWithIdentifier:(DEIdentifier)identifier
              resultHandler:(void (^)(AVPlayerItem *_Nullable playerItem))resultHandler
{
  if (PHAsset *asset = _assets[identifier]) {
    PHImageManager *manager = [PHImageManager defaultManager];
    [manager requestPlayerItemForVideo:asset
                               options:nil
                         resultHandler:^(AVPlayerItem *_Nullable playerItem, NSDictionary *_Nullable info) {
                           resultHandler(playerItem);
                         }];
  }
}

- (BOOL)resourceIsFromPhotoLibrary:(DEIdentifier)resource
{
  return (nil != _assets[resource]);
}

- (BOOL)resourceIsVideoFromPhotoLibrary:(DEIdentifier)resource
{
  if (PHAsset *asset = _assets[resource]) {
    return (asset.mediaType == PHAssetMediaTypeVideo);
  }
  return NO;
}

- (folly::not_null_unique_ptr<diamond::renderer::DRImageResponse>)imageWithIdentifier:(DEIdentifier)identifier
                                                                                 size:(CGSize)preSize
                                                                                scale:(CGFloat)scale
{
  using namespace diamond::renderer;
  using namespace diamond::media;

  DRImage *image;

  // This means we don't have this identifier, so we should just return nil;
  PHAsset *asset = _assets[identifier];
  if (!asset) {
    return DRImageResponse::fromStatusAndImage(ImageRequestStatus::NotFound, nil);
  }

  BOOL needsToRequestNewImage = YES;
  @synchronized(self) {
    image = _images[identifier];

    CGSize size = CGSizeMake(preSize.width * scale, preSize.height * scale);
    CGSize originalSize = CGSizeMake(static_cast<CGFloat>(asset.pixelWidth), static_cast<CGFloat>(asset.pixelHeight));

    if (_sizeIsSmallerOrEqual(originalSize, size)) {
      // If the requested size is bigger than the original size, then we just want the original size;
      size = originalSize;
    }

    // If we have an image, return it, but we might not have the correct image size...
    if (image) {
      needsToRequestNewImage = _needsNewImageSize(size, image.size, asset);
    }

    if (needsToRequestNewImage) {
      [self requestNewImageForAssetIdentifier:identifier withSize:size];
    }
  }
  return DRImageResponse::fromStatusAndImage(
    needsToRequestNewImage ? ImageRequestStatus::RequestingPhotoLibrary : ImageRequestStatus::Ready, image);
}

- (void)_removeAssets:(NSArray<PHAsset *> *)assets onAlbum:(nullable NSString *)album
{
  for (PHAsset *asset in assets) {
    [self _removeAsset:asset onAlbum:album];
  }
}

- (void)_addAssets:(NSArray<PHAsset *> *)assets onAlbum:(nullable NSString *)album
{
  for (PHAsset *asset in assets) {
    [self _pushAsset:asset onAlbum:album];
  }
}

- (void)_changedAssets:(NSArray<PHAsset *> *)assets
{
  // re-request the assets
  for (PHAsset *asset in assets) {
    DEIdentifier identifier = _identifierFromAsset(asset);
    if (auto image = _images[identifier]) {
      [self requestNewImageForAssetIdentifier:identifier withSize:image.size];
    }
  }
}

- (void)processCollectionChanges:(PHFetchResultChangeDetails *)collectionChanges onAlbum:(nullable NSString *)albumName
{
  if (collectionChanges.hasIncrementalChanges) {
    // These arrays can contain different type of objects, but we're just insterested in PHAssets
    [self _removeAssets:[collectionChanges.removedObjects filter:^BOOL(id obj) {
            return [obj isKindOfClass:[PHAsset class]];
          }]
                onAlbum:albumName];

    [self _addAssets:[collectionChanges.insertedObjects filter:^BOOL(id obj) {
            return [obj isKindOfClass:[PHAsset class]];
          }]
             onAlbum:albumName];

    // Changed assets will affect inherentely the "all assets" fetch result, so we don't need to process this individually for albums.
    if (nil == albumName) {
      [self _changedAssets:[collectionChanges.changedObjects filter:^BOOL(id obj) {
              return [obj isKindOfClass:[PHAsset class]];
            }]];
    }
  }
}

#pragma mark - Photo Library Delegate

// NOTE: This could be called from a background thread.
- (void)photoLibraryDidChange:(PHChange *)changeInfo
{
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }
    {
      PHFetchResultChangeDetails *collectionChanges =
        [changeInfo changeDetailsForFetchResult:strongSelf->_allAssetsFetchResult];
      if (collectionChanges) {
        [strongSelf processCollectionChanges:collectionChanges onAlbum:nil];
      }
    }

    [strongSelf->_fetchResultsByAlbum enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull album,
                                                                          PHFetchResult<PHAsset *> *_Nonnull collection,
                                                                          BOOL *_Nonnull stop) {
      PHFetchResultChangeDetails *collectionChanges = [changeInfo changeDetailsForFetchResult:collection];
      if (collectionChanges) {
        [strongSelf processCollectionChanges:collectionChanges onAlbum:album];
      }
    }];

    [strongSelf->_delegate photoLibraryHasBeenUpdated:strongSelf->_photoLibrary];
  });
}

@end

NS_ASSUME_NONNULL_END
