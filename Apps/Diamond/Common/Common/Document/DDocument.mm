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

#import "DDocument.h"
#import "DDocument+Subclass.h"

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Common/DDocumentColors.h>
#import <Common/DDocumentColors+JSON.h>
#import <Common/DDocumentInfoModel.h>
#import <Common/DDocumentSystemInfoModel.h>
#import <Common/DEOrigamiFileMetadata.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSData+DEAdditions.h>

#import "DBundleDocument.h"
#import "DZipDocument.h"

NSString *DDocumentErrorDomain = @"com.fb.origami.document";

static NSString *_Nullable DPreviewVideoPath(NSDictionary<NSString *, id> *_Nullable infoJSON,
                                             NSSet<NSString *> *filenames);

void DEBackupOrigamiFileOlderThan(NSURL *_Nullable fileToBackup, const uint32_t fileVersion)
{
  if (!fileToBackup) {
    return;
  }

  NSError *err = nil;
  const auto metadataInfo = diamond::metadata::getFileMetadataFromFileURL(fileToBackup, &err);

  BOOL shouldBackup = YES;
  if (err) {
    DECReportMustFix(@"Cannot read file version. Backing up just in case. File: %@ - Error: %@", fileToBackup, err);
  } else if (!metadataInfo.has_value()) {
    DECReportMustFix(@"Error retrieving metadata from file. Backing up just in case. File: %@", fileToBackup);
  } else {
    if (metadataInfo->fileVersion >= fileVersion) {
      shouldBackup = NO;
    }
  }

  if (!shouldBackup) {
    return;
  }

  NSFileManager *fileManager = [NSFileManager defaultManager];
  NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
  NSString *desktopPath = [paths objectAtIndex:0];
  NSURL *desktop = [NSURL fileURLWithPath:desktopPath];
  NSURL *origamiBackups = [desktop URLByAppendingPathComponent:@"Origami Backups"];

  err = nil;
  BOOL success = [fileManager createDirectoryAtURL:origamiBackups
                       withIntermediateDirectories:YES
                                        attributes:nil
                                             error:&err];
  if (!success) {
    DECReportMustFix(@"Error creating backups folder at path %@. Error: %@", origamiBackups, err);
    origamiBackups = [NSURL fileURLWithPath:NSTemporaryDirectory()];
  }

  NSURL *readmeUrl = [origamiBackups URLByAppendingPathComponent:@"README.txt"];
  err = nil;
  success =
    [@"Here you can find backups of the files you opened with Origami, prefixed with the date and time of the backup."
      writeToURL:readmeUrl
      atomically:YES
        encoding:NSUTF8StringEncoding
           error:&err];
  DECReportMustFixIfNot(success, @"Error creating the readme file at %@. Error: %@", readmeUrl, err);

  err = nil;
  NSString *fileName = [fileToBackup lastPathComponent];
  NSDate *now = [NSDate date];
  NSDateFormatter *formatter = [NSDateFormatter new];
  [formatter setDateFormat:@"yyyyMMddHHmmss"];
  NSString *timeString = [formatter stringFromDate:now];
  NSString *destFileName = [NSString stringWithFormat:@"%@ %@", timeString, fileName];
  NSURL *backupDestination = [origamiBackups URLByAppendingPathComponent:destFileName];
  success = [fileManager copyItemAtURL:fileToBackup toURL:backupDestination error:&err];
  DECReportMustFixIfNot(success, @"Error backing up file from %@ to %@. Error: %@", fileToBackup, origamiBackups, err);
}

@interface DDocument ()
@property (nonatomic, readwrite, copy) NSSet *filenames;

- (void)_addFontFilesToSaveContext:(id)context
            usingCacheDirectoryURL:(nullable NSURL *)cacheDirectoryURL
                existingDiamondURL:(nullable NSURL *)existingDiamondURL;
@end

@implementation DDocument {
  NSURL *_cacheURL;
  NSURL *_existingDiamondURL;
  NSURL *_existingOrigamiURL;
  NSDictionary *_serialized;
  NSDictionary<NSString *, NSURL *> *_systemInformationFiles;
}

+ (BOOL)fileExtensionIsValidOrigamiStudioDocument:(NSString *)extension
{
  static NSSet *validExtensions = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    validExtensions = [NSSet setWithObjects:DDocumentBundleExtension, DDocumentOrigamiExtension, nil];
  });
  return [validExtensions containsObject:extension];
}

+ (NSString *)documentTypeForFileExtension:(NSString *)extension
{
  if ([extension isEqualToString:DDocumentBundleExtension]) {
    return DDiamondBundleDocumentType;
  } else if ([extension isEqualToString:DDocumentOrigamiExtension]) {
    return DOrigamiDocumentType;
  }
  return nil;
}

