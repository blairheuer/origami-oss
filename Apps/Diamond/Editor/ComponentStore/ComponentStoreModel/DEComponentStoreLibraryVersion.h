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
@class DEComponentStoreComponentInfoModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * A version of a component store library.
 */
D_FINAL_CLASS
@interface DEComponentStoreLibraryVersion : NSObject <NSCopying>

/**
 * Boolean denoting whether the version is marked as published on the server (i.e., it is a valid version model of the library).
 */
@property (nonatomic, readonly) BOOL isPublished;
/**
 * A model representing the version number.
 */
@property (nonatomic, readonly, copy) DESystemSemanticVersionModel *semanticVersion;
/**
 * Release notes for this version.
 */
@property (nullable, nonatomic, readonly, copy) NSString *releaseNotes;
/**
 * A formated string indicating when the library was last updated.
 */
@property (nonatomic, readonly, copy) NSString *lastUpdated;
/**
 * The URL for downloading this version of the component library.
 */
@property (nullable, nonatomic, readonly, copy) NSURL *componentLibraryURL;
/**
 * The URL for downloading this version of the component library maker. For authors only.
 */
@property (nullable, nonatomic, readonly, copy) NSURL *componentLibraryMakerURL;
/**
 * Version of the origami file itself. This is for checking compatibility. If 0, then the library does not specify and it should not be used for comparison.
 */
@property (nonatomic, readonly) NSUInteger origamiFileVersion;
/**
 * Array of models, representing information for the components in this version of the library.
 */
@property (nonatomic, readonly, copy) NSArray<DEComponentStoreComponentInfoModel *> *components;

D_INIT_AND_NEW_UNAVAILABLE

/**
 * @param isPublished Boolean denoting whether the version is marked as published on the server (i.e., it is a valid version model of the library).
 * @param semanticVersion A model representing the version number.
 * @param releaseNotes Release notes for this version.
 * @param lastUpdated A formated string indicating when the library was last updated.
 * @param componentLibraryURL The URL for downloading this version of the component library.
 * @param componentLibraryMakerURL The URL for downloading this version of the component library maker. For authors only.
 * @param origamiFileVersion Version of the origami file itself. This is for checking compatibility. If 0, then the library does not specify and it should not be used for comparison.
 * @param components Array of models, representing information for the components in this version of the library.
 */
- (instancetype)initWithIsPublished:(BOOL)isPublished
                    semanticVersion:(DESystemSemanticVersionModel *)semanticVersion
                       releaseNotes:(nullable NSString *)releaseNotes
                        lastUpdated:(NSString *)lastUpdated
                componentLibraryURL:(nullable NSURL *)componentLibraryURL
           componentLibraryMakerURL:(nullable NSURL *)componentLibraryMakerURL
                 origamiFileVersion:(NSUInteger)origamiFileVersion
                         components:(NSArray<DEComponentStoreComponentInfoModel *> *)components
  NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
