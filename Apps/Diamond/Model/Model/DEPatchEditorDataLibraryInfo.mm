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

#import "DEPatchEditorDataLibraryInfo.h"

#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorDataLibraryInfo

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
               isDefaultVariant:(BOOL)isDefaultVariant
{
  self = [super init];
  if (self) {
    _about = [about copy];
    _details = [details copy];
    _exampleImagesSemaphore = [exampleImagesSemaphore copy];
    _platform = [platform copy];
    _deviceType = [deviceType copy];
    _system = [system copy];
    _category = [category copy];
    _aliases = [aliases copy];
    _hotkeys = [hotkeys copy];
    _tags = [tags copy];
    _relatedPatches = [relatedPatches copy];
    _relatedLayers = [relatedLayers copy];
    _useNewDocumentation = useNewDocumentation;
    _disableGeneratedPreviewImages = disableGeneratedPreviewImages;
    _previewImagesDarkWash = previewImagesDarkWash;
    _exampleImages = [exampleImages copy];
    _disableStylingPreviewImages = disableStylingPreviewImages;
    _embeddedExamples = [embeddedExamples copy];
    _availableInComponentsOnly = availableInComponentsOnly;
    _isDefaultVariant = isDefaultVariant;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchEditorDataLibraryInfo class]]) {
    return NO;
  }
  DEPatchEditorDataLibraryInfo *other = object;
  return DEModelObjectsEqual(_about, other->_about) && DEModelObjectsEqual(_details, other->_details) &&
    DEModelObjectsEqual(_exampleImagesSemaphore, other->_exampleImagesSemaphore) &&
    DEModelObjectsEqual(_platform, other->_platform) && DEModelObjectsEqual(_deviceType, other->_deviceType) &&
    DEModelObjectsEqual(_system, other->_system) && DEModelObjectsEqual(_category, other->_category) &&
    DEModelObjectsEqual(_aliases, other->_aliases) && DEModelObjectsEqual(_hotkeys, other->_hotkeys) &&
    DEModelObjectsEqual(_tags, other->_tags) && DEModelObjectsEqual(_relatedPatches, other->_relatedPatches) &&
    DEModelObjectsEqual(_relatedLayers, other->_relatedLayers) && _useNewDocumentation == other->_useNewDocumentation &&
    _disableGeneratedPreviewImages == other->_disableGeneratedPreviewImages &&
    _previewImagesDarkWash == other->_previewImagesDarkWash &&
    DEModelObjectsEqual(_exampleImages, other->_exampleImages) &&
    _disableStylingPreviewImages == other->_disableStylingPreviewImages &&
    DEModelObjectsEqual(_embeddedExamples, other->_embeddedExamples) &&
    _availableInComponentsOnly == other->_availableInComponentsOnly && _isDefaultVariant == other->_isDefaultVariant;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _about.hash);
  hash = DEModelHashCombine(hash, _details.hash);
  hash = DEModelHashCombine(hash, _exampleImagesSemaphore.hash);
  hash = DEModelHashCombine(hash, _platform.hash);
  hash = DEModelHashCombine(hash, _deviceType.hash);
  hash = DEModelHashCombine(hash, _system.hash);
  hash = DEModelHashCombine(hash, _category.hash);
  hash = DEModelHashCombine(hash, _aliases.hash);
  hash = DEModelHashCombine(hash, _hotkeys.hash);
  hash = DEModelHashCombine(hash, _tags.hash);
  hash = DEModelHashCombine(hash, _relatedPatches.hash);
  hash = DEModelHashCombine(hash, _relatedLayers.hash);
  hash = DEModelHashCombine(hash, _useNewDocumentation);
  hash = DEModelHashCombine(hash, _disableGeneratedPreviewImages);
  hash = DEModelHashCombine(hash, _previewImagesDarkWash);
  hash = DEModelHashCombine(hash, _exampleImages.hash);
  hash = DEModelHashCombine(hash, _disableStylingPreviewImages);
  hash = DEModelHashCombine(hash, _embeddedExamples.hash);
  hash = DEModelHashCombine(hash, _availableInComponentsOnly);
  return DEModelHashCombine(hash, _isDefaultVariant);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t about: %@; \n\t details: %@; \n\t exampleImagesSemaphore: %@; \n\t platform: %@; \n\t deviceType: %@; \n\t system: %@; \n\t category: %@; \n\t aliases: %@; \n\t hotkeys: %@; \n\t tags: %@; \n\t relatedPatches: %@; \n\t relatedLayers: %@; \n\t useNewDocumentation: %d; \n\t disableGeneratedPreviewImages: %d; \n\t previewImagesDarkWash: %d; \n\t exampleImages: %@; \n\t disableStylingPreviewImages: %d; \n\t embeddedExamples: %@; \n\t availableInComponentsOnly: %d; \n\t isDefaultVariant: %d; \n",
      [super description],
      _about,
      _details,
      _exampleImagesSemaphore,
      _platform,
      _deviceType,
      _system,
      _category,
      _aliases,
      _hotkeys,
      _tags,
      _relatedPatches,
      _relatedLayers,
      _useNewDocumentation,
      _disableGeneratedPreviewImages,
      _previewImagesDarkWash,
      _exampleImages,
      _disableStylingPreviewImages,
      _embeddedExamples,
      _availableInComponentsOnly,
      _isDefaultVariant];
}

@end

NS_ASSUME_NONNULL_END
