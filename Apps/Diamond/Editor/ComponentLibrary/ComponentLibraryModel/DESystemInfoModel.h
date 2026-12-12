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

@class DEColorKitModel;
@class DESystemSemanticVersionModel;
@class DETypeKitModel;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const kDESystemInfoLargeIconPrefix;

@interface DESystemInfoModel : NSObject

+ (nullable instancetype)newWithName:(NSString *)name
                 detailedDescription:(NSString *)detailedDescription
                              author:(nullable NSString *)author
                     semanticVersion:(DESystemSemanticVersionModel *)semanticVersion
                            systemID:(NSString *)systemID
                      legacySystemID:(nullable NSString *)legacySystemID
                         packageName:(NSString *)packageName
                              colors:(nullable DEColorKitModel *)colors
                          textStyles:(nullable DETypeKitModel *)styles
                   iconImagesByScale:(nullable NSDictionary<NSString *, NSImage *> *)iconImagesByScale
              thumbnailImagesByScale:(nullable NSDictionary<NSString *, NSImage *> *)thumbnailImagesByScale;

+ (nullable instancetype)systemInfoModelForSystemAtURL:(NSURL *)URL;

/// Helper to just peek and grab the name out of the system instead of creating entire system.
+ (nullable NSString *)nameFromSystemInfoModelForSystemAtURL:(NSURL *)URL;

/// Returns the prefix to use for component prototypes. This is usually the systemID, but if we have
/// a legacySystemID, that will be used instead to avoid orphaning components after updating systemID.
@property (nonatomic, readonly, copy) NSString *componentPrototypePrefix;

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *detailedDescription;
@property (nonatomic, readonly, copy) NSString *author;
@property (nonatomic, readonly, copy) DESystemSemanticVersionModel *semanticVersion;
@property (nonatomic, readonly, copy) NSString *systemID;
/// The systemID before converting to the new UUID, if any.
@property (nullable, nonatomic, readonly, copy) NSString *legacySystemID;
@property (nonatomic, readonly, copy) NSString *packageName;
@property (nullable, nonatomic, readonly, copy) DEColorKitModel *colors;
@property (nullable, nonatomic, readonly, copy) DETypeKitModel *textStyles;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSImage *> *iconImagesByScale;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, NSImage *> *thumbnailImagesByScale;
- (NSImage *)largeIconImageForScale:(CGFloat)scale;
- (NSImage *)smallIconImageForScale:(CGFloat)scale;

// Can be used when enumerating all keys of iconImagesByScale to get a same filename
- (NSString *)iconImageFileNameForScaleKey:(NSString *)scaleKey;

- (NSImage *)largeThumbnailImageForScale:(CGFloat)scale;
- (NSImage *)smallThumbnailImageForScale:(CGFloat)scale;
// Can be used when enumerating all keys of thumbnailImagesByScale to get a same filename
- (NSString *)thumbnailImageFileNameForScaleKey:(NSString *)scaleKey;

// Mutations
- (instancetype)modelWithName:(NSString *)name;
- (instancetype)modelWithDescription:(NSString *)description;
- (instancetype)modelWithAuthor:(NSString *)author;
- (instancetype)modelWithVersion:(NSString *)version;
- (instancetype)modelWithSystemID:(NSString *)system;
- (instancetype)modelWithLegacySystemID:(nullable NSString *)system;
- (instancetype)modelWithIconsByScale:(NSDictionary<NSString *, NSImage *> *)iconsByScale;
- (instancetype)modelWithThumbnailsByScale:(NSDictionary<NSString *, NSImage *> *)thumbnailsByScale;

// Serialization
- (NSDictionary<NSString *, id> *)dictionaryRepresentation;

- (NSComparisonResult)compareSystemInfoVersion:(DESystemInfoModel *)model;

@end

NS_ASSUME_NONNULL_END
