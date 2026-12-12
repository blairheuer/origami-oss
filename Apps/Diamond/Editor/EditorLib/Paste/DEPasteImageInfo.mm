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

#import "DEPasteImageInfo.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreferences.h>

@implementation DEPasteImageInfo {
  NSData *_bitmapImageData;
  NSString *_bitmapFileName;

  NSData *_vectorImageData;
  NSString *_vectorFileName;
}

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  return [pasteboard availableTypeFromArray:self.class.validContentTypes] != nil;
}

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
{
  // Confirm that we have at least one valid image type in the pasteboard.
  NSString *preferredContentType = [pasteboard availableTypeFromArray:self.validContentTypes];
  if (!preferredContentType) {
    return nil;
  }

  DEPasteImageInfo *info = [DEPasteImageInfo new];
  info->_bitmapContentType = [pasteboard availableTypeFromArray:[self _bitmapContentTypes]];
  info->_vectorContentType = [pasteboard availableTypeFromArray:[self _vectorContentTypes]];

  BOOL isVectorType = [[self.class _vectorContentTypes] containsObject:preferredContentType];
  info->_preferredPasteType = isVectorType ? DEPasteTypeImageVector : DEPasteTypeImageBitmap;

  // Grab bitmap data.
  [self _loadImageDataFromPasteboard:pasteboard
                        contentTypes:[self _bitmapContentTypes]
                            callback:^(NSData *imageData, NSString *fileName) {
                              if (imageData != nil && fileName != nil) {
                                info->_bitmapImageData = imageData;
                                info->_bitmapFileName = fileName;
                              }
                            }];

  // Grab vector data.
  [self _loadImageDataFromPasteboard:pasteboard
                        contentTypes:[self _vectorContentTypes]
                            callback:^(NSData *imageData, NSString *fileName) {
                              if (imageData != nil && fileName != nil) {
                                info->_vectorImageData = imageData;
                                info->_vectorFileName = fileName;
                              }
                            }];

  // If neither bitmap nor vector data could be loaded, return nil since we have no data.
  if (info->_bitmapImageData == nil && info->_vectorImageData == nil) {
    return nil;
  }

  return info;
}

+ (void)_loadImageDataFromPasteboard:(NSPasteboard *)pasteboard
                        contentTypes:(NSArray<NSString *> *)contentTypes
                            callback:(void (^)(NSData *imageData, NSString *fileName))callback
{
  // Check that we have a usable type within the content types. If not, we won't do anything.
  NSString *usableType = [pasteboard availableTypeFromArray:contentTypes];
  if (!usableType) {
    callback(nil, nil);
    return;
  }

  // Make sure that we can get the file extension for the usable type.
  NSString *extension = [DEResourceManager extensionForContentType:usableType];
  if (!extension) {
    DEReportMustFix(@"DEPasteImageInfo: Unable to determine file extension for content type: %@.", usableType);
    callback(nil, nil);
    return;
  }

  // Make sure that we can get the image data for the usable type.
  NSData *imageData = [pasteboard dataForType:usableType];
  if (!imageData) {
    DEReportMustFix(@"DEPasteImageInfo: Unable to get image data for content type: %@.", usableType);
    callback(nil, nil);
    return;
  }

  // Success, return the image data and file name.
  callback(imageData, [@"Paste" stringByAppendingPathExtension:extension]);
}

+ (NSArray *)validContentTypes
{
  // TODO(14099509): These are copied to +[DEDragDestinationView acceptedPasteboardDataTypes] and could be centralized.

  // Return bitmap and vector types, preferring the bitmap types by putting first.
  return [[self _bitmapContentTypes] arrayByAddingObjectsFromArray:[self _vectorContentTypes]];
}

+ (NSArray *)_bitmapContentTypes
{
  return @[ UTTypePNG.identifier, UTTypeJPEG.identifier, UTTypeTIFF.identifier ];
}

+ (NSArray *)_vectorContentTypes
{
  return @[ UTTypePDF.identifier ];
}

- (DEProspectiveResource *)bitmapImageWithOriginScale:(CGFloat)originScale
{
  return [DEProspectiveResource imageResourceWithData:_bitmapImageData
                                             fileName:_bitmapFileName
                                          originScale:originScale];
}

- (DEProspectiveResource *)vectorImageWithOriginScale:(CGFloat)originScale
{
  return [DEProspectiveResource imageResourceWithData:_vectorImageData
                                             fileName:_vectorFileName
                                          originScale:originScale];
}

- (BOOL)hasBitmapData
{
  return _bitmapImageData != nil;
}

- (BOOL)hasVectorData
{
  return _vectorImageData != nil;
}

#pragma mark - Misc

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _bitmapContentType.hash ^ _vectorContentType.hash ^ _preferredPasteType ^ _bitmapImageData.hash ^
    _bitmapFileName.hash ^ _vectorImageData.hash ^ _vectorFileName.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPasteImageInfo:object];
}

- (BOOL)isEqualToPasteImageInfo:(DEPasteImageInfo *)other
{
  if (self == other) {
    return YES;
  }

  return other &&
    (_bitmapContentType == other->_bitmapContentType ||
     [_bitmapContentType isEqualToString:other->_bitmapContentType]) &&
    (_vectorContentType == other->_vectorContentType ||
     [_vectorContentType isEqualToString:other->_vectorContentType]) &&
    (_preferredPasteType == other->_preferredPasteType) &&
    (_bitmapImageData == other->_bitmapImageData || [_bitmapImageData isEqualToData:other->_bitmapImageData]) &&
    (_bitmapFileName == other->_bitmapFileName || [_bitmapFileName isEqualToString:other->_bitmapFileName]) &&
    (_vectorImageData == other->_vectorImageData || [_vectorImageData isEqualToData:other->_vectorImageData]) &&
    (_vectorFileName == other->_vectorFileName || [_vectorFileName isEqualToString:other->_vectorFileName]);
}

@end
