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

#import "DEPatchLibraryInfo.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEBuiltin+TypeVariance.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchEditorDataLibraryInfoExample+JSON.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSString+DAdditions.h>

#define DE_PATCH_LIBRARY_INFO_LOG_MISSING 0

@implementation DEPatchLibraryInfo

+ (instancetype)infoForPatch:(id<DEPatchMain>)patch
                    metadata:(NSDictionary<NSString *, id> *)metadata
                  fromSource:(DEPatchLibrarySource *)source
             specialBehavior:(DEPatchLibraryInfoSpecialBehavior)specialBehavior
{
  DEPatchLibraryInfo *info = [[self alloc] init];
  if (!info) {
    return nil;
  }
  info->_source = [source copy];
  info->_specialBehavior = specialBehavior;

  info->_identifier = patch.identifier;
  info->_type = patch.type;
  info->_prototype = patch.prototype;
  info->_componentReference = patch.componentReference;

  if (DEBuiltin *builtin = DESafeCastToClass(patch, DEBuiltin)) {
    info->_variantType = builtin.typeVariant;
    info->_variantSubType = builtin.subtypeVariant;
    info->_isDefaultVariant = patch.editorData.libraryInfo.isDefaultVariant;
  }

  info->_platform = patch.editorData.libraryInfo.platform;
  info->_deviceType = patch.editorData.libraryInfo.deviceType;
  info->_system = patch.editorData.libraryInfo.system;
  info->_isEphemeral = patch.isPatchEphemeral;
  info->_useNewDocumentation = patch.editorData.libraryInfo.useNewDocumentation;

  NSString *metadataName = metadata[@"name"];
  info->_name = (metadataName.length > 0) ? [metadataName copy] : [patch.name copy];

  // In order to allow the website to continue using the longform `desc` field
  // there is the ability for patches.yaml to declare `short-desc` which will
  // become the Origami `about` and then `desc` becomes Origami `details`.
  // Otherwise, `desc` becomes Origami `about` and `details` becomes Origami `details`.
  NSString *metadataDesc = metadata[@"desc"];
  NSString *metadataShortDesc = metadata[@"short-desc"];
  NSString *metadataDetails = metadata[@"details"];
  if (metadataShortDesc.length) {
    info->_about = [metadataShortDesc copy];
    if (metadataDesc.length) {
      info->_details = [metadataDesc copy];
    }
  } else {
    if (metadataDesc.length) {
      info->_about = [metadataDesc copy];
    } else {
      info->_about = patch.editorData.libraryInfo.about;
    }
    if (metadataDetails.length) {
      info->_details = [metadataDetails copy];
    } else {
      info->_details = patch.editorData.libraryInfo.details;
    }
  }

  info->_aliases = patch.editorData.libraryInfo.aliases;
  info->_hotkeys = patch.editorData.libraryInfo.hotkeys;
  info->_tags = patch.editorData.libraryInfo.tags;
  info->_availableInComponentsOnly = patch.editorData.libraryInfo.availableInComponentsOnly;

  NSString *metadataCategory = metadata[@"category"];
  if (metadataCategory.length) {
    info->_category = metadataCategory;
  } else {
    info->_category = patch.editorData.libraryInfo.category;
  }

  NSArray<NSDictionary *> *metadataEmbeddedExamples = DESafeArray(metadata[@"embedded-examples"]);
  if (metadataEmbeddedExamples.count) {
    info->_embeddedExamples = [self _embeddedExamplesFromExamples:metadataEmbeddedExamples];
  } else {
    info->_embeddedExamples = patch.editorData.libraryInfo.embeddedExamples;
  }

  NSArray<NSDictionary<NSString *, id> *> *metadataExampleImagesSemaphore =
    DESafeArray(metadata[@"example-images-semaphore"]);
  if (metadataExampleImagesSemaphore.count) {
    info->_exampleImageProps = [self _exampleImagePropsFromSemaphore:metadataExampleImagesSemaphore];
  } else if (patch.editorData.libraryInfo.exampleImagesSemaphore.length) {
    NSError *error;
    NSData *data = [patch.editorData.libraryInfo.exampleImagesSemaphore dataUsingEncoding:NSUTF8StringEncoding];
    NSArray<NSDictionary<NSString *, id> *> *props = DESafeArray([NSJSONSerialization JSONObjectWithData:data
                                                                                                 options:0
                                                                                                   error:&error]);
    if (props.count) {
      info->_exampleImageProps = [self _exampleImagePropsFromSemaphore:props];
    } else {
      info->_exampleImageProps = [NSDictionary dictionary];
    }
  } else {
    info->_exampleImageProps = [NSDictionary dictionary];
  }

  if (!metadata.count) {
    DEComponentAndValues *componentAndValues;
    if (DEExternalComponent *externalComponent = DESafeCastToClass(patch, DEExternalComponent)) {
      componentAndValues = externalComponent.container;
    } else {
      componentAndValues = DESafeCastToClass(patch, DEComponentAndValues);
    }
    if (componentAndValues) {
      info->_exampleImages = [self _exampleImagesByPlatformForResource:patch.editorData.libraryInfo.exampleImages
                                                             resources:componentAndValues.resources];
    }
    info->_disableGeneratedPreviewImages = patch.editorData.libraryInfo.disableGeneratedPreviewImages;
    info->_previewImagesDarkWash = patch.editorData.libraryInfo.previewImagesDarkWash;
    info->_disablePreviewImagesStyling = patch.editorData.libraryInfo.disableStylingPreviewImages;
  } else {
    info->_exampleImages = [self _exampleImagesByPlatform:metadata[@"example-images"]];
    info->_disableGeneratedPreviewImages =
      info->_exampleImages[@"default"] || DESafeBool(metadata[@"do-not-generate-example-images"]);
    info->_previewImagesDarkWash = DESafeBool(metadata[@"example-images-use-dark-wash"]);
    info->_disablePreviewImagesStyling = DESafeBool(metadata[@"do-not-style-example-images"]);
  }

  // Grabs port keyPath to and uses default.
  NSArray * (^portValues)(NSArray<DEPortModel *> *, NSString *, NSString *) =
    ^NSArray *(NSArray<DEPortModel *> *ports, NSString *keyPath, NSString *defaultValue) {
      return [ports mapObjects:^id(DEPortModel *port, NSUInteger idx, BOOL *stop) {
        NSString *value = [[port valueForKeyPath:keyPath]
          stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        return value.length ? value : defaultValue;
      }];
    };

  NSArray *inputs = [patch.inputs filter:^BOOL(DEPortModel *input) {
    return !input.editorData.hidden;
  }];

  NSArray *outputs = [patch.outputs filter:^BOOL(DEPortModel *output) {
    return !output.editorData.hidden;
  }];

  // Port names
  NSString *inputDefaultPortName = @"Input";
  NSString *outputDefaultPortName = @"Output";
  info->_inputPortNames = portValues(inputs, @"name", inputDefaultPortName);
  info->_outputPortNames = portValues(outputs, @"name", outputDefaultPortName);
  info->_portNames =
    [[info->_inputPortNames arrayByAddingObjectsFromArray:info->_outputPortNames] filter:^BOOL(NSString *name) {
      return name != inputDefaultPortName && name != outputDefaultPortName;
    }];

  // Port categories
  info->_inputPortCategories = portValues(inputs, @"editorData.category", @"");
  info->_outputPortCategories = portValues(outputs, @"editorData.category", @"");

  // Port descriptions
  info->_inputPortDescriptions = [self _portDescriptionsFromPorts:inputs
                                                         metadata:metadata[@"inputs"]
                                                        patchName:info->_name
                                                   patchPrototype:info->_prototype];
  info->_outputPortDescriptions = [self _portDescriptionsFromPorts:outputs
                                                          metadata:metadata[@"outputs"]
                                                         patchName:info->_name
                                                    patchPrototype:info->_prototype];

  // Prefer related from metadata, fall back to patch if none specified.
  NSArray<NSString *> * (^relatedPrototypes)(NSString *, BOOL) =
    ^NSArray<NSString *> *(NSString *metadataKey, BOOL libraryInfoRelatedPatches)
  {
    NSArray *prototypes = nil;
    NSArray *metadataPrototypes = DESafeArray(metadata[metadataKey]);
    if (metadataPrototypes.count) {
      prototypes = metadataPrototypes;
    } else if (libraryInfoRelatedPatches) {
      prototypes = patch.editorData.libraryInfo.relatedPatches;
    } else {
      prototypes = patch.editorData.libraryInfo.relatedLayers;
    }
    return prototypes;
  };
  info->_relatedPatches = relatedPrototypes(@"related-patches", YES);
  info->_relatedLayers = relatedPrototypes(@"related-layers", NO);

  return info;
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

+ (NSArray<DEPatchEditorDataLibraryInfoExample *> *)_embeddedExamplesFromExamples:(NSArray<NSDictionary *> *)examples
{
  NSMutableArray<DEPatchEditorDataLibraryInfoExample *> *results = [NSMutableArray new];
  [examples enumerateObjectsUsingBlock:^(NSDictionary *_Nonnull example, NSUInteger idx, BOOL *_Nonnull stop) {
    DEPatchEditorDataLibraryInfoExample *parsedExample =
      [DEPatchEditorDataLibraryInfoExample valueWithJSONDictionary:example error:nil];
    if (parsedExample != nil) {
      [results addObject:parsedExample];
    }
  }];
  return [results copy];
}

+ (NSDictionary<NSString *, NSString *> *)_exampleImagesByPlatform:(NSDictionary<NSString *, NSString *> *)examples
{
  return examples;
}

+ (NSDictionary<NSString *, NSString *> *)
  _exampleImagesByPlatformForResource:(NSDictionary<NSString *, NSArray<NSNumber *> *> *)examples
                            resources:(DIdentifierDictionary<DEResourceInfo *> *)resources
{
  NSMutableDictionary<NSString *, NSString *> *dict = [NSMutableDictionary dictionary];
  for (NSString *key in examples) {
    NSArray<NSNumber *> *example = examples[key];
    if (example.count) {
      DEResourceInfo *resourceInfo = resources[example.firstObject.deIdentifierValue];
      NSURL *imageUrl = resourceInfo.urlsForType[@(DEResourceInfoURLTypeFile)];
      if (imageUrl.absoluteString != nil) {
        [dict setObject:imageUrl.absoluteString forKey:key];
      } else {
        DEReportWarning(@"Found nil imageUrl for key %@", key);
      }
    }
  }
  return [dict copy];
}

+ (NSDictionary<NSString *, id> *)_exampleImagePropsFromSemaphore:(NSArray<NSDictionary<NSString *, id> *> *)examples
{
  // We currently only support one generated example image per layer.
  // To avoid the need to go back and change our formatting later on if this changes,
  // we accept an array, but we take only the first JSON string out of it and ignore the rest.
  if (!examples.count) {
    return [NSDictionary dictionary];
  }
  NSDictionary<NSString *, id> *safeExample = DESafeDictionary(examples.firstObject);
  if (!safeExample) {
    return [NSDictionary dictionary];
  }
  return DESafeDictionary([safeExample valueForKeyPath:@"component.props"]) ?: [NSDictionary dictionary];
}

+ (NSArray<NSString *> *)_portDescriptionsFromPorts:(NSArray<DEPortModel *> *)ports
                                           metadata:(NSArray<NSDictionary *> *)metadata
                                          patchName:(NSString *)patchName
                                     patchPrototype:(NSString *)patchPrototype
{
#if DE_PATCH_LIBRARY_INFO_LOG_MISSING
  if (metadata.count && ports.count != metadata.count) {
    // <Patch Name>\t<Patch Prototype>\t\t<Error>
    DLogDebug(@"DEPatchLibraryInfo: %@\t%@\t\thas %lu ports but %lu in metadata",
              patchName,
              patchPrototype,
              ports.count,
              (unsigned long)metadata.count);
  }
#endif

  __block NSUInteger metadataIdx = 0;
  NSMutableArray<NSString *> *results = [NSMutableArray new];
  [ports enumerateObjectsUsingBlock:^(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    NSString *about;
    if (metadata.count > metadataIdx) {
      // Grab the metadata at this index and see if it is for this port. If it is, then we
      // will try to use it. If not, then we probably have an extra port on the patch that
      // does not have documentation in metadata, so just ignore it for this port.
      NSDictionary *portMetadata = metadata[metadataIdx];
      NSString *const portMetadataName = [(portMetadata[@"name"] ?: @"") trimmedFirstLine];
      if ([portMetadataName isEqualToString:[(port.name ?: @"") trimmedFirstLine]]
          // Allow empty names for variant ports to still be processed.
          || (port.editorData.isVariant && portMetadataName.length == 0)) {
        metadataIdx++;
      } else {
#if DE_PATCH_LIBRARY_INFO_LOG_MISSING
        // <Patch Name>\t<Patch Prototype>\t<Port Name>\t<Error>
        DLogDebug(@"DEPatchLibraryInfo: %@\t%@\t%@\tmetadata name %@ does not match",
                  patchName,
                  patchPrototype,
                  port.name,
                  portMetadata[@"name"]);
#endif
        portMetadata = nil;
      }

      NSString *metadataDescription = portMetadata[@"desc"];
      if (metadataDescription.length) {
        about = metadataDescription;
      }
    }
    if (!about) {
      about = port.editorData.about;
    }
    if (!about) {
      about = @"";
#if DE_PATCH_LIBRARY_INFO_LOG_MISSING
      // <Patch Name>\t<Patch Prototype>\t\t<Error>
      DLogDebug(@"DEPatchLibraryInfo: %@\t%@\t%@\tno port description", patchName, patchPrototype, port.name);
#endif
    }
    [results addObject:about];
  }];
  return [results copy];
}

- (NSString *)shortcutString
{
  return [_hotkeys.firstObject capitalizedString];
}

- (NSString *)pickerSource
{
  return _system ?: _source.localizedName ?: DEPatchPrototypeLocalComponent(_prototype) ? DEPatchLibraryLocalComponentSourceName : @"Other";
}

- (NSString *)pickerCategory
{
  return _category ?: @"Other";
}

- (BOOL)styleWithOldDocumentation
{
  return _source.type != DEPatchLibrarySourceTypeCore && _about.length > 0 && !_useNewDocumentation;
}

- (BOOL)styleWithNewDocumentation
{
  return !self.styleWithOldDocumentation;
}

- (BOOL)isVirtualLayer
{
  return DEPatchPrototypeIsVirtualSublayer(_prototype);
}

@end
