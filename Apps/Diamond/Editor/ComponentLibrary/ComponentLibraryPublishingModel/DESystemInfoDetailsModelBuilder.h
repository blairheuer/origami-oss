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

@class DESystemInfoDetailsModel;
@class DESystemSemanticVersionModel;

NS_ASSUME_NONNULL_BEGIN

@interface DESystemInfoDetailsModelBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)systemInfoDetailsModelFromExistingSystemInfoDetailsModel:
  (DESystemInfoDetailsModel *)existingSystemInfoDetailsModel;

- (instancetype)initWithSystemID:(NSString *)systemID
                            name:(NSString *)name
                          author:(NSString *)author
                         version:(DESystemSemanticVersionModel *)version;

- (DESystemInfoDetailsModel *)build;
- (instancetype)withSystemID:(NSString *)systemID;
- (instancetype)withLegacySystemID:(nullable NSString *)legacySystemID;
- (instancetype)withName:(NSString *)name;
- (instancetype)withAuthor:(NSString *)author;
- (instancetype)withSystemDescription:(nullable NSString *)systemDescription;
- (instancetype)withVersion:(DESystemSemanticVersionModel *)version;
- (instancetype)withReleaseNotes:(nullable NSString *)releaseNotes;
- (instancetype)withKeywords:(nullable NSArray<NSString *> *)keywords;
- (instancetype)withIconURL:(nullable NSURL *)iconURL;
- (instancetype)withThumbnailURL:(nullable NSURL *)thumbnailURL;

@end

NS_ASSUME_NONNULL_END
