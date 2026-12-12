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

#import <Model/DEIdentifier.h>
#import <Model/DEResourceType.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEDeviceInfo;
@class DEDocument;
@class DEEngineBridge;
@class DEProspectiveResource;
@class DEResourceInfo;
@class DEValue;
@class NSImage;

NS_ASSUME_NONNULL_BEGIN

/// Different desired sizes of image previews.
typedef NS_ENUM(NSUInteger, DEResourceManagerImagePreviewType) {
  DEResourceManagerImagePreviewTypeFull,
  DEResourceManagerImagePreviewTypePatchPort,
  DEResourceManagerImagePreviewTypeInspectorPort,
};

@protocol DEResourceManagerDelegate <NSObject>

/// Callback fired after one or more resource were added/deleted or info about the assets was updated.
- (void)resourceManagerDidUpdatedResources;

/// Notifies the delegate when a script has been modified by an external editor.
- (void)scriptUpdatedByExternalEditor:(NSString *)script
                      fromOldResource:(DEResourceInfo *)oldResource
                        toNewResource:(DEResourceInfo *)newResource
                       internalUpdate:(BOOL)internalUpdate;

@end

@interface DEResourceManager : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithInitialDevice:(nullable DEDeviceInfo *)initialDevice
                             document:(nullable DEDocument *)document NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readwrite, weak) DEEngineBridge *engineBridge;

@property (nonatomic, readwrite, copy) NSURL *cacheDirectoryURL;

@property (nonatomic, strong) DEDeviceInfo *device;

@property (nonatomic, readonly) BOOL hasResources;

@property (nonatomic, readonly, strong) NSArray<DEResourceInfo *> *resourcesBySize;

/// Delegate to notify one or more resource was added or deleted.
@property (nonatomic, weak) id<DEResourceManagerDelegate> delegate;

/* Resolves prospective resources (URL or data) into DEResourceReference's which can be sent to the engine.
 * Returns an array of successful conversions alongside a map of DEValue by resource opaque.
 * If any prospective resources fail to convert to DEResourceInfo they will be returned in the failures array
 * completion will be called on the main queue
 */
- (void)resolveProspectiveResources:(NSArray<DEProspectiveResource *> *)resources
                         completion:(void (^)(NSArray<DEResourceInfo *> *processedResources,
                                              NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                              NSArray<DEProspectiveResource *> *failures))completion;

/**
 Same as above but allows you to specify the completion queue.
 */
- (void)resolveProspectiveResources:(NSArray<DEProspectiveResource *> *)resources
                    completionQueue:(dispatch_queue_t)completionQueue
                         completion:(void (^)(NSArray<DEResourceInfo *> *processedResources,
                                              NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                              NSArray<DEProspectiveResource *> *failures))completion;

/*
 * Upload resources to the engine and then add them to the editor resource manager. This method should be used when inserting new resources into a prototype
 * such as through an insertion model
 * completion will be called on the main queue
 */
- (void)uploadResourcesToEngine:(NSArray<DEResourceInfo *> *)infos
                     completion:(void (^_Nullable)(NSArray<DEResourceInfo *> *_Nullable processedResources))completion;

/// Upload resources to the engine and then add them to the editor resource manager.
/// This method blocks the main thread until all resources have been processed, it returns false if something went wrong.
- (BOOL)blockMainThreadUploadResourcesToEngine:(NSArray<DEResourceInfo *> *)infos;

/*
 * This method should be used for resources that have already been uploaded via -uploadResourcesToEngine. This method adds the resources to the editor
 * resource manager but doesn't upload the resources to the engine
 */
- (void)addResourcesAlreadyInEngine:(DIdentifierDictionary<DEResourceInfo *> *)infos;

/// Resources that coming from External Components cannot be mutated if needed, this method informs about those resources to this manager.
- (void)registerPrivateResources:(NSArray<DEResourceInfo *> *)privateResources;

/* Preview cache. Allows the editor to pull out image/video image previews
 * cached by the resource manager for usage in the editor.
 * This is a read-only cache populated automatically by resources added via -addResources:completion
 */
- (NSImage *)blockMainThreadImageForResourceID:(DEIdentifier)resourceID
                                   previewType:(DEResourceManagerImagePreviewType)previewType;

- (void)asyncImageForResourceID:(DEIdentifier)resourceID
                    previewType:(DEResourceManagerImagePreviewType)previewType
           mainThreadCompletion:(void (^_Nonnull)(NSImage *_Nullable image))completion;

- (nullable NSData *)bookmarkDataForFileURL:(NSURL *)fileURL;

- (nullable NSString *)tooltipForResource:(DEIdentifier)opaque;

+ (NSString *)extensionForContentType:(NSString *)type;

- (nullable DEResourceInfo *)resourceInfoForOpaque:(DEIdentifier)opaque;

- (nullable DEResourceInfo *)resourceInfoForKey:(NSString *)key;

// Returns an appropriate aspect constrained size to preview a resource in the editor
- (CGSize)aspectRatioPreviewSizeForOpaque:(DEIdentifier)opaque;

/// Copies all the URLs associated with the resource (File, Bookmark, Preview, etc) to the new location.
/// and returns a new ResourceInfo object with the urls updated.
- (nullable DEResourceInfo *)copyResource:(DEResourceInfo *)resourceInfo
                            toNewLocation:(NSURL *)locationURL
                                    error:(NSError **_Nullable)error;

/// This is a more manual way to trigger external edits in scripts. This way works better with undo/redo
/// since all operations are handled inside vs an external file being overwritten. This method will keep older scripts on disk.
- (void)updateScript:(DEResourceInfo *)script toResourceAtURL:(NSURL *)updatedURL;

#pragma mark - Cache

- (nullable NSString *)writeData:(NSData *)data toCacheForID:(DEIdentifier)identifier extension:(NSString *)extension;

- (nullable NSData *)readDataFromCacheForID:(DEIdentifier)identifier extension:(NSString *)extension;

- (nullable NSString *)copyFileURL:(NSURL *)fileURL
                      toCacheForID:(DEIdentifier)identifier
                         extension:(nullable NSString *)extension;

- (nullable NSURL *)previewURLForMedia:(DEIdentifier)identifier;

@end

NS_ASSUME_NONNULL_END
