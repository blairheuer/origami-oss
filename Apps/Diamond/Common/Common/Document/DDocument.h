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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/*
 * Extensions for origami files
 */
static NSString *const DDocumentBundleExtension = @"diamond";
static NSString *const DDocumentOrigamiExtension = @"origami";
static NSString *const DSystemDocumentFileExtension = @"origami-system";
static NSString *const DPatchExtension = @"origami";

/*
 * UTIs for origami files
 */
static NSString *const DDiamondBundleDocumentType = @"com.facebook.diamond.composition";
static NSString *const DOrigamiDocumentType = @"com.facebook.origami.composition";
static NSString *const DSystemDocumentType = @"com.facebook.diamond.system";

/*
 * Subpaths that are hardcoded within a document bundle
 */
static NSString *const DDocumentGraphPath = @"graph";
static NSString *const DDocumentInfoPath = @"info.json";
static NSString *const DDocumentInfoPreviewImagePath = @"preview.png";
static NSString *const DDocumentInfoPreviewVideoPathPrefix = @"preview-video";
static NSString *const DDocumentInfoPreviewVideoFallbackPath = @"preview-video.mov";
static NSString *const DDocumentResourcesPath = @"resources";
static NSString *const DDocumentFontsPath = @"fonts";
static NSString *const DDocumentSystemInfoPath = @"system/info.json";
static NSString *const DDocumentSystemIconFullPath = @"system/icons/icon-large@2x.png";
static NSString *const DDocumentSystemIconHalfPath = @"system/icons/icon-large.png";
static NSString *const DDocumentSystemThumbnailFullPath = @"system/icons/thumbnail@2x.png";
static NSString *const DDocumentSystemThumbnailHalfPath = @"system/icons/thumbnail.png";
static NSString *const DDocumentSystemBannerFullPath = @"system/icons/banner@2x.png";
static NSString *const DDocumentSystemBannerHalfPath = @"system/icons/banner.png";
static NSString *const DDocumentSystemTextStylesPath = @"system/textStyles.json";
static NSString *const DDocumentSystemColorsPath = @"system/colors.json";
static NSString *const DDocumentSystemComponentsPath = @"system/components.json";
static NSString *const DDocumentColorsPath = @"document_colors.json";
static NSString *const DESystemFolderImagesLarge1XSuffix = @"-large@1x";
static NSString *const DESystemFolderImagesLarge2XSuffix = @"-large@2x";

D_EXTERN NSString *DDocumentErrorDomain;

D_EXTERN void DEBackupOrigamiFileOlderThan(NSURL *_Nullable fileToBackup, const uint32_t fileVersion);

/*
 * Errors that can be returned in the course of loading / saving a document
 */

typedef NS_ENUM(NSInteger, DDocumentError) {
  // We won't open this document due to an unexpected error
  DDocumentErrorInternal,

  // We know this file can't be opened because it doesn't have a graph.
  DDocumentErrorNoGraph,

  // We won't open this document because its document info is invalid
  DDocumentErrorInvalidInfo,

  // Document is a zip and is somehow invalid at the zip format level
  DDocumentErrorCouldntReadZip,

  // Couldn't find a resource referenced by this file
  DDocumentErrorResourceNotFound,

  // Document can't be opened because some part of it is too large to process
  DDocumentErrorTooLarge,
};

@class DDocumentColors;
@class DDocumentInfoModel;
@class DDocumentSystemInfoModel;

// Base x-platform document class for Viewer & Editor apps. Class cluster of DZipDocument and DBundleDocument
// Concrete subclasses DBundleDocument and DZipDocument allow inspecting / transforming the respective types of document
@interface DDocument : NSObject

+ (BOOL)fileExtensionIsValidOrigamiStudioDocument:(NSString *)extension;

+ (NSString *)documentTypeForFileExtension:(NSString *)extension;

+ (NSURL *)bundleDocumentFromOrigamiDocumentAtURL:(NSURL *)url error:(NSError **)error;

// Metadata read from the document in in -initWithContentsOfURL:error:
@property (nonatomic, readonly, copy) DDocumentInfoModel *info;

// Metadata for writing system info to the document
@property (nonatomic, readwrite, copy) DDocumentSystemInfoModel *systemInfoModel;

/// Model for document-level color swatches (solid colors and gradients)
@property (nullable, nonatomic, readwrite, copy) DDocumentColors *documentColors;

/// Filenames (last path components) of the fonts in the cache `fonts/` folder that should be written
/// into the bundle on save. When nil, all font files in the folder are written (default). Set this to
/// commit staged embed/un-embed decisions from the editor's font model.
@property (nullable, nonatomic, readwrite, copy) NSSet<NSString *> *fontFileNamesToEmbed;

// ------------------ Writing

// Just checks for basic file presence, doesn't open in engine,
- (nullable instancetype)initWithContentsOfURL:(NSURL *)url fileType:(NSString *)fileType error:(NSError **)outError;

- (NSInputStream *)inputStreamForFilename:(NSString *)relativePath error:(NSError **)outError;

// Copies any embedded font files (those under the bundle's `fonts/` folder) into the given cache
// directory's `fonts/` subfolder, so the runtime has stable local file URLs for them. Returns the
// number of font files copied. Fonts are stored independently of the engine's resource system.
- (NSUInteger)copyEmbeddedFontsToCacheDirectory:(NSURL *)cacheDirectoryURL error:(NSError **)outError;

// Same as above but operating directly on an on-disk directory bundle URL, for runtime surfaces
// (Viewer, OrigamiKit) that load compositions without constructing a DDocument instance.
+ (NSUInteger)copyEmbeddedFontsFromBundleURL:(NSURL *)bundleURL
                            toCacheDirectory:(NSURL *)cacheDirectoryURL
                                       error:(NSError **)outError;

// Deprecate this once we're able to read a .origami directly instead of needing the temp directory trick :(
- (BOOL)writeDiamondBundleToURL:(NSURL *)url error:(NSError **)error;

+ (NSURL *)randomTempURLForWriting;

// ------------------
// For the moment there are two ways to use this class. In the future, this should get cleaned up so you can call things in whichever order.

// Init for writing
- (nullable instancetype)initWithSerialized:(NSDictionary<NSString *, id> *)serialized
                                   fileType:(NSString *)fileType
                          preferredFilename:(nullable NSString *)preferredFilename
                               documentInfo:(nullable DDocumentInfoModel *)info
                          cacheDirectoryURL:(nullable NSURL *)cacheURL
                         existingDiamondURL:(nullable NSURL *)existingDiamondURL
                         existingOrigamiURL:(nullable NSURL *)existingOrigamiURL NS_DESIGNATED_INITIALIZER;

@property (nullable, atomic, readonly, copy) NSString *preferredFilename;

// Overridden in subclasses to do actual writing to bundle / zip
- (BOOL)writeToURL:(NSURL *)url error:(NSError *_Nullable __autoreleasing *_Nullable)outError;

@end

NS_ASSUME_NONNULL_END
