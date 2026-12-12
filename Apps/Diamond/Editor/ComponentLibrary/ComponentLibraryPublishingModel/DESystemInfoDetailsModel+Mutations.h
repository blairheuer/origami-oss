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

#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DESystemInfoDetailsModel (Mutations)

- (DESystemInfoDetailsModel *)withSystemID:(NSString *)systemID;
- (DESystemInfoDetailsModel *)withLegacySystemID:(nullable NSString *)legacySystemID;
- (DESystemInfoDetailsModel *)withName:(NSString *)name;
- (DESystemInfoDetailsModel *)withSystemDescription:(nullable NSString *)systemDescription;
- (DESystemInfoDetailsModel *)withAuthor:(NSString *)author;
- (DESystemInfoDetailsModel *)withVersion:(DESystemSemanticVersionModel *)version;
- (DESystemInfoDetailsModel *)withReleaseNotes:(nullable NSString *)releaseNotes;
- (DESystemInfoDetailsModel *)withKeywords:(NSArray<NSString *> *)keywords;
- (DESystemInfoDetailsModel *)withIconURL:(NSURL *)iconURL;
- (DESystemInfoDetailsModel *)withThumbnailURL:(NSURL *)thumbnailURL;

@end

NS_ASSUME_NONNULL_END
