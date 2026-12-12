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

@class DESystemSemanticVersionModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents details of a Component System that are entered during Step 1 of the Component System Publishing Wizard.
 */
D_FINAL_CLASS
@interface DESystemInfoDetailsModel : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *systemID;
/**
 * The systemID before converting to the new UUID, if any.
 */
@property (nullable, nonatomic, readonly, copy) NSString *legacySystemID;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *author;
@property (nullable, nonatomic, readonly, copy) NSString *systemDescription;
/**
 * Represents the current version of this library, using semantic versioning
 */
@property (nonatomic, readonly, copy) DESystemSemanticVersionModel *version;
@property (nullable, nonatomic, readonly, copy) NSString *releaseNotes;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *keywords;
@property (nullable, nonatomic, readonly, copy) NSURL *iconURL;
@property (nullable, nonatomic, readonly, copy) NSURL *thumbnailURL;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSystemID:(NSString *)systemID
                  legacySystemID:(nullable NSString *)legacySystemID
                            name:(NSString *)name
                          author:(NSString *)author
               systemDescription:(nullable NSString *)systemDescription
                         version:(DESystemSemanticVersionModel *)version
                    releaseNotes:(nullable NSString *)releaseNotes
                        keywords:(nullable NSArray<NSString *> *)keywords
                         iconURL:(nullable NSURL *)iconURL
                    thumbnailURL:(nullable NSURL *)thumbnailURL NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
