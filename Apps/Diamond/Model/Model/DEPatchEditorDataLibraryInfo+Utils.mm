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

#import "DEPatchEditorDataLibraryInfo+Utils.h"

#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchEditorDataLibraryInfoExample+JSON.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchEditorDataLibraryInfo (Utils)

+ (instancetype)empty
{
  return [[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withUseNewDocumentation:YES] build];
}

+ (nullable DEPatchEditorDataLibraryInfo *)patchEditorLibraryInfoFromDictionaryRepresentation:
  (NSDictionary *)dictionaryRepresentation
{
  if (![dictionaryRepresentation isKindOfClass:[NSDictionary class]]) {
    return [DEPatchEditorDataLibraryInfo empty];
  }

  return [[DEPatchEditorDataLibraryInfo alloc]
                    initWithAbout:DESafelyExtractKeyWithString(dictionaryRepresentation, @"about")
                          details:DESafelyExtractKeyWithString(dictionaryRepresentation, @"details")
           exampleImagesSemaphore:DESafelyExtractKeyWithString(dictionaryRepresentation, @"exampleImagesSemaphore")
                         platform:DESafelyExtractKeyWithString(dictionaryRepresentation, @"platform")
                       deviceType:DESafelyExtractKeyWithString(dictionaryRepresentation, @"deviceType")
                           system:DESafelyExtractKeyWithString(dictionaryRepresentation, @"system")
                         category:DESafelyExtractKeyWithString(dictionaryRepresentation, @"category")
                          aliases:DESafelyExtractKeyWithArrayOfStrings(dictionaryRepresentation, @"aliases")
                          hotkeys:DESafelyExtractKeyWithArrayOfStrings(dictionaryRepresentation, @"hotkeys")
                             tags:DESafelyExtractKeyWithArrayOfStrings(dictionaryRepresentation, @"tags")
                   relatedPatches:DESafelyExtractKeyWithArrayOfStrings(dictionaryRepresentation, @"relatedPatches")
                    relatedLayers:DESafelyExtractKeyWithArrayOfStrings(dictionaryRepresentation, @"relatedLayers")
              useNewDocumentation:DESafelyExtractKeyWithBool(dictionaryRepresentation, @"useNewDocumentation")
    disableGeneratedPreviewImages:DESafelyExtractKeyWithBool(dictionaryRepresentation, @"disableGeneratedPreviewImages")
            previewImagesDarkWash:DESafelyExtractKeyWithBool(dictionaryRepresentation, @"previewImagesDarkWash")
                    exampleImages:[self _safelyExtractDictionaryOfExampleImages:dictionaryRepresentation]
      disableStylingPreviewImages:DESafelyExtractKeyWithBool(dictionaryRepresentation, @"disableStylingPreviewImages")
                 embeddedExamples:[self _safelyExtractArrayOfEmbeddedExamples:dictionaryRepresentation]
        availableInComponentsOnly:DESafelyExtractKeyWithBool(dictionaryRepresentation, @"availableInComponentsOnly")
                 isDefaultVariant:DESafelyExtractKeyWithBool(dictionaryRepresentation, @"isDefaultVariant")];
}

+ (NSDictionary<NSString *, NSArray<NSNumber *> *> *)_safelyExtractDictionaryOfExampleImages:(id)value
{
  NSDictionary *safe_dictionary = DESafeDictionary(value);
  if (safe_dictionary == nil) {
    return nil;
  }
  // Only care about "default" for now
  NSDictionary *exampleImages = DESafeDictionary(safe_dictionary[@"exampleImages"]);
  if (exampleImages == nil) {
    return nil;
  }
  NSArray *defaultExampleImages = DESafeArray(exampleImages[@"default"]);
  if (defaultExampleImages == nil) {
    return nil;
  }
  return [NSDictionary dictionaryWithObject:[defaultExampleImages map:^id(id obj) {
                         return DESafeNumber(obj);
                       }]
                                     forKey:@"default"];
}

+ (NSArray<DEPatchEditorDataLibraryInfoExample *> *)_safelyExtractArrayOfEmbeddedExamples:(id)value
{
  NSDictionary *safe_dictionary = DESafeDictionary(value);
  if (safe_dictionary == nil) {
    return nil;
  }
  NSArray *embeddedExamples = DESafeArray(safe_dictionary[@"embeddedExamples"]);
  if (embeddedExamples == nil) {
    return nil;
  }
  return [embeddedExamples map:^DEPatchEditorDataLibraryInfoExample *(NSDictionary<NSString *, id> *obj) {
    return [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:obj error:nil];
  }];
}

- (NSDictionary *)dictionaryRepresentation
{
  NSMutableDictionary *result = [NSMutableDictionary new];

  if (self.about) {
    result[@"about"] = self.about;
  }

  if (self.details) {
    result[@"details"] = self.details;
  }

  if (self.exampleImagesSemaphore) {
    result[@"exampleImagesSemaphore"] = self.exampleImagesSemaphore;
  }

  if (self.platform) {
    result[@"platform"] = self.platform;
  }

  if (self.system) {
    result[@"system"] = self.system;
  }

  if (self.category) {
    result[@"category"] = self.category;
  }

  if (self.aliases) {
    result[@"aliases"] = self.aliases;
  }

  if (self.hotkeys) {
    result[@"hotkeys"] = self.hotkeys;
  }

  if (self.tags) {
    result[@"tags"] = self.tags;
  }

  if (self.relatedPatches) {
    result[@"relatedPatches"] = self.relatedPatches;
  }

  if (self.relatedLayers) {
    result[@"relatedLayers"] = self.relatedLayers;
  }

  if (self.exampleImages) {
    result[@"exampleImages"] = self.exampleImages;
  }

  if (self.embeddedExamples) {
    result[@"embeddedExamples"] = [self.embeddedExamples map:^NSDictionary *(DEPatchEditorDataLibraryInfoExample *obj) {
      return [obj dictionaryRepresentation];
    }];
  }

  // Booleans - Only set if true as not being found will be assumed to be true.

  if (self.useNewDocumentation) {
    result[@"useNewDocumentation"] = @YES;
  }
  if (self.disableGeneratedPreviewImages) {
    result[@"disableGeneratedPreviewImages"] = @YES;
  }
  if (self.previewImagesDarkWash) {
    result[@"previewImagesDarkWash"] = @YES;
  }
  if (self.disableStylingPreviewImages) {
    result[@"disableStylingPreviewImages"] = @YES;
  }
  if (self.availableInComponentsOnly) {
    result[@"availableInComponentsOnly"] = @YES;
  }
  if (self.isDefaultVariant) {
    result[@"isDefaultVariant"] = @YES;
  }

  return result;
}

@end