+ (NSURL *)bundleDocumentFromOrigamiDocumentAtURL:(NSURL *)url error:(NSError **)error
{
  // file is already of correct type
  if ([url.pathExtension caseInsensitiveCompare:DDocumentBundleExtension] == NSOrderedSame) {
    return url;
  }

  // file is not of .origami type, so we cannot convert it
  if (![url.pathExtension.lowercaseString isEqualToString:DDocumentOrigamiExtension]) {
    return nil;
  }

  DDocument *const zippedDocument = [[DDocument alloc] initWithContentsOfURL:url
                                                                    fileType:DOrigamiDocumentType
                                                                       error:error];

  if (!zippedDocument) {
    return nil;
  }

  NSURL *newLocation = [url.URLByDeletingPathExtension URLByAppendingPathExtension:DDocumentBundleExtension];
  if (![zippedDocument writeDiamondBundleToURL:newLocation error:error]) {
    return nil;
  }

  return newLocation;
}

+ (Class)classForFileType:(NSString *)fileType
{
  if ([fileType isEqualToString:DDiamondBundleDocumentType]) {
    return [DBundleDocument class];
  } else if ([fileType isEqualToString:DOrigamiDocumentType]) {
    return [DZipDocument class];
  } else {
    return nil;
  }
}

- (nullable instancetype)initWithContentsOfURL:(NSURL *)url fileType:(NSString *)fileType error:(NSError **)outError
{
  return [[[DDocument classForFileType:fileType] alloc] initWithContentsOfURL:url fileType:fileType error:outError];
}

- (NSData *)readDataForFilename:(NSString *)relativePath error:(NSError **)outError
{
  // Must subclass
  abort();
  return nil;
}

- (NSInputStream *)inputStreamForFilename:(NSString *)relativePath error:(NSError **)outError
{
  // Must subclass
  abort();
  return nil;
}

- (NSURL *)urlForFilename:(NSString *)relativePath error:(NSError **)outError
{
  // Must subclass
  abort();
  return nil;
}

- (BOOL)writeDiamondBundleToURL:(NSURL *)url error:(NSError **)error
{
  // Must subclass
  abort();
  return NO;
}

- (NSUInteger)copyEmbeddedFontsToCacheDirectory:(NSURL *)cacheDirectoryURL error:(NSError **)outError
{
  NSString *const fontsPrefix = [DDocumentFontsPath stringByAppendingString:@"/"];
  NSFileManager *const fileManager = [NSFileManager defaultManager];
  NSURL *const fontsCacheURL = [cacheDirectoryURL URLByAppendingPathComponent:DDocumentFontsPath isDirectory:YES];
  if (fontsCacheURL == nil) {
    return 0;
  }

  NSUInteger copiedCount = 0;
  for (NSString *path in self.filenames) {
    // Only top-level files directly under `fonts/`.
    if (![path hasPrefix:fontsPrefix] ||
        ![path isEqualToString:[fontsPrefix stringByAppendingString:path.lastPathComponent]]) {
      continue;
    }

    // Best-effort per font: a missing/unreadable font shouldn't abort loading the whole document, and
    // shouldn't leave a stale error on `outError`, so read/write with a local (ignored) error here.
    NSData *const fontData = [self readDataForFilename:path error:nil];
    if (!fontData) {
      continue;
    }

    // Creating the cache dir is a real prerequisite: report its failure via `outError`.
    if (copiedCount == 0 &&
        ![fileManager createDirectoryAtURL:fontsCacheURL
               withIntermediateDirectories:YES
                                attributes:nil
                                     error:outError]) {
      return copiedCount;
    }

    NSURL *const destinationURL = [fontsCacheURL URLByAppendingPathComponent:path.lastPathComponent];
    if (destinationURL != nil && [fontData writeToURL:destinationURL options:NSDataWritingAtomic error:nil]) {
      copiedCount++;
    }
  }

  return copiedCount;
}

+ (NSUInteger)copyEmbeddedFontsFromBundleURL:(NSURL *)bundleURL
                            toCacheDirectory:(NSURL *)cacheDirectoryURL
                                       error:(NSError **)outError
{
  NSFileManager *const fileManager = [NSFileManager defaultManager];
  NSURL *const sourceFontsURL = [bundleURL URLByAppendingPathComponent:DDocumentFontsPath isDirectory:YES];
  NSString *const sourceFontsPath = sourceFontsURL.path;
  if (sourceFontsPath == nil || ![fileManager fileExistsAtPath:sourceFontsPath]) {
    return 0;
  }

  NSArray<NSURL *> *const fontURLs = [fileManager contentsOfDirectoryAtURL:sourceFontsURL
                                                includingPropertiesForKeys:nil
                                                                   options:NSDirectoryEnumerationSkipsHiddenFiles
                                                                     error:outError];
  if (fontURLs.count == 0) {
    return 0;
  }

  NSURL *const destinationFontsURL = [cacheDirectoryURL URLByAppendingPathComponent:DDocumentFontsPath isDirectory:YES];
  if (destinationFontsURL == nil ||
      ![fileManager createDirectoryAtURL:destinationFontsURL
             withIntermediateDirectories:YES
                              attributes:nil
                                   error:outError]) {
    return 0;
  }

  NSUInteger copiedCount = 0;
  for (NSURL *const fontURL in fontURLs) {
    NSURL *const destinationURL = [destinationFontsURL URLByAppendingPathComponent:fontURL.lastPathComponent];
    // Overwrite any stale copy so the cache reflects the bundle.
    [fileManager removeItemAtURL:destinationURL error:nil];
    if ([fileManager copyItemAtURL:fontURL toURL:destinationURL error:outError]) {
      copiedCount++;
    }
  }

  return copiedCount;
}

