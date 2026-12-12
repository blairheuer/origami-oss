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

#import "DEPatchEditorDataLibraryInfoBuilder.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorDataLibraryInfoBuilder {
  NSString *_Nullable _about;
  NSString *_Nullable _details;
  NSString *_Nullable _exampleImagesSemaphore;
  NSString *_Nullable _platform;
  NSString *_Nullable _deviceType;
  NSString *_Nullable _system;
  NSString *_Nullable _category;
  NSArray<NSString *> *_Nullable _aliases;
  NSArray<NSString *> *_Nullable _hotkeys;
  NSArray<NSString *> *_Nullable _tags;
  NSArray<NSString *> *_Nullable _relatedPatches;
  NSArray<NSString *> *_Nullable _relatedLayers;
  BOOL _useNewDocumentation;
  BOOL _disableGeneratedPreviewImages;
  BOOL _previewImagesDarkWash;
  NSDictionary<NSString *, NSArray<NSNumber *> *> *_Nullable _exampleImages;
  BOOL _disableStylingPreviewImages;
  NSArray<DEPatchEditorDataLibraryInfoExample *> *_Nullable _embeddedExamples;
  BOOL _availableInComponentsOnly;
  BOOL _isDefaultVariant;
}

+ (instancetype)patchEditorDataLibraryInfo
{
  return [self new];
}

+ (instancetype)patchEditorDataLibraryInfoFromExistingPatchEditorDataLibraryInfo:
  (DEPatchEditorDataLibraryInfo *)existingPatchEditorDataLibraryInfo
{
  DEReportMustFixIfNil(existingPatchEditorDataLibraryInfo,
                       @"Expected `existingPatchEditorDataLibraryInfo` to be non-nil");
  DEPatchEditorDataLibraryInfoBuilder *builder = [self new];
  builder->_about = [existingPatchEditorDataLibraryInfo.about copy];
  builder->_details = [existingPatchEditorDataLibraryInfo.details copy];
  builder->_exampleImagesSemaphore = [existingPatchEditorDataLibraryInfo.exampleImagesSemaphore copy];
  builder->_platform = [existingPatchEditorDataLibraryInfo.platform copy];
  builder->_deviceType = [existingPatchEditorDataLibraryInfo.deviceType copy];
  builder->_system = [existingPatchEditorDataLibraryInfo.system copy];
  builder->_category = [existingPatchEditorDataLibraryInfo.category copy];
  builder->_aliases = [existingPatchEditorDataLibraryInfo.aliases copy];
  builder->_hotkeys = [existingPatchEditorDataLibraryInfo.hotkeys copy];
  builder->_tags = [existingPatchEditorDataLibraryInfo.tags copy];
  builder->_relatedPatches = [existingPatchEditorDataLibraryInfo.relatedPatches copy];
  builder->_relatedLayers = [existingPatchEditorDataLibraryInfo.relatedLayers copy];
  builder->_useNewDocumentation = existingPatchEditorDataLibraryInfo.useNewDocumentation;
  builder->_disableGeneratedPreviewImages = existingPatchEditorDataLibraryInfo.disableGeneratedPreviewImages;
  builder->_previewImagesDarkWash = existingPatchEditorDataLibraryInfo.previewImagesDarkWash;
  builder->_exampleImages = [existingPatchEditorDataLibraryInfo.exampleImages copy];
  builder->_disableStylingPreviewImages = existingPatchEditorDataLibraryInfo.disableStylingPreviewImages;
  builder->_embeddedExamples = [existingPatchEditorDataLibraryInfo.embeddedExamples copy];
  builder->_availableInComponentsOnly = existingPatchEditorDataLibraryInfo.availableInComponentsOnly;
  builder->_isDefaultVariant = existingPatchEditorDataLibraryInfo.isDefaultVariant;
  return builder;
}

