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

NS_ASSUME_NONNULL_BEGIN

@class DEPatchEditorDataLibraryInfo;
@class DEPatchEditorDataLibraryInfoExample;

@interface DEPatchEditorDataLibraryInfoBuilder : NSObject

+ (instancetype)patchEditorDataLibraryInfo;
+ (instancetype)patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:
  (DEPatchEditorDataLibraryInfo *)existingPatchEditorDataLibraryInfo;

- (DEPatchEditorDataLibraryInfo *)build;
- (instancetype)withAbout:(nullable NSString *)about;
- (instancetype)withDetails:(nullable NSString *)details;
- (instancetype)withExampleImagesSemaphore:(nullable NSString *)exampleImagesSemaphore;
- (instancetype)withPlatform:(nullable NSString *)platform;
- (instancetype)withDeviceType:(nullable NSString *)deviceType;
- (instancetype)withSystem:(nullable NSString *)system;
- (instancetype)withCategory:(nullable NSString *)category;
- (instancetype)withAliases:(nullable NSArray<NSString *> *)aliases;
- (instancetype)withHotkeys:(nullable NSArray<NSString *> *)hotkeys;
- (instancetype)withTags:(nullable NSArray<NSString *> *)tags;
- (instancetype)withRelatedPatches:(nullable NSArray<NSString *> *)relatedPatches;
- (instancetype)withRelatedLayers:(nullable NSArray<NSString *> *)relatedLayers;
- (instancetype)withUseNewDocumentation:(BOOL)useNewDocumentation;
- (instancetype)withDisableGeneratedPreviewImages:(BOOL)disableGeneratedPreviewImages;
- (instancetype)withPreviewImagesDarkWash:(BOOL)previewImagesDarkWash;
- (instancetype)withExampleImages:(nullable NSDictionary<NSString *, NSArray<NSNumber *> *> *)exampleImages;
- (instancetype)withDisableStylingPreviewImages:(BOOL)disableStylingPreviewImages;
- (instancetype)withEmbeddedExamples:(nullable NSArray<DEPatchEditorDataLibraryInfoExample *> *)embeddedExamples;
- (instancetype)withAvailableInComponentsOnly:(BOOL)availableInComponentsOnly;
- (instancetype)withIsDefaultVariant:(BOOL)isDefaultVariant;

@end

NS_ASSUME_NONNULL_END
