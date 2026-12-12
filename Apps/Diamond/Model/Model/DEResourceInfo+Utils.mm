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

#import "DEResourceInfo+Utils.h"

#import <CoreGraphics/CoreGraphics.h>

#import <Common/DDocument.h>
#import <Model/DEIdentifier.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEResourceInfoOpaqueKey = @"opaque";
static NSString *const kDEResourceInfoTypeKey = @"type";
static NSString *const kDEResourceInfoTypeNameKey = @"type-name";
static NSString *const kDEResourceInfoContainerTypeKey = @"media-format";
static NSString *const kDEResourceInfoSizeKey = @"size";
static NSString *const kDEResourceInfoScaleKey = @"scale";
static NSString *const kDEResourceInfoDurationKey = @"duration";
static NSString *const kDEResourceInfoNameKey = @"name";
static NSString *const kDEResourceInfoFilePathKey = @"file-path";
static NSString *const kDEResourceInfoBookmarkPathKey = @"bookmark-path";
static NSString *const kDEResourceInfoPreviewPathKey = @"preview-path";
static NSString *const kDEResourceInfoDocumentTypeKey = @"document-type";
static NSString *const kDEResourceInfoKey = @"key";

NSString *const kDEResourceInfoPasteboardType = @"com.facebook.diamond.resourceInfo.v1";

@implementation DEResourceInfo (Utils)

- (instancetype)initWithDictionaryRepresentation:(NSDictionary<NSString *, id> *)dictionary
{
  NSMutableDictionary<NSNumber *, NSURL *> *urlsByType = [NSMutableDictionary dictionary];
  NSString *filePath = dictionary[kDEResourceInfoFilePathKey];
  if (filePath) {
    urlsByType[@(DEResourceInfoURLTypeFile)] = [NSURL fileURLWithPath:filePath];
  }
  NSString *bookmarkPath = dictionary[kDEResourceInfoBookmarkPathKey];
  if (bookmarkPath) {
    urlsByType[@(DEResourceInfoURLTypeBookmark)] = [NSURL fileURLWithPath:bookmarkPath];
  }
  NSString *previewPath = dictionary[kDEResourceInfoPreviewPathKey];
  if (previewPath) {
    urlsByType[@(DEResourceInfoURLTypePreview)] = [NSURL fileURLWithPath:previewPath];
  }

  NSDictionary<NSString *, NSNumber *> *sizeRepresentation = dictionary[kDEResourceInfoSizeKey];
  return [self
    initWithOpaque:[dictionary[kDEResourceInfoOpaqueKey] deIdentifierValue]
              type:(DEResourceType)[dictionary[kDEResourceInfoTypeKey] unsignedIntegerValue]
     containerType:[dictionary[kDEResourceInfoContainerTypeKey] deIdentifierValue]
              size:CGSizeMake([sizeRepresentation[@"width"] floatValue], [sizeRepresentation[@"height"] floatValue])
             scale:[(NSNumber *)dictionary[kDEResourceInfoScaleKey] floatValue]
          duration:[(NSNumber *)dictionary[kDEResourceInfoDurationKey] floatValue]
              name:dictionary[kDEResourceInfoNameKey]
               key:dictionary[kDEResourceInfoKey]
      documentType:dictionary[kDEResourceInfoDocumentTypeKey]
       urlsForType:urlsByType
          fileSize:nil
        fileUTType:nil];
}

- (instancetype)infoWithOpaque:(DEIdentifier)opaque
{
  return [[DEResourceInfo alloc] initWithOpaque:opaque
                                           type:self.type
                                  containerType:self.containerType
                                           size:self.size
                                          scale:self.scale
                                       duration:self.duration
                                           name:self.name
                                            key:self.key
                                   documentType:self.documentType
                                    urlsForType:self.urlsForType
                                       fileSize:self.fileSize
                                     fileUTType:self.fileUTType];
}

- (instancetype)infoWithName:(NSString *)name
{
  return [[DEResourceInfo alloc] initWithOpaque:self.opaque
                                           type:self.type
                                  containerType:self.containerType
                                           size:self.size
                                          scale:self.scale
                                       duration:self.duration
                                           name:name
                                            key:nil
                                   documentType:self.documentType
                                    urlsForType:self.urlsForType
                                       fileSize:self.fileSize
                                     fileUTType:self.fileUTType];
}

- (instancetype)infoWithKey:(NSString *)key
{
  return [[DEResourceInfo alloc] initWithOpaque:self.opaque
                                           type:self.type
                                  containerType:self.containerType
                                           size:self.size
                                          scale:self.scale
                                       duration:self.duration
                                           name:self.name
                                            key:key
                                   documentType:self.documentType
                                    urlsForType:self.urlsForType
                                       fileSize:self.fileSize
                                     fileUTType:self.fileUTType];
}

- (instancetype)infoWithUrls:(NSDictionary<NSNumber *, NSURL *> *)urlsForType
{
  return [[DEResourceInfo alloc] initWithOpaque:self.opaque
                                           type:self.type
                                  containerType:self.containerType
                                           size:self.size
                                          scale:self.scale
                                       duration:self.duration
                                           name:self.name
                                            key:self.key
                                   documentType:self.documentType
                                    urlsForType:urlsForType
                                       fileSize:self.fileSize
                                     fileUTType:self.fileUTType];
}

- (instancetype)infoWithFileSize:(NSNumber *)fileSize
{
  return [[DEResourceInfo alloc] initWithOpaque:self.opaque
                                           type:self.type
                                  containerType:self.containerType
                                           size:self.size
                                          scale:self.scale
                                       duration:self.duration
                                           name:self.name
                                            key:self.key
                                   documentType:self.documentType
                                    urlsForType:self.urlsForType
                                       fileSize:fileSize
                                     fileUTType:self.fileUTType];
}