- (DEPatchEditorDataLibraryInfo *)build
{
  return [[DEPatchEditorDataLibraryInfo alloc] initWithAbout:_about
                                                     details:_details
                                      exampleImagesSemaphore:_exampleImagesSemaphore
                                                    platform:_platform
                                                  deviceType:_deviceType
                                                      system:_system
                                                    category:_category
                                                     aliases:_aliases
                                                     hotkeys:_hotkeys
                                                        tags:_tags
                                              relatedPatches:_relatedPatches
                                               relatedLayers:_relatedLayers
                                         useNewDocumentation:_useNewDocumentation
                               disableGeneratedPreviewImages:_disableGeneratedPreviewImages
                                       previewImagesDarkWash:_previewImagesDarkWash
                                               exampleImages:_exampleImages
                                 disableStylingPreviewImages:_disableStylingPreviewImages
                                            embeddedExamples:_embeddedExamples
                                   availableInComponentsOnly:_availableInComponentsOnly
                                            isDefaultVariant:_isDefaultVariant];
}

- (instancetype)withAbout:(nullable NSString *)about
{
  _about = [about copy];
  return self;
}

- (instancetype)withDetails:(nullable NSString *)details
{
  _details = [details copy];
  return self;
}

- (instancetype)withExampleImagesSemaphore:(nullable NSString *)exampleImagesSemaphore
{
  _exampleImagesSemaphore = [exampleImagesSemaphore copy];
  return self;
}

- (instancetype)withPlatform:(nullable NSString *)platform
{
  _platform = [platform copy];
  return self;
}

- (instancetype)withDeviceType:(nullable NSString *)deviceType
{
  _deviceType = [deviceType copy];
  return self;
}

- (instancetype)withSystem:(nullable NSString *)system
{
  _system = [system copy];
  return self;
}

- (instancetype)withCategory:(nullable NSString *)category
{
  _category = [category copy];
  return self;
}

- (instancetype)withAliases:(nullable NSArray<NSString *> *)aliases
{
  _aliases = [aliases copy];
  return self;
}

- (instancetype)withHotkeys:(nullable NSArray<NSString *> *)hotkeys
{
  _hotkeys = [hotkeys copy];
  return self;
}

- (instancetype)withTags:(nullable NSArray<NSString *> *)tags
{
  _tags = [tags copy];
  return self;
}

- (instancetype)withRelatedPatches:(nullable NSArray<NSString *> *)relatedPatches
{
  _relatedPatches = [relatedPatches copy];
  return self;
}

- (instancetype)withRelatedLayers:(nullable NSArray<NSString *> *)relatedLayers
{
  _relatedLayers = [relatedLayers copy];
  return self;
}

- (instancetype)withUseNewDocumentation:(BOOL)useNewDocumentation
{
  _useNewDocumentation = useNewDocumentation;
  return self;
}

- (instancetype)withDisableGeneratedPreviewImages:(BOOL)disableGeneratedPreviewImages
{
  _disableGeneratedPreviewImages = disableGeneratedPreviewImages;
  return self;
}

- (instancetype)withPreviewImagesDarkWash:(BOOL)previewImagesDarkWash
{
  _previewImagesDarkWash = previewImagesDarkWash;
  return self;
}

- (instancetype)withExampleImages:(nullable NSDictionary<NSString *, NSArray<NSNumber *> *> *)exampleImages
{
  _exampleImages = [exampleImages copy];
  return self;
}

- (instancetype)withDisableStylingPreviewImages:(BOOL)disableStylingPreviewImages
{
  _disableStylingPreviewImages = disableStylingPreviewImages;
  return self;
}

- (instancetype)withEmbeddedExamples:(nullable NSArray<DEPatchEditorDataLibraryInfoExample *> *)embeddedExamples
{
  _embeddedExamples = [embeddedExamples copy];
  return self;
}

- (instancetype)withAvailableInComponentsOnly:(BOOL)availableInComponentsOnly
{
  _availableInComponentsOnly = availableInComponentsOnly;
  return self;
}

- (instancetype)withIsDefaultVariant:(BOOL)isDefaultVariant
{
  _isDefaultVariant = isDefaultVariant;
  return self;
}

@end

NS_ASSUME_NONNULL_END
