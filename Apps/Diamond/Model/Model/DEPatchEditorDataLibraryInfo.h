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

@class DEPatchEditorDataLibraryInfoExample;

D_FINAL_CLASS
@interface DEPatchEditorDataLibraryInfo : NSObject <NSCopying>

@property (nullable, nonatomic, readonly, copy) NSString *about;
@property (nullable, nonatomic, readonly, copy) NSString *details;
@property (nullable, nonatomic, readonly, copy) NSString *exampleImagesSemaphore;
@property (nullable, nonatomic, readonly, copy) NSString *platform;
@property (nullable, nonatomic, readonly, copy) NSString *deviceType;
@property (nullable, nonatomic, readonly, copy) NSString *system;
@property (nullable, nonatomic, readonly, copy) NSString *category;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *aliases;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *hotkeys;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *tags;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *relatedPatches;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *relatedLayers;
@property (nonatomic, readonly) BOOL useNewDocumentation;
@property (nonatomic, readonly) BOOL disableGeneratedPreviewImages;
@property (nonatomic, readonly) BOOL previewImagesDarkWash;
@property (nullable, nonatomic, readonly, copy) NSDictionary<NSString *, NSArray<NSNumber *> *> *exampleImages;
@property (nonatomic, readonly) BOOL disableStylingPreviewImages;
@property (nullable, nonatomic, readonly, copy) NSArray<DEPatchEditorDataLibraryInfoExample *> *embeddedExamples;
@property (nonatomic, readonly) BOOL availableInComponentsOnly;
@property (nonatomic, readonly) BOOL isDefaultVariant;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithAbout:(nullable NSString *)about
                        details:(nullable NSString *)details
         exampleImagesSemaphore:(nullable NSString *)exampleImagesSemaphore
                       platform:(nullable NSString *)platform
                     deviceType:(nullable NSString *)deviceType
                         system:(nullable NSString *)system
                       category:(nullable NSString *)category
                        aliases:(nullable NSArray<NSString *> *)aliases
                        hotkeys:(nullable NSArray<NSString *> *)hotkeys
                           tags:(nullable NSArray<NSString *> *)tags
                 relatedPatches:(nullable NSArray<NSString *> *)relatedPatches
                  relatedLayers:(nullable NSArray<NSString *> *)relatedLayers
            useNewDocumentation:(BOOL)useNewDocumentation
  disableGeneratedPreviewImages:(BOOL)disableGeneratedPreviewImages
          previewImagesDarkWash:(BOOL)previewImagesDarkWash
                  exampleImages:(nullable NSDictionary<NSString *, NSArray<NSNumber *> *> *)exampleImages
    disableStylingPreviewImages:(BOOL)disableStylingPreviewImages
               embeddedExamples:(nullable NSArray<DEPatchEditorDataLibraryInfoExample *> *)embeddedExamples
      availableInComponentsOnly:(BOOL)availableInComponentsOnly
               isDefaultVariant:(BOOL)isDefaultVariant NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
