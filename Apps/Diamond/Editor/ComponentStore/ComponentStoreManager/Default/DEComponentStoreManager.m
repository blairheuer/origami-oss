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

#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEComponentStoreManager ()
- (instancetype)initPrivate;
@end

@implementation DEComponentStoreManager

+ (instancetype)sharedInstance
{
  static DEComponentStoreManager *sharedInstance;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[DEComponentStoreManager alloc] initPrivate];
  });
  return sharedInstance;
}

- (instancetype)initPrivate
{
  return [super init];
}

static NSError *_unsupportedError(void)
{
  return [NSError errorWithDomain:NSCocoaErrorDomain code:NSFeatureUnsupportedError userInfo:nil];
}

#pragma mark - DEComponentStore

- (BOOL)componentStoreIsAvailable
{
  return NO;
}

- (void)addComponentStoreObserver:(id<DEComponentStoreObserver>)observer
{
}

- (void)removeComponentStoreObserver:(id<DEComponentStoreObserver>)observer
{
}

- (void)componentStoreSetup
{
}

- (void)componentStoreGetAllAvailableLibraries:(void (^)(NSArray<DEComponentStoreLibrary *> *libraries,
                                                         NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, @[], nil);
}

- (nullable NSArray<DEComponentStoreLibrary *> *)componentStoreGetCachedAllAvailableLibraries
{
  return nil;
}

- (void)preInstallComponentLibraries
{
}

- (void)componentStoreSyncAllAvailableLibraries
{
}

- (void)componentStoreGetLibraryWithIdentifier:(NSString *)libraryIdentifier
                                      callback:(void (^)(DEComponentStoreLibrary *_Nullable library,
                                                         NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, nil, nil);
}

- (void)componentStoreUpdateInstalledLibraries
{
}

- (void)componentStoreGetLibraryInstallations:
  (void (^)(NSArray<DEComponentStoreLibraryInstallation *> *libraryInstallations, NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, @[], nil);
}

- (void)componentStoreInstallLibraryID:(NSString *)libraryID callback:(void (^)(NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, _unsupportedError());
}

- (void)componentStoreDownloadLibraryID:(NSString *)libraryID callback:(void (^)(NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, _unsupportedError());
}

- (void)componentStoreUninstallLibraryID:(NSString *)libraryID callback:(void (^)(NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, _unsupportedError());
}

- (void)componentStoreSetEnabled:(BOOL)enabled forInstalledLibraryID:(NSString *)libraryID
{
}

- (BOOL)componentStoreLibraryWithIDIsInstalled:(NSString *)libraryID
{
  return NO;
}

- (nullable NSURL *)componentStoreGetURLForLibraryID:(NSString *)libraryID
{
  return nil;
}

- (void)componentStoreGetAllAvailableCategories:(void (^)(NSOrderedSet<DEComponentStoreCategoryModel *> *categories,
                                                          NSError *_Nullable error))callback
{
  DESafeCallBlock(callback, [NSOrderedSet orderedSet], nil);
}

- (nullable NSString *)componentStoreMigratedSystemIDForLegacySystemID:(NSString *)legacySystemID
                                                            systemName:(NSString *)systemName
{
  return nil;
}

- (nullable NSString *)componentStoreLegacySystemIDForSystemID:(NSString *)systemID
{
  return nil;
}

- (NSArray<DEComponentLibraryPipeline *> *)
  componentStoreUploadPipelinesForSystemInfoModel:(DEComponentPublishingSystemInfoModel *)systemInfoModel
                                     makerFileURL:(NSURL *)makerFileURL
                                 diskWriterResult:
                                   (DEComponentLibraryDiskWriterResult *_Nullable (^)(void))diskWriterResult
                                            error:(NSError *_Nullable *_Nullable)error
{
  return @[];
}

- (BOOL)componentStoreUserIsLoggedIn
{
  return NO;
}

- (void)componentStoreLogInWithCompletion:(void (^)(BOOL loggedIn))completion
{
  dispatch_async(dispatch_get_main_queue(), ^{
    DESafeCallBlock(completion, NO);
  });
}

- (void)componentStoreCheckPublishingAccess:(void (^)(DEComponentStorePublishingAccess access))completion
{
  dispatch_async(dispatch_get_main_queue(), ^{
    DESafeCallBlock(completion, DEComponentStorePublishingAccessFailed);
  });
}

@end

NS_ASSUME_NONNULL_END
