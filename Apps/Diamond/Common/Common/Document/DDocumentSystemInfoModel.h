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

D_FINAL_CLASS
@interface DDocumentSystemInfoModel : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *systemID;
@property (nullable, nonatomic, readonly, copy) NSString *legacySystemID;
@property (nonatomic, readonly, copy) NSString *systemDescription;
@property (nonatomic, readonly, copy) NSString *author;
@property (nonatomic, readonly, copy) NSString *version;
@property (nullable, nonatomic, readonly, copy) NSString *releaseNotes;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *keywords;
@property (nullable, nonatomic, readonly, copy) NSURL *iconURL;
@property (nullable, nonatomic, readonly, copy) NSURL *thumbnailURL;
@property (nullable, nonatomic, readonly, copy) NSURL *textStylesURL;
@property (nullable, nonatomic, readonly, copy) NSURL *colorsURL;
@property (nonatomic, readonly, copy) NSData *componentsData;
@property (nullable, nonatomic, readonly, copy) NSURL *localExportDirectoryURL;
@property (nullable, nonatomic, readonly, copy) NSString *tagline;
@property (nullable, nonatomic, readonly, copy) NSString *categoryIdentifier;
@property (nullable, nonatomic, readonly, copy) NSString *categoryTitle;
@property (nullable, nonatomic, readonly, copy) NSURL *bannerImageURL;
@property (nonatomic, readonly) BOOL publishToStore;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithName:(NSString *)name
                    systemID:(NSString *)systemID
              legacySystemID:(nullable NSString *)legacySystemID
           systemDescription:(NSString *)systemDescription
                      author:(NSString *)author
                     version:(NSString *)version
                releaseNotes:(nullable NSString *)releaseNotes
                    keywords:(nullable NSArray<NSString *> *)keywords
                     iconURL:(nullable NSURL *)iconURL
                thumbnailURL:(nullable NSURL *)thumbnailURL
               textStylesURL:(nullable NSURL *)textStylesURL
                   colorsURL:(nullable NSURL *)colorsURL
              componentsData:(NSData *)componentsData
     localExportDirectoryURL:(nullable NSURL *)localExportDirectoryURL
                     tagline:(nullable NSString *)tagline
          categoryIdentifier:(nullable NSString *)categoryIdentifier
               categoryTitle:(nullable NSString *)categoryTitle
              bannerImageURL:(nullable NSURL *)bannerImageURL
              publishToStore:(BOOL)publishToStore NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