- (BOOL)_setupDocumentInfoWithError:(NSError **)outError
{
  // Preview Image
  DImage *previewImage;
  if ([self.filenames containsObject:DDocumentInfoPreviewImagePath]) {
    NSData *previewData = [self readDataForFilename:DDocumentInfoPreviewImagePath error:outError];
    if (!previewData) {
      // Can't get data error is fatal
      return NO;
    }

    previewImage = [[DImage alloc] initWithData:previewData];
    if (!previewImage) {
      if (outError) {
        *outError = [NSError errorWithDomain:DDocumentErrorDomain
                                        code:DDocumentErrorInvalidInfo
                                    userInfo:@{
                                      NSLocalizedFailureReasonErrorKey :
                                        NSLocalizedString(@"Couldn't parse document preview", @"document loading error")
                                    }];
      }
      return NO;
    }
  }

  // Document Info
  if ([self.filenames containsObject:DDocumentInfoPath]) {
    NSInputStream *fileStream = [self inputStreamForFilename:DDocumentInfoPath error:outError];
    if (!fileStream) {
      return NO;
    }
    [fileStream open];
    NSDictionary *infoJSON = [NSJSONSerialization JSONObjectWithStream:fileStream options:0 error:outError];
    if (!infoJSON) {
      // Return JSON error directly
      return NO;
    }
    NSString *previewVideoPath = DPreviewVideoPath(infoJSON, self.filenames);
    NSURL *previewVideoURL = previewVideoPath ? [self urlForFilename:previewVideoPath error:nil] : nil;
    _info = [DDocumentInfoModel newWithRepresentation:infoJSON
                                         previewImage:previewImage
                                     previewVideoPath:previewVideoPath
                                      previewVideoURL:previewVideoURL];
    if (!_info) {
      if (outError) {
        *outError = [NSError
          errorWithDomain:DDocumentErrorDomain
                     code:DDocumentErrorInvalidInfo
                 userInfo:@{
                   NSLocalizedFailureReasonErrorKey : NSLocalizedString(
                     @"We decoded but were not able to parse the info from the document", @"error description"),
                 }];
      }
      return NO;
    }
  }

  return YES;
}

