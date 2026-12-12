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
#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif
#import <Common/DPlatformDefines.h>
#import <Utils/DDefines.h>

/* Provides Information Regarding an Origami Studio document without having to load the entire file */
typedef NS_ENUM(NSInteger, DDocumentInfoPreviewImageSource) {
  DDocumentInfoPreviewImageSourceNone = 0,
  DDocumentInfoPreviewImageSourceUser,
  DDocumentInfoPreviewImageSourceGenerated,
};

@interface DDocumentInfoModel : NSObject

+ (instancetype)newWithName:(NSString *)name
        detailedDescription:(NSString *)detailedDescription
                     author:(NSString *)author
                    version:(NSString *)version
               previewImage:(DImage *)previewImage;

+ (instancetype)newWithName:(NSString *)name
        detailedDescription:(NSString *)detailedDescription
                     author:(NSString *)author
                    version:(NSString *)version
               previewImage:(DImage *)previewImage
               profileImage:(DImage *)profileImage;

+ (instancetype)newWithName:(NSString *)name
        detailedDescription:(NSString *)detailedDescription
                     author:(NSString *)author
                    version:(NSString *)version
               previewImage:(DImage *)previewImage
         previewImageSource:(DDocumentInfoPreviewImageSource)previewImageSource
            previewVideoURL:(NSURL *)previewVideoURL
           previewVideoPath:(NSString *)previewVideoPath
               profileImage:(DImage *)profileImage;

+ (instancetype)newWithRepresentation:(NSDictionary *)representation
                         previewImage:(DImage *)previewImage
                     previewVideoPath:(NSString *)previewVideoPath
                      previewVideoURL:(NSURL *)previewVideoURL;

+ (instancetype)defaultInfoModel;

- (NSDictionary *)dictionaryRepresentation;

@property (nonatomic, readonly, copy) NSString *name;

@property (nonatomic, readonly, copy) NSString *author;

@property (nonatomic, readonly, copy) NSString *version;

@property (nonatomic, readonly, copy) NSString *detailedDescription;

@property (nonatomic, readonly, strong) DImage *previewImage;

@property (nonatomic, readonly, assign) DDocumentInfoPreviewImageSource previewImageSource;

@property (nonatomic, readonly, strong) NSURL *previewVideoURL;

@property (nonatomic, readonly, copy) NSString *previewVideoPath;

@property (nonatomic, readonly, strong) DImage *profileImage;

#pragma mark - Mutations

- (instancetype)modelWithName:(NSString *)name;

- (instancetype)modelWithAuthor:(NSString *)author;

- (instancetype)modelWithVersion:(NSString *)version;

- (instancetype)modelWithDetailedDescription:(NSString *)description;

- (instancetype)modelWithPreviewImage:(DImage *)previewImage;

- (instancetype)modelWithGeneratedPreviewImage:(DImage *)previewImage;

- (instancetype)modelWithPreviewVideoURL:(NSURL *)previewVideoURL;

- (instancetype)modelByClearingPreviewVideo;

- (instancetype)modelWithProfileImage:(DImage *)profileImage;

@end