- (instancetype)infoWithfileUTType:(NSString *)fileUTType
{
  return [[DEResourceInfo alloc] initWithOpaque:self.opaque
                                           type:self.type
                                  containerType:self.containerType
                                           size:self.size
                                          scale:self.scale
                                       duration:self.duration
                                           name:self.name
                                            key:self.key
                                   documentType:self.documentType
                                    urlsForType:self.urlsForType
                                       fileSize:self.fileSize
                                     fileUTType:fileUTType];
}

- (BOOL)hasURLForType:(DEResourceInfoURLType)type
{
  return self.urlsForType[@(type)] != nil;
}

- (BOOL)isImagePreview
{
  return self.type == DEResourceTypeImage && [self.name hasSuffix:DDocumentInfoPreviewImagePath];
}

- (nullable NSURL *)URLForType:(DEResourceInfoURLType)type
{
  return self.urlsForType[@(type)];
}

static NSString *resourceTypeAsString(DEResourceType type)
{
  switch (type) {
    case DEResourceTypeImage:
      return @"Image";
    case DEResourceTypeVideo:
      return @"Video";
    case DEResourceTypeSound:
      return @"Sound";
    case DEResourceTypeDataFile:
      return @"Data File";
    case DEResourceTypeScript:
      return @"Patch Script";
    case DEResourceTypeKeyframes:
      return @"Keyframes";
    case DEResourceTypeSparkEffect:
      return @"Spark Effect";
    case DEResourceTypeLottieAnimation:
      return @"Lottie Animation";
    case DEResourceTypeModel3D:
      return @"3D Model";
    case DEResourceTypeUnknown:
    default:
      return @"Unknown Type";
  }
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  NSMutableDictionary *dictionary = [NSMutableDictionary new];
  dictionary[kDEResourceInfoOpaqueKey] = @(self.opaque);
  dictionary[kDEResourceInfoTypeKey] = @(self.type);
  dictionary[kDEResourceInfoTypeNameKey] = resourceTypeAsString(self.type);
  dictionary[kDEResourceInfoContainerTypeKey] = @(self.containerType);
  dictionary[kDEResourceInfoSizeKey] = @{@"width" : @(self.size.width), @"height" : @(self.size.height)};
  dictionary[kDEResourceInfoScaleKey] = @(self.scale);
  dictionary[kDEResourceInfoDurationKey] = @(self.duration);
  dictionary[kDEResourceInfoNameKey] = self.name;
  dictionary[kDEResourceInfoDocumentTypeKey] = self.documentType;
  dictionary[kDEResourceInfoKey] = self.key;
  // Note: self.fileSize and self.fileUTType are not set as we are not serializing these properties at the moment.

  NSURL *fileURL = [self URLForType:DEResourceInfoURLTypeFile];
  if (fileURL) {
    dictionary[kDEResourceInfoFilePathKey] = fileURL.path;
  }
  NSURL *bookmarkURL = [self URLForType:DEResourceInfoURLTypeBookmark];
  if (bookmarkURL) {
    dictionary[kDEResourceInfoBookmarkPathKey] = bookmarkURL.path;
  }
  NSURL *previewURL = [self URLForType:DEResourceInfoURLTypePreview];
  if (previewURL) {
    dictionary[kDEResourceInfoPreviewPathKey] = previewURL.path;
  }

  return dictionary;
}

- (nullable DEValue *)value
{
  switch (self.type) {
    case DEResourceTypeImage:
      return [DEValue valueWithImage:self.opaque];
    case DEResourceTypeVideo:
      return [DEValue valueWithVideo:self.opaque];
    case DEResourceTypeSound:
      return [DEValue valueWithSound:self.opaque];
    case DEResourceTypeDataFile:
      return [DEValue valueWithDataFileForOpaque:self.opaque];
    case DEResourceTypeScript:
      return [DEValue valueWithScriptForOpaque:self.opaque];
    case DEResourceTypeKeyframes:
      return [DEValue valueWithKeyframes:self.opaque];
    case DEResourceTypeSparkEffect:
      return [DEValue valueWithSparkEffect:self.opaque];
    case DEResourceTypeLottieAnimation:
      return [DEValue valueWithLottieAnimation:self.opaque];
    case DEResourceTypeModel3D:
      return [DEValue valueWith3DModel:self.opaque];
    case DEResourceTypeUnknown:
    default:
      return nil;
  }
}

#if TARGET_OS_OSX

+ (void)writeResourceInfos:(nullable NSArray<DEResourceInfo *> *)resourceInfos toPasteboard:(NSPasteboard *)pasteboard
{
  if (!resourceInfos.count) {
    return;
  }

  NSArray<NSDictionary<NSString *, id> *> *references = [resourceInfos map:^id(DEResourceInfo *obj) {
    return [obj dictionaryRepresentation];
  }];
  [pasteboard setPropertyList:references forType:kDEResourceInfoPasteboardType];
}

/// Reads the resource infos from the pasteboard, if any.
+ (nullable NSArray<DEResourceInfo *> *)readResourceInfosFromPasteboard:(NSPasteboard *)pasteboard
{
  NSArray<NSDictionary<NSString *, id> *> *resourceDictionaryRepresentations =
    [pasteboard propertyListForType:kDEResourceInfoPasteboardType];
  return [resourceDictionaryRepresentations map:^id(NSDictionary *obj) {
    return [[DEResourceInfo alloc] initWithDictionaryRepresentation:obj];
  }];
}

#endif

@end

NS_ASSUME_NONNULL_END