- (void)_setupSystemInfoWithError:(NSError **)outError
{
  if ([self.filenames containsObject:DDocumentSystemInfoPath]) {
    NSInputStream *fileStream = [self inputStreamForFilename:DDocumentSystemInfoPath error:outError];
    if (!fileStream) {
      return;
    }
    [fileStream open];
    NSDictionary<NSString *, id> *infoJSON = [NSJSONSerialization JSONObjectWithStream:fileStream
                                                                               options:0
                                                                                 error:outError];
    if (!infoJSON) {
      return;
    }

    NSURL *iconURL;
    if ([self.filenames containsObject:DDocumentSystemIconFullPath]) {
      iconURL = [self urlForFilename:DDocumentSystemIconFullPath error:outError];
    }

    NSURL *thumbnailURL;
    if ([self.filenames containsObject:DDocumentSystemThumbnailFullPath]) {
      thumbnailURL = [self urlForFilename:DDocumentSystemThumbnailFullPath error:outError];
    }

    NSURL *textStylesURL;
    if ([self.filenames containsObject:DDocumentSystemTextStylesPath]) {
      textStylesURL = [self urlForFilename:DDocumentSystemTextStylesPath error:outError];
    }

    NSURL *colorsURL;
    if ([self.filenames containsObject:DDocumentSystemColorsPath]) {
      colorsURL = [self urlForFilename:DDocumentSystemColorsPath error:outError];
    }

    NSData *componentsData;
    if ([self.filenames containsObject:DDocumentSystemComponentsPath]) {
      componentsData = [self readDataForFilename:DDocumentSystemComponentsPath error:outError];
    }
    if (componentsData == nil) {
      // This is to fix linter warnings, but if this is hit, we should address this by
      // either making componentsData nullable or figure out why the file doesn't exist.
      DEReportMustFix(@"Components data is expected to be nonnull. File names: %@. Components file name: %@",
                      self.filenames,
                      DDocumentSystemComponentsPath);
      return;
    }

    NSURL *localExportDirectoryURL = nil;
    if (NSString *const localExportDirectoryURLPath = infoJSON[@"localExportDirectoryURL"]) {
      localExportDirectoryURL = [NSURL fileURLWithPath:localExportDirectoryURLPath];
    }

    NSURL *bannerImageURL;
    if ([self.filenames containsObject:DDocumentSystemBannerFullPath]) {
      bannerImageURL = [self urlForFilename:DDocumentSystemBannerFullPath error:outError];
    }

    NSString *const libraryName = _trimmedString(infoJSON[@"name"]);
    NSString *const libraryID = _trimmedString(infoJSON[@"system"]);
    NSString *const legacyLibraryID = _trimmedString(infoJSON[@"legacySystemID"]);
    NSString *const libraryDescription = _trimmedString(infoJSON[@"description"]);
    NSString *const author = _trimmedString(infoJSON[@"author"]);
    NSString *const versionString = _trimmedString(infoJSON[@"version"]);
    NSString *const releaseNotes = _trimmedString(infoJSON[@"releaseNotes"]);
    NSString *const tagline = _trimmedString(infoJSON[@"tagline"]);
    NSString *const categoryIdentifier = _trimmedString(infoJSON[@"categoryIdentifier"]);
    NSString *const categoryTitle = _trimmedString(infoJSON[@"categoryTitle"]);

    // NOTE: publishToStore was added later and used to be derived from whether you had a tagline set, which
    // meant that you had published to the store before.
    const BOOL publishToStore =
      infoJSON[@"publishToStore"] == nil ? tagline.length > 0 : DESafeBool(infoJSON[@"publishToStore"]);

    _systemInfoModel = [[DDocumentSystemInfoModel alloc]
                 initWithName:libraryName
                     systemID:libraryID
               legacySystemID:(legacyLibraryID.length ? legacyLibraryID : nil)systemDescription:libraryDescription
                       author:author
                      version:versionString
                 releaseNotes:releaseNotes
                     keywords:infoJSON[@"keywords"]
                      iconURL:iconURL
                 thumbnailURL:thumbnailURL
                textStylesURL:textStylesURL
                    colorsURL:colorsURL
               componentsData:componentsData
      localExportDirectoryURL:localExportDirectoryURL
                      tagline:tagline
           categoryIdentifier:categoryIdentifier
                categoryTitle:categoryTitle
               bannerImageURL:bannerImageURL
               publishToStore:publishToStore];
  }

  // Load document colors if present
  if ([self.filenames containsObject:DDocumentColorsPath]) {
    NSInputStream *colorsStream = [self inputStreamForFilename:DDocumentColorsPath error:outError];
    if (colorsStream) {
      [colorsStream open];
      NSDictionary<NSString *, id> *colorsJSON = [NSJSONSerialization JSONObjectWithStream:colorsStream
                                                                                   options:0
                                                                                     error:outError];
      if (colorsJSON) {
        _documentColors = [DDocumentColors fromDictionaryRepresentation:colorsJSON];
      }
    }
  }
}

