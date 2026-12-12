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
#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#endif

#import <Model/DEResourceInfo.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEResourceInfoURLType) {
  DEResourceInfoURLTypeFile,
  DEResourceInfoURLTypeBookmark,
  DEResourceInfoURLTypePreview,
};

@class DEValue;

extern NSString *const kDEResourceInfoPasteboardType;

@interface DEResourceInfo (Utils)

- (instancetype)initWithDictionaryRepresentation:(NSDictionary<NSString *, id> *)dictionary;

- (instancetype)infoWithOpaque:(DEIdentifier)opaque;

- (instancetype)infoWithName:(NSString *)name;

- (instancetype)infoWithKey:(NSString *)key;

- (instancetype)infoWithUrls:(NSDictionary<NSNumber *, NSURL *> *)urlsForType;

- (instancetype)infoWithFileSize:(NSNumber *)fileSize;

- (instancetype)infoWithfileUTType:(NSString *)fileUTType;

- (BOOL)hasURLForType:(DEResourceInfoURLType)type;

- (BOOL)isImagePreview;

- (nullable NSURL *)URLForType:(DEResourceInfoURLType)type;

- (NSDictionary<NSString *, id> *)dictionaryRepresentation;

/// Returns a value representing this resource.
- (nullable DEValue *)value;

#if TARGET_OS_OSX

/// Writes the given resource infos to the pasteboard.
+ (void)writeResourceInfos:(nullable NSArray<DEResourceInfo *> *)resourceInfos toPasteboard:(NSPasteboard *)pasteboard;
/// Reads the resource infos from the pasteboard, if any.
+ (nullable NSArray<DEResourceInfo *> *)readResourceInfosFromPasteboard:(NSPasteboard *)pasteboard;

#endif

@end

NS_ASSUME_NONNULL_END
