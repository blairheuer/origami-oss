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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEComponentStoreObserver;

@class DEComponentLibraryDiskWriterResult;
@class DEComponentLibraryPipeline;
@class DEComponentPublishingSystemInfoModel;
@class DEComponentStoreCategoryModel;
@class DEComponentStoreLibrary;
@class DEComponentStoreLibraryInstallation;

/**
 Whether the user can publish to the store right now.
 */
typedef NS_ENUM(NSInteger, DEComponentStorePublishingAccess) {
  DEComponentStorePublishingAccessGranted,
  DEComponentStorePublishingAccessNoConnection,
  DEComponentStorePublishingAccessFailed,
  /** The store already told the user why, for example with a certificate renewal prompt. */
  DEComponentStorePublishingAccessDenied,
};

@protocol DEComponentStore <NSObject>

/**
 Whether the component store is available in this build.
 */
@property (nonatomic, readonly) BOOL componentStoreIsAvailable;

/**
 Adds an observer of component store changes.
 @param observer The observer to which to start sending updates.
 */
- (void)addComponentStoreObserver:(id<DEComponentStoreObserver>)observer;

/**
 Removes an observer of component store changes.
 @param observer The observer to which to stop sending updates.
 */
- (void)removeComponentStoreObserver:(id<DEComponentStoreObserver>)observer;

/**
 Method to implement to do any setup on application start.
 */
- (void)componentStoreSetup;

/**
 Calls the callback with an array of available libraries from the store.
 @param callback A callback block.
 */
- (void)componentStoreGetAllAvailableLibraries:(void (^)(NSArray<DEComponentStoreLibrary *> *libraries,
                                                         NSError *_Nullable error))callback;

/**
 Returns the cached array of available libraries without loading the current array async.
 @return The cached array of available libraries, if set.
 */
- (nullable NSArray<DEComponentStoreLibrary *> *)componentStoreGetCachedAllAvailableLibraries;

- (void)preInstallComponentLibraries;

/**
 * Tells the component store to manually sync all the available libraries. This will update the
 cache and notify any observers if it changes.
 */
- (void)componentStoreSyncAllAvailableLibraries;

/**
 * @abstract Fetches a single library
 *
 * @discussion Asynchronously fetches a single library using its unique identifier.
 * Returns the library as a @c DEComponentStoreLibrary or an @c Error if one occurred during the fetching process.
 */
- (void)componentStoreGetLibraryWithIdentifier:(NSString *)libraryIdentifier
                                      callback:(void (^)(DEComponentStoreLibrary *_Nullable library,
                                                         NSError *_Nullable error))callback;

/**
 Checks for and triggers updates for installed libraries.
 */
- (void)componentStoreUpdateInstalledLibraries;

/**
 Calls the callback with array of library installations.
 @param callback A callback block.
 */
- (void)componentStoreGetLibraryInstallations:
  (void (^)(NSArray<DEComponentStoreLibraryInstallation *> *libraryInstallations, NSError *_Nullable error))callback;

/**
 Installs the library with the given identifier. Calls callback when done with error, if any.
 @param libraryID The library identifier to install.
 @param callback A callback block called when done with error, if any.
 */
- (void)componentStoreInstallLibraryID:(NSString *)libraryID callback:(void (^)(NSError *_Nullable error))callback;

/**
 Downloads the library with the given identifier to the user's Downloads folder. Calls callback when done with error, if any.
 @param libraryID The library identifier to download.
 @param callback A callback block called when done with error, if any.
 */
- (void)componentStoreDownloadLibraryID:(NSString *)libraryID callback:(void (^)(NSError *_Nullable error))callback;

/**
 Uninstalls the library at the given URL. Calls callback when done with error, if any.
 @param libraryID The library identifier to uninstall.
 @param callback A callback block called when done with error, if any.
 */
- (void)componentStoreUninstallLibraryID:(NSString *)libraryID callback:(void (^)(NSError *_Nullable error))callback;

/**
 Sets the enabled/disabled state of the specified library URL.
 @param enabled Whether the installed library URL is enabled or disabled.
 @param libraryID The identifier of the library to update the enabled/disable state.
 */
- (void)componentStoreSetEnabled:(BOOL)enabled forInstalledLibraryID:(NSString *)libraryID;

/**
 Returns whether the library with the specified library identifier is installed.
 @param libraryID The library identifier to look up the local URL for.
 @return Whether the library is installed.
 */
- (BOOL)componentStoreLibraryWithIDIsInstalled:(NSString *)libraryID;

/**
 Gets the local library URL of the specified library identifier.
 @param libraryID The library identifier to look up the local URL for.
 @return The local URL of the library, if it exists.
 */
- (nullable NSURL *)componentStoreGetURLForLibraryID:(NSString *)libraryID;

/**
 * @abstract Fetches all available categories
 *
 * @discussion Asynchonously fetches all of the available categories of the Component Store. These can either
 * be used to render content on the Store, or provide options to select in the Publishing Wizard.
 *
 * Example names of categories might be: "Data", "Views", "Design Systems", etc.
 */
- (void)componentStoreGetAllAvailableCategories:
  (void (^)(NSOrderedSet<DEComponentStoreCategoryModel *> *_Nonnull categories, NSError *_Nullable error))callback;

/**
 Returns the store system identifier for a system published before store identifiers were UUIDs.
 @param legacySystemID The pre-UUID system identifier.
 @param systemName The name of the system. Used for uniqueness when legacy identifiers collide.
 @return The store system identifier, or nil if the system was not migrated.
 */
- (nullable NSString *)componentStoreMigratedSystemIDForLegacySystemID:(NSString *)legacySystemID
                                                            systemName:(NSString *)systemName;

/**
 Returns the pre-UUID system identifier for a store system identifier.
 @param systemID The store system identifier.
 @return The legacy system identifier, or nil if the system was not migrated.
 */
- (nullable NSString *)componentStoreLegacySystemIDForSystemID:(NSString *)systemID;

/**
 Returns the pipelines that upload a library written by the disk writer to the store, in execution order.
 @param systemInfoModel The library details and store destination chosen in the publishing wizard.
 @param makerFileURL The URL of the .origami file that makes the library.
 @param diskWriterResult Returns the output of the disk writer pipeline once it has run.
 @param error Set when the pipelines cannot be created.
 @return The pipelines. Empty on error or when the store is unavailable.
 */
- (NSArray<DEComponentLibraryPipeline *> *)
  componentStoreUploadPipelinesForSystemInfoModel:(DEComponentPublishingSystemInfoModel *)systemInfoModel
                                     makerFileURL:(NSURL *)makerFileURL
                                 diskWriterResult:
                                   (DEComponentLibraryDiskWriterResult *_Nullable (^)(void))diskWriterResult
                                            error:(NSError *_Nullable *_Nullable)error;

/**
 Whether the user is logged in to the account used to publish to the store.
 */
@property (nonatomic, readonly) BOOL componentStoreUserIsLoggedIn;

/**
 Prompts the user to log in to the account used to publish to the store.
 @param completion Called on the main queue with whether the user is logged in.
 */
- (void)componentStoreLogInWithCompletion:(void (^)(BOOL loggedIn))completion;

/**
 Checks whether the user can publish to the store right now.
 @param completion Called on the main queue with the result.
 */
- (void)componentStoreCheckPublishingAccess:(void (^)(DEComponentStorePublishingAccess access))completion;

@end

NS_ASSUME_NONNULL_END