static NSString *_Nullable _trimmedString(NSString *string)
{
  if (string == nil) {
    DECReportWarning(@"Unexpectedly found nil for string");
    return nil;
  }
  return [string stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

static NSString *_Nullable DPreviewVideoPath(NSDictionary<NSString *, id> *_Nullable infoJSON,
                                             NSSet<NSString *> *filenames)
{
  NSString *const storedPreviewVideoPath = DESafeString(infoJSON[@"previewVideoPath"]);
  if (storedPreviewVideoPath && [filenames containsObject:storedPreviewVideoPath]) {
    return storedPreviewVideoPath;
  }

  if ([filenames containsObject:DDocumentInfoPreviewVideoFallbackPath]) {
    return DDocumentInfoPreviewVideoFallbackPath;
  }

  for (NSString *filename in [[filenames allObjects] sortedArrayUsingSelector:@selector(compare:)]) {
    if (![filename isEqualToString:filename.lastPathComponent]) {
      continue;
    }
    if (filename.pathExtension.length == 0) {
      continue;
    }
    if ([filename.stringByDeletingPathExtension isEqualToString:DDocumentInfoPreviewVideoPathPrefix]) {
      return filename;
    }
  }

  return nil;
}

#pragma mark - Writing

- (nullable instancetype)initWithSerialized:(NSDictionary<NSString *, id> *)serialized
                                   fileType:(NSString *)fileType
                          preferredFilename:(NSString *)preferredFilename
                               documentInfo:(DDocumentInfoModel *)info
                          cacheDirectoryURL:(NSURL *)cacheURL
                         existingDiamondURL:(NSURL *)existingDiamondURL
                         existingOrigamiURL:(NSURL *)existingOrigamiURL
{
  Class cls = [DDocument classForFileType:fileType];
  self = [[cls alloc] init];
  if (!self) {
    return nil;
  }

  _serialized = [serialized copy];
  _info = [info copy];
  _cacheURL = [cacheURL copy];
  _existingDiamondURL = [existingDiamondURL copy];
  _existingOrigamiURL = [existingOrigamiURL copy];
  _preferredFilename = [preferredFilename copy];

  [self _setupAfterInitWithSerialized];

  return self;
}

- (void)_setupAfterInitWithSerialized
{
}

+ (NSURL *)randomTempURLForWriting
{
  NSURL *tempDir = [NSURL fileURLWithPath:NSTemporaryDirectory()];
  NSString *fileName = [NSString stringWithFormat:@"%@.diamond", [[NSProcessInfo processInfo] globallyUniqueString]];
  return [tempDir URLByAppendingPathComponent:fileName];
}

- (BOOL)writeToURL:(NSURL *)url error:(NSError **)outError
{
  if (!url) {
    if (outError) {
      *outError = [self _failedToSaveDocumentError];
    }
    return NO;
  }
  id context = [self beginSaveToURL:url error:outError];
  if (!context) {
    return NO;
  }

  NSURL *tempDirectoryURL = nil;

  BOOL ok = [self _addFilesToSaveContext:context
                              serialized:_serialized
                  usingCacheDirectoryURL:_cacheURL
                      existingDiamondURL:_existingDiamondURL
                      existingOrigamiURL:_existingOrigamiURL
                        tempDirectoryURL:&tempDirectoryURL
                                   error:outError];
  if (ok) {
    ok = [self completeSave:context toURL:url error:outError];
  }

  // If a temp directory was used, we want to clean it up when we are fully done with it.
  // Okay to ignore any errors here, since if saving worked we're happy enough.
  if (tempDirectoryURL) {
    [[NSFileManager defaultManager] removeItemAtPath:[tempDirectoryURL path] error:nil];
  }

  return ok;
}

- (BOOL)_addFilesToSaveContext:(id)context
                    serialized:(NSDictionary *)serialized
        usingCacheDirectoryURL:(NSURL *)cacheDirectoryURL
            existingDiamondURL:(NSURL *)existingDiamondURL
            existingOrigamiURL:(NSURL *)existingOrigamiURL
              tempDirectoryURL:(NSURL **)tempDirectoryURL
                         error:(NSError *_Nullable __autoreleasing *_Nullable)outError
{
  // Must provide a temp directory reference so that we can cleanup when done in case used.
  NSParameterAssert(tempDirectoryURL);

  NSMutableArray<NSString *> *failedPaths = [NSMutableArray array];
  // Add serialized data from engine
  for (NSString *path in serialized.keyEnumerator) {
    // Graph is data
    if ([path isEqualToString:DDocumentGraphPath]) {
      NSData *graphData = serialized[path];
      if (![graphData isKindOfClass:[NSData class]]) {
        if (outError) {
          *outError = [NSError
            errorWithDomain:DDocumentErrorDomain
                       code:DDocumentErrorInternal
                   userInfo:@{
                     NSLocalizedFailureReasonErrorKey :
                       NSLocalizedString(@"Serialized data is not of the right type", @"document loading error message")
                   }];
        }
        return NO;
      }

      [self addFileData:graphData isAlreadyCompressed:NO withPath:DDocumentGraphPath toSaveContext:context];
    } else {
      // All other serialized entries are a reference to the file in the cache, so we should use that to locate
      // the file, falling back to the original diamond bundle and then unzipping the original origami file if
      // it is missing in the cache because the renderer never needed it.

      // First try getting the data from the cache.
      NSString *cacheFileName = serialized[path];
      NSURL *fileURL = [cacheDirectoryURL URLByAppendingPathComponent:cacheFileName];

      // If the file doesn't exist in the cache and we know where the diamond file is, we can try to
      // get the file from there instead.
      if (![[NSFileManager defaultManager] fileExistsAtPath:[fileURL path]] && existingDiamondURL) {
        fileURL = [existingDiamondURL URLByAppendingPathComponent:path];
      }

      // If the file doesn't exist in the cache or the diamond file and we know where the original
      // origami zip is, we can unzip that and try to get it from there as a last ditch effort.
      if (![[NSFileManager defaultManager] fileExistsAtPath:[fileURL path]] && existingOrigamiURL) {
        // If we haven't unzipped the original origami file, do that first.
        if (*tempDirectoryURL == nil) {
          *tempDirectoryURL = [DDocument randomTempURLForWriting];
          // If this fails, we're already in a bad state and will fail because we don't have a fileURL,
          // so we don't need to check the errors directly.
          DDocument *zipDoc = [[DDocument alloc] initWithContentsOfURL:existingOrigamiURL
                                                              fileType:DOrigamiDocumentType
                                                                 error:nil];
          [zipDoc writeDiamondBundleToURL:*tempDirectoryURL error:nil];
        }
        fileURL = [*tempDirectoryURL URLByAppendingPathComponent:path];
      }

      // If we couldn't get the file from the cache or the original package, we're in trouble but we should still allow the user to save whatever they can.
      if (![[NSFileManager defaultManager] fileExistsAtPath:[fileURL path]]) {
        [failedPaths addObject:fileURL.path];
      } else {
        [self addFileContents:fileURL isAlreadyCompressed:YES withPath:path toSaveContext:context error:outError];
      }
    }
  }

  if (failedPaths.count > 0) {
    NSString *failedResources =
      [NSString stringWithFormat:NSLocalizedString(@"The following resources were unable to be saved. (%1$@).", @""),
                                 [failedPaths componentsJoinedByString:@", "]];
    DECReportMustFix(@"Some resources unable to be written to disk during prototype save - Error: %@", failedResources);
#if TARGET_OS_OSX
    dispatch_async(dispatch_get_main_queue(), ^{
      NSAlert *a = [[NSAlert alloc] init];
      a.messageText = failedResources;
      [a runModal];
    });
#endif
  }

  // Tack on additional editor metadata
  if (_info) {
    NSDictionary *infoModelRepresentation = _info.dictionaryRepresentation;
    NSData *infoData = [NSJSONSerialization dataWithJSONObject:infoModelRepresentation
                                                       options:NSJSONWritingPrettyPrinted
                                                         error:outError];
    if (!infoData) {
      return NO;
    }

    [self addFileData:infoData isAlreadyCompressed:NO withPath:DDocumentInfoPath toSaveContext:context];

    if (_info.previewImage) {
      NSData *previewImageData;
#if TARGET_OS_IPHONE
      previewImageData = UIImagePNGRepresentation(_info.previewImage);
#elif TARGET_OS_OSX
      // Also serialize the preview image
      NSImageRep *imageRepresentation = _info.previewImage.representations.firstObject;
      if (imageRepresentation && [imageRepresentation isKindOfClass:[NSBitmapImageRep class]]) {
        previewImageData = [(NSBitmapImageRep *)imageRepresentation representationUsingType:NSBitmapImageFileTypePNG
                                                                                 properties:@{}];
      }
      if (!previewImageData) {
        NSRect imageRect = {.size = _info.previewImage.size};
        CGImageRef cgImage = [_info.previewImage CGImageForProposedRect:&imageRect context:nil hints:nil];
        if (cgImage) {
          NSBitmapImageRep *bitmapImageRepresentation = [[NSBitmapImageRep alloc] initWithCGImage:cgImage];
          previewImageData = [bitmapImageRepresentation representationUsingType:NSBitmapImageFileTypePNG
                                                                     properties:@{}];
        }
      }
#endif
      if (previewImageData) {
        [self addFileData:previewImageData
          isAlreadyCompressed:YES
                     withPath:DDocumentInfoPreviewImagePath
                toSaveContext:context];
      }
    }

    if (_info.previewVideoPath) {
      NSURL *previewVideoURL = _info.previewVideoURL;
      if (!previewVideoURL && existingDiamondURL) {
        NSURL *existingPreviewVideoURL = [existingDiamondURL URLByAppendingPathComponent:_info.previewVideoPath];
        if ([[NSFileManager defaultManager] fileExistsAtPath:existingPreviewVideoURL.path]) {
          previewVideoURL = existingPreviewVideoURL;
        }
      }

      if (!previewVideoURL && existingOrigamiURL) {
        if (*tempDirectoryURL == nil) {
          *tempDirectoryURL = [DDocument randomTempURLForWriting];
          DDocument *zipDoc = [[DDocument alloc] initWithContentsOfURL:existingOrigamiURL
                                                              fileType:DOrigamiDocumentType
                                                                 error:nil];
          [zipDoc writeDiamondBundleToURL:*tempDirectoryURL error:nil];
        }
        NSURL *existingPreviewVideoURL = [*tempDirectoryURL URLByAppendingPathComponent:_info.previewVideoPath];
        if ([[NSFileManager defaultManager] fileExistsAtPath:existingPreviewVideoURL.path]) {
          previewVideoURL = existingPreviewVideoURL;
        }
      }

      if (previewVideoURL) {
        [self addFileContents:previewVideoURL
          isAlreadyCompressed:YES
                     withPath:_info.previewVideoPath
                toSaveContext:context
                        error:outError];
      }
    }
  }

  if (_systemInfoModel) {
    // generate and save icons if present
    BOOL includesIconImages = NO;
    if (NSURL *iconImageURL = _systemInfoModel.iconURL) {
      NSData *const iconFullData = [NSData generateImageDataFromURL:iconImageURL withScale:1.];
      if (iconFullData.length > 0) {
        [self addFileData:iconFullData
          isAlreadyCompressed:NO
                     withPath:DDocumentSystemIconFullPath
                toSaveContext:context];
        includesIconImages = YES;
      }

      NSData *const iconHalfData = [NSData generateImageDataFromURL:iconImageURL withScale:0.5];
      if (iconHalfData.length > 0) {
        [self addFileData:iconHalfData
          isAlreadyCompressed:NO
                     withPath:DDocumentSystemIconHalfPath
                toSaveContext:context];
        includesIconImages = YES;
      }
    }

    BOOL includeThumbnailImages = NO;
    if (NSURL *const thumbnailImageURL = _systemInfoModel.thumbnailURL) {
      NSData *const thumbnailFullData = [NSData generateImageDataFromURL:thumbnailImageURL withScale:1.];
      if (thumbnailFullData.length > 0) {
        [self addFileData:thumbnailFullData
          isAlreadyCompressed:NO
                     withPath:DDocumentSystemThumbnailFullPath
                toSaveContext:context];
        includeThumbnailImages = YES;
      }

      NSData *const thumbnailHalfData = [NSData generateImageDataFromURL:thumbnailImageURL withScale:0.5];
      if (thumbnailHalfData.length > 0) {
        [self addFileData:thumbnailHalfData
          isAlreadyCompressed:NO
                     withPath:DDocumentSystemThumbnailHalfPath
                toSaveContext:context];
        includeThumbnailImages = YES;
      }
    }

    BOOL includeBannerImages = NO;
    if (NSURL *const bannerImageURL = _systemInfoModel.bannerImageURL) {
      NSData *const bannerFullData = [NSData generateImageDataFromURL:bannerImageURL withScale:1.];
      if (bannerFullData.length > 0) {
        [self addFileData:bannerFullData
          isAlreadyCompressed:NO
                     withPath:DDocumentSystemBannerFullPath
                toSaveContext:context];
        includeBannerImages = YES;
      }

      NSData *const bannerHalfData = [NSData generateImageDataFromURL:bannerImageURL withScale:0.5];
      if (bannerHalfData.length > 0) {
        [self addFileData:bannerHalfData
          isAlreadyCompressed:NO
                     withPath:DDocumentSystemBannerFullPath
                toSaveContext:context];
        includeBannerImages = YES;
      }
    }

    // generate system info json and save
    {
      NSData *systemInfoJSONData = [self _generateInfoJSONWithIconImageExists:includesIconImages
                                                         thumbnailImageExists:includeThumbnailImages
                                                            bannerImageExists:includeBannerImages
                                                                 andInfoModel:_systemInfoModel];
      [self addFileData:systemInfoJSONData
        isAlreadyCompressed:NO
                   withPath:DDocumentSystemInfoPath
              toSaveContext:context];
    }
    // save components data
    if (_systemInfoModel.componentsData) {
      [self addFileData:_systemInfoModel.componentsData
        isAlreadyCompressed:NO
                   withPath:DDocumentSystemComponentsPath
              toSaveContext:context];
    }
    // save text styles
    if (_systemInfoModel.textStylesURL) {
      [self addFileContents:_systemInfoModel.textStylesURL
        isAlreadyCompressed:NO
                   withPath:DDocumentSystemTextStylesPath
              toSaveContext:context
                      error:outError];
    }
    // save colors
    if (_systemInfoModel.colorsURL) {
      [self addFileContents:_systemInfoModel.colorsURL
        isAlreadyCompressed:NO
                   withPath:DDocumentSystemColorsPath
              toSaveContext:context
                      error:outError];
    }
  }

  // Save document colors
  if (_documentColors) {
    NSDictionary<NSString *, id> *colorsDict = [_documentColors dictionaryRepresentation];
    NSData *colorsData = [NSJSONSerialization dataWithJSONObject:colorsDict
                                                         options:NSJSONWritingPrettyPrinted
                                                           error:outError];
    if (colorsData) {
      [self addFileData:colorsData isAlreadyCompressed:NO withPath:DDocumentColorsPath toSaveContext:context];
    }
  }

  // Save embedded fonts. Unlike resources, fonts are not part of the engine's serialized map; they
  // live in the cache directory's `fonts/` folder (populated on open and by import/scan) and, as a
  // fallback, in the existing bundle being resaved.
  [self _addFontFilesToSaveContext:context
            usingCacheDirectoryURL:cacheDirectoryURL
                existingDiamondURL:existingDiamondURL];

  return YES;
}

- (void)_addFontFilesToSaveContext:(id)context
            usingCacheDirectoryURL:(nullable NSURL *)cacheDirectoryURL
                existingDiamondURL:(nullable NSURL *)existingDiamondURL
{
  NSFileManager *const fileManager = [NSFileManager defaultManager];

  // Prefer the cache directory's `fonts/` folder; fall back to the existing bundle's `fonts/`.
  NSURL *fontsDirectoryURL =
    cacheDirectoryURL ? [cacheDirectoryURL URLByAppendingPathComponent:DDocumentFontsPath isDirectory:YES] : nil;
  NSString *fontsDirectoryPath = fontsDirectoryURL.path;
  if (fontsDirectoryPath == nil || ![fileManager fileExistsAtPath:fontsDirectoryPath]) {
    fontsDirectoryURL =
      existingDiamondURL ? [existingDiamondURL URLByAppendingPathComponent:DDocumentFontsPath isDirectory:YES] : nil;
    fontsDirectoryPath = fontsDirectoryURL.path;
  }
  if (fontsDirectoryPath == nil || ![fileManager fileExistsAtPath:fontsDirectoryPath]) {
    return;
  }

  NSArray<NSURL *> *const fontURLs = [fileManager contentsOfDirectoryAtURL:fontsDirectoryURL
                                                includingPropertiesForKeys:nil
                                                                   options:NSDirectoryEnumerationSkipsHiddenFiles
                                                                     error:nil];
  NSSet<NSString *> *const allowedFontFileNames = self.fontFileNamesToEmbed;
  for (NSURL *const fontURL in fontURLs) {
    NSString *const fileName = fontURL.lastPathComponent;
    if (fileName == nil) {
      continue;
    }
    // A nil set means "write everything"; otherwise only write the fonts the editor marked embedded.
    if (allowedFontFileNames && ![allowedFontFileNames containsObject:fileName]) {
      continue;
    }
    NSString *const relativePath = [DDocumentFontsPath stringByAppendingPathComponent:fileName];
    // A font silently failing to be added would drop it from the saved bundle; surface it so a broken
    // save is diagnosable rather than losing the embedded font without a trace.
    NSError *addError = nil;
    [self addFileContents:fontURL isAlreadyCompressed:NO withPath:relativePath toSaveContext:context error:&addError];
    if (addError != nil) {
      NSLog(@"[Fonts] Failed to add embedded font %@ to save context: %@", fileName, addError);
    }
  }
}

- (NSError *)_failedToSaveDocumentError
{
  NSString *title = NSLocalizedString(@"Could not save the document at the specified location",
                                      @"Title for error when it fails to a document at the given location");
  NSString *description =
    NSLocalizedString(@"Try saving it at a different location", @"Prompt the user to try a different lcoation");
  return [NSError errorWithDomain:@"DDocument"
                             code:0
                         userInfo:@{
                           NSLocalizedRecoverySuggestionErrorKey : description,
                           NSLocalizedDescriptionKey : title,
                         }];
}

- (NSData *)_generateInfoJSONWithIconImageExists:(BOOL)iconExists
                            thumbnailImageExists:(BOOL)thumbnailImageExists
                               bannerImageExists:(BOOL)bannerImageExists
                                    andInfoModel:(DDocumentSystemInfoModel *)systemInfoModel
{
  NSMutableDictionary<NSString *, NSObject *> *toSerialize = [NSMutableDictionary new];

  // icons
  if (iconExists) {
    NSMutableDictionary<NSString *, NSString *> *iconsDictionary = [NSMutableDictionary new];

    iconsDictionary[DESystemFolderImagesLarge2XSuffix] = @"icon-large@2x.png";
    iconsDictionary[DESystemFolderImagesLarge1XSuffix] = @"icon-large.png";

    toSerialize[@"icons"] = iconsDictionary;
  }

  // thumbnails
  if (thumbnailImageExists) {
    NSMutableDictionary<NSString *, NSString *> *thumbnailsDictionary = [NSMutableDictionary new];
    thumbnailsDictionary[DESystemFolderImagesLarge2XSuffix] = @"thumbnail-large@2x.png";
    thumbnailsDictionary[DESystemFolderImagesLarge1XSuffix] = @"thumbnail-large.png";

    toSerialize[@"thumbnails"] = thumbnailsDictionary;
  }

  if (bannerImageExists) {
    NSMutableDictionary<NSString *, NSString *> *bannersDictionary = [NSMutableDictionary new];
    bannersDictionary[DESystemFolderImagesLarge2XSuffix] = @"banner-large@2x.png";
    bannersDictionary[DESystemFolderImagesLarge1XSuffix] = @"banner-large.png";

    toSerialize[@"banners"] = bannersDictionary;
  }

  if (NSString *const tagline = _systemInfoModel.tagline) {
    toSerialize[@"tagline"] = _trimmedString(tagline);
  }

  if (NSURL *const localExportDirectoryURL = _systemInfoModel.localExportDirectoryURL) {
    toSerialize[@"localExportDirectoryURL"] = [localExportDirectoryURL path];
  }


  if (NSString *const categoryIdentifier = _systemInfoModel.categoryIdentifier) {
    toSerialize[@"categoryIdentifier"] = _trimmedString(categoryIdentifier);
  }

  if (NSString *const categoryTitle = _systemInfoModel.categoryTitle) {
    toSerialize[@"categoryTitle"] = _trimmedString(categoryTitle);
  }

  // author
  toSerialize[@"author"] = _trimmedString(systemInfoModel.author);

  // system
  toSerialize[@"system"] = _trimmedString(systemInfoModel.systemID);

  if (NSString *const legacySystemID = _trimmedString(systemInfoModel.legacySystemID); legacySystemID.length) {
    toSerialize[@"legacySystemID"] = legacySystemID;
  }

  // name
  toSerialize[@"name"] = _trimmedString(systemInfoModel.name);

  // description
  toSerialize[@"description"] = _trimmedString(systemInfoModel.systemDescription);

  // release notes
  toSerialize[@"releaseNotes"] = _trimmedString(systemInfoModel.releaseNotes);

  // version
  toSerialize[@"version"] = _trimmedString(systemInfoModel.version);

  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:toSerialize options:NSJSONWritingPrettyPrinted error:nil];

  return jsonData;
}

// System writing
- (void)setSystemInfoModel:(DDocumentSystemInfoModel *)systemInfoModel
{
  _systemInfoModel = [systemInfoModel copy];
}

- (void)setDocumentColors:(DDocumentColors *)documentColors
{
  _documentColors = [documentColors copy];
}

@end
