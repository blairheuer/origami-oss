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

#import <EditorLib/DEComposition+NewDocumentCreator.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchInfoDescriptionParser.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEResourceManager.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <PixelcloudCore/DEPixelcloud.h>
#import <PixelcloudCore/DEPixelcloudProvider.h>
#import <Renderer/DRPreviewClientService.h>
#import <RendererBase/DRImage.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSURL+TempDirectory.h>
#import <diamond/foundation/layer_ports.h>
#import <diamond/utils/hash.h>

@implementation DEPatchInfoDescriptionParserCache {
  NSMutableDictionary<NSURL *, NSNumber *> *_componentImageReadyStates;
}

+ (instancetype)cache
{
  static DEPatchInfoDescriptionParserCache *cache;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cache = [[self alloc] init];
  });
  return cache;
}

- (instancetype)init
{
  if (self = [super init]) {
    _componentImageReadyStates = [NSMutableDictionary dictionary];
  }
  return self;
}

- (void)markAsReady:(NSURL *)url
{
  [self mark:url asReady:YES];
}

- (void)markAsBlank:(NSURL *)url
{
  [self mark:url asReady:NO];
}

- (void)mark:(NSURL *)url asReady:(BOOL)ready
{
  [_componentImageReadyStates setObject:@(ready) forKey:url];
}

- (NSNumber *)nullableIsReady:(NSURL *)url
{
  return [_componentImageReadyStates objectForKey:url];
}

@end

@implementation DEPatchInfoDescriptionParser {
  DRPreviewClientService *_previewService;
}

+ (NSURL *)resourceDirectory
{
  static dispatch_once_t onceToken;
  static NSURL *_resourceDirectory;
  dispatch_once(&onceToken, ^{
    _resourceDirectory = [NSURL randomTempDirWithError:nil];
  });
  return _resourceDirectory;
}

- (void)setDelegate:(id<DEPatchInfoDescriptionParserDelegate>)delegate
{
  _delegate = delegate;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _pixelcloudURLs = [NSMutableDictionary dictionary];
  _previewService = [DRPreviewClientService new];

  return self;
}

#pragma mark Component Description Parsing

// Iterate over scripts and render images of component variants
- (BOOL)renderComponentVariants:(DEPatchLibraryInfo *)patchInfo
                   patchLibrary:(DEPatchLibrary *)patchLibrary
                modelController:(DEModelController *)modelController
                         device:(DEDeviceInfo *)device
{
  if (patchInfo.type == DEPatchTypeNormal) {
    return YES;
  }

  // Parse patch info description to determine which models to make
  NSMutableArray<NSDictionary<NSString *, id> *> *allComponentProps = [NSMutableArray array];
  if ([patchInfo styleWithNewDocumentation]) {
    [allComponentProps addObjectsFromArray:[self findComponentProps:patchInfo.details]];
    if (!patchInfo.disableGeneratedPreviewImages) {
      [allComponentProps addObject:patchInfo.exampleImageProps];
    }
  } else {
    [allComponentProps addObjectsFromArray:[self findComponentProps:patchInfo.about]];
  }

  // Flag to determine whether or not all images have been saved
  BOOL imagesReadyForDisplay = YES;

  for (NSDictionary<NSString *, id> *componentProps : allComponentProps) {
    _DECompositionValuesAndResources result = [self updatedModelWithProps:componentProps
                                                                prototype:patchInfo.prototype
                                                             patchLibrary:patchLibrary
                                                          modelController:modelController];

    if (!result.composition) {
      continue;
    }

    // Generate image path
    NSURL *componentPath = [self imagePathForPatchInfo:patchInfo andProps:componentProps andDevice:device];

    // Check if image already exists (caching check)
    imagesReadyForDisplay = imagesReadyForDisplay && [self generatedImagePathExists:componentPath];
    if (!imagesReadyForDisplay) {
      auto __weak weakSelf = self;

      // Generate image for variant model
      [_previewService previewRootOfComposition:result.composition
                                         values:result.valuesForPorts
                                      resources:result.resources
                                         device:device
                                     completion:^(NSData *_Nullable data) {
                                       if (data.length == 0) {
                                         [[DEPatchInfoDescriptionParserCache cache] markAsBlank:componentPath];
                                       } else {
                                         BOOL saved = [data writeToURL:componentPath atomically:YES];
                                         // Notify delegate to update component
                                         if (saved) {
                                           // Mark as existing
                                           [[DEPatchInfoDescriptionParserCache cache] markAsReady:componentPath];
                                           auto strongSelf = weakSelf;
                                           if (strongSelf) {
                                             [strongSelf->_delegate refreshSelected];
                                           }
                                         }
                                         // If we failed to save the image for some reason, we won't mark the image in the cache
                                         // either as present or blank. We'll leave it unset to try again next time.
                                       }
                                     }];
    }
  }

  return imagesReadyForDisplay;
}

// Parse description to find all component prop scripts
- (NSArray<NSDictionary<NSString *, id> *> *)findComponentProps:(NSString *)about
{
  NSRange searchRange = NSMakeRange(0, about.length);
  NSRange firstRange;
  NSRange secondRange;

  // Required opening format of sempahore
  NSString *const openingScriptSubstring = @"```semaphore";
  NSString *const closingScriptSubstring = @"```";

  NSMutableArray<NSDictionary<NSString *, id> *> *allComponentProps = [NSMutableArray new];

  while (searchRange.location < about.length) {
    searchRange.length = about.length - searchRange.location;
    firstRange = [about rangeOfString:openingScriptSubstring options:NSLiteralSearch range:searchRange];
    if (firstRange.location != NSNotFound) {
      // Find closing instance
      searchRange.location = firstRange.location + firstRange.length;
      searchRange.length = about.length - searchRange.location;

      secondRange = [about rangeOfString:closingScriptSubstring options:NSLiteralSearch range:searchRange];
      if (secondRange.location != NSNotFound) {
        // Extract text between locations
        firstRange.location += firstRange.length;
        NSString *variantScript =
          [about substringWithRange:NSMakeRange(firstRange.location, secondRange.location - firstRange.location)];

        NSError *error;
        NSData *variantData = [variantScript dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary<NSString *, id> *componentProps = [NSJSONSerialization JSONObjectWithData:variantData
                                                                                       options:0
                                                                                         error:&error];

        // If properly formatted, append to array of props
        if (!error) {
          [allComponentProps addObject:componentProps[@"component"][@"props"]];
        }
      }

      searchRange.location = secondRange.location + secondRange.length;
      searchRange.length = about.length - searchRange.location;
    } else {
      // no more substring to find
      break;
    }
  }

  return allComponentProps;
}

struct _DECompositionValuesAndResources {
  DEComposition *composition = nil;
  DIdentifierDictionary<DEValue *> *valuesForPorts = nil;
  NSArray<DEResourceInfo *> *resources = nil;
};

- (_DECompositionValuesAndResources)updatedModelWithProps:(NSDictionary<NSString *, id> *)componentProps
                                                prototype:(NSString *)prototype
                                             patchLibrary:(DEPatchLibrary *)patchLibrary
                                          modelController:(DEModelController *)modelController
{
  // We are gonna create a composition where the root contains a single instace of the given component
  // with the given props.
  DEComponentNewDocumentCreator newDocument = [DEComposition newEmptyDocument];
  DEComposition *composition = newDocument.composition;
  DIdentifierMutableDictionary<DEValue *> *propValues = [DIdentifierMutableDictionary mutableCopyOf:newDocument.values];

  DEPatchLibraryMain *libraryMain = [patchLibrary defaultMainForPrototype:prototype];
  DELibraryInstance instance;
  NSArray<DEResourceInfo *> *resources;
  if (libraryMain) {
    instance = [libraryMain newUniqueInstance];

    // if the component is an external component
    // we just need to make sure that its main is in composition.legacyExternalComponents
    DEExternalComponent *externalComponent = libraryMain.externalComponent;
    if (externalComponent) {
      composition =
        [composition compositionWithLegacyExternalComponents:@{externalComponent.prototype : externalComponent}];
      resources = [externalComponent resourcesIncludingDependencies];
    }
  } else {
    DEComponentAndValues *_Nullable documentComponent =
      [modelController documentComponentAndValuesForPrototype:prototype];
    if (documentComponent) {
      DEPatchLibraryMain *main = [[DEPatchLibraryMain alloc] initWithDocumentComponent:documentComponent];
      instance = [main newUniqueInstance];

      // if we are previewing an instance of a document component of opened composition
      // we add all the document components and their static values to the fake composition
      // in case the document we are previewing uses other document components.
      composition =
        [composition compositionWithLegacyDocumentComponents:modelController.composition.legacyDocumentComponents];
      [propValues addEntriesFrom:modelController.portValuesManager.staticPortValues];

      // we also add all the legacyExternalComponents for the same reason.
      composition =
        [composition compositionWithLegacyExternalComponents:modelController.composition.legacyExternalComponents];

      resources = [documentComponent.resources allValues];
    }
  }

  if (!instance.instance) {
    return {};
  }

  DERoot *root = composition.root;
  root = [root modelByAddingPatch:instance.instance];
  DELayer *layer = [[DELayer alloc] initWithIdentifier:instance.instance.identifier sublayers:@[] maskedLayers:@[]];
  root = [root modelByUpdatingLayerHierarchy:[[DELayerHierarchy alloc] initWithTopLayers:@[ layer ]]];
  composition = [composition compositionWithRoot:root];

  NSMutableDictionary<DEPortModel *, id> *inputPortModels = [NSMutableDictionary dictionary];
  NSDictionary<NSString *, id> *names = DESafeDictionary(componentProps[@"names"]);
  for (NSString *name in names) {
    DEPortModel *inputPortModel = [instance.instance findInputPortWithName:name];
    if (inputPortModel) {
      [inputPortModels setObject:names[name] forKey:inputPortModel];
    }
  }
  NSDictionary<NSString *, id> *tags = DESafeDictionary(componentProps[@"tags"]);
  for (NSString *tag in tags) {
    auto map = diamond::engine::layerPortUniqueNamesMap().right;
    if (auto it = map.find(diamond::fromNSString(tag)); it != map.end()) {
      DEPortModel *inputPortModel = [instance.instance findInputPortWithTag:it->second];
      if (inputPortModel) {
        [inputPortModels setObject:tags[tag] forKey:inputPortModel];
      }
    }
  }
  NSDictionary<NSString *, id> *categories = DESafeDictionary(componentProps[@"categories"]);
  for (NSString *category in categories) {
    NSDictionary<NSString *, id> *namesByCategory = DESafeDictionary(categories[category]);
    for (NSString *name in namesByCategory) {
      DEPortModel *inputPortModel = [instance.instance findInputPortWithName:name category:category];
      if (inputPortModel) {
        [inputPortModels setObject:namesByCategory[name] forKey:inputPortModel];
      }
    }
  }

  for (DEPortModel *inputPortModel in inputPortModels) {
    id componentProp = inputPortModels[inputPortModel];
    DEIdentifier portId = inputPortModel.identifier;

    DEValue *propValue;
    // Set the appropriate value depending on the value type
    switch (inputPortModel.typeInfo.type) {
      case DEValueType::BOOLEAN: {
        NSString *propValueNumber = DESafeString(componentProp);
        if (propValueNumber != nil) {
          BOOL propBoolValue = ([propValueNumber integerValue] == 1) ? YES : NO;
          propValue = [DEValue valueWithBool:propBoolValue];
        }
        break;
      }
      case DEValueType::STRING: {
        NSString *propValueString = DESafeString(componentProp);
        if (propValueString != nil) {
          propValue = [DEValue valueWithString:propValueString];
        }
        break;
      }
      case DEValueType::INTEGER: {
        if (inputPortModel.typeInfo.subtype.integerSubtype == DEValueSubtypeInteger::Enum) {
          NSString *propValueString = DESafeString(componentProp);
          if (propValueString != nil) {
            NSUInteger enumIndex = [inputPortModel.editorData.enumOptions indexOfObject:propValueString];
            if (enumIndex != NSNotFound) {
              propValue = [DEValue valueWithInteger:enumIndex];
            }
          }
        } else {
          NSString *propValueNumber = DESafeString(componentProp);
          if (propValueNumber != nil) {
            propValue = [DEValue valueWithInteger:[propValueNumber integerValue]];
          }
        }
        break;
      }
      case DEValueType::FLOAT: {
        NSString *propValueNumber = DESafeString(componentProp);
        if (propValueNumber != nil) {
          propValue = [DEValue valueWithFloat:[propValueNumber floatValue]];
        }
        break;
      }
      case DEValueType::VEC2: {
        NSString *x = DESafelyExtractKeyWithString(componentProp, @"x");
        NSString *y = DESafelyExtractKeyWithString(componentProp, @"y");
        if (x != nil && y != nil) {
          propValue = [DEValue valueWithFloatVec2:{.x = [x floatValue], .y = [y floatValue]}];
        }
        break;
      }
      case DEValueType::VEC3: {
        NSString *x = DESafelyExtractKeyWithString(componentProp, @"x");
        NSString *y = DESafelyExtractKeyWithString(componentProp, @"y");
        NSString *z = DESafelyExtractKeyWithString(componentProp, @"z");
        if (x != nil && y != nil && z != nil) {
          propValue = [DEValue valueWithFloatVec3:{.x = [x floatValue], .y = [y floatValue], .z = [z floatValue]}];
        }
        break;
      }
      case DEValueType::VEC4: {
        NSString *x = DESafelyExtractKeyWithString(componentProp, @"x");
        NSString *y = DESafelyExtractKeyWithString(componentProp, @"y");
        NSString *z = DESafelyExtractKeyWithString(componentProp, @"z");
        NSString *w = DESafelyExtractKeyWithString(componentProp, @"w");
        if (x != nil && y != nil && z != nil && w != nil) {
          propValue = [DEValue
            valueWithFloatVec4:{.x = [x floatValue], .y = [y floatValue], .z = [z floatValue], .w = [w floatValue]}];
        }
        break;
      }
      case diamond::engine::Type::IMAGE:
      case diamond::engine::Type::VIDEO:
      case diamond::engine::Type::SOUND:
      case diamond::engine::Type::PATH:
      case diamond::engine::Type::UNSTRUCTURED:
      case diamond::engine::Type::DATAFILE:
      case diamond::engine::Type::SCRIPT:
      case diamond::engine::Type::DIMENSION:
      case diamond::engine::Type::DIMENSION_VEC2:
      case diamond::engine::Type::TEXT_ATTRIBUTES:
      case diamond::engine::Type::SPACING:
      case diamond::engine::Type::SPACING_VEC2:
      case diamond::engine::Type::KEYFRAMES:
      case diamond::engine::Type::PHOTO_LIBRARY_ASSET:
      case diamond::engine::Type::PATCH_INDEX_PATH:
      case diamond::engine::Type::SPARK_EFFECT:
      case diamond::engine::Type::LAYER_EFFECTS:
      case diamond::engine::Type::LOTTIE_ANIMATION:
      case diamond::engine::Type::RAW_DATA:
      case diamond::engine::Type::MODEL_3D:
      case diamond::engine::Type::COLOR:
      default: {
        break;
      }
    }

    propValues[portId] = propValue;
  }
  [propValues addEntriesFrom:instance.values];

  return {.composition = composition, .valuesForPorts = propValues.immutableCopy, .resources = resources};
}

- (NSURL *)imagePathForPatchInfo:(DEPatchLibraryInfo *)patchInfo
                        andProps:(NSDictionary<NSString *, id> *)componentProps
                       andDevice:(DEDeviceInfo *)device
{
  size_t combinedHash = 0;
  diamond::hash_combine(combinedHash, [componentProps.description hash]);
  diamond::hash_combine(combinedHash, [componentProps.description hash]);
  diamond::hash_combine(combinedHash, [patchInfo.source hash]);
  diamond::hash_combine(combinedHash, [patchInfo.category hash]);
  diamond::hash_combine(combinedHash, [patchInfo.name hash]);
  diamond::hash_combine(combinedHash, [patchInfo.prototype hash]);
  diamond::hash_combine(combinedHash, [device.key hash]);
  NSString *componentPathName = [NSString stringWithFormat:@"%lu.png", (unsigned long)combinedHash];
  return [[[self class] resourceDirectory] URLByAppendingPathComponent:componentPathName];
}

- (BOOL)generatedImagePathExists:(NSURL *)url
{
  NSNumber *isSetAndReady = [[DEPatchInfoDescriptionParserCache cache] nullableIsReady:url];
  BOOL isReady;
  if (isSetAndReady == nil) {
    isReady = [self _generatedImagePathExists:url];
  } else {
    isReady = [isSetAndReady boolValue];
  }
  return isReady;
}

- (BOOL)_generatedImagePathExists:(NSURL *)url
{
  BOOL isReady = [url checkResourceIsReachableAndReturnError:nil];
  [[DEPatchInfoDescriptionParserCache cache] mark:url asReady:isReady];
  return isReady;
}

#pragma mark Pixelcloud

- (NSArray<NSString *> *)findPixelcloudCodes:(NSString *)about
{
  NSRange searchRange = NSMakeRange(0, about.length);
  NSRange firstRange;
  NSRange secondRange;

  // Required opening format of sempahore
  NSString *const openingScriptSubstring = @"px(";
  NSString *const closingScriptSubstring = @")";

  NSMutableArray<NSString *> *allPixelcloudCodes = [NSMutableArray new];

  while (searchRange.location < about.length) {
    searchRange.length = about.length - searchRange.location;
    firstRange = [about rangeOfString:openingScriptSubstring options:NSLiteralSearch range:searchRange];
    if (firstRange.location != NSNotFound) {
      // Find closing instance
      searchRange.location = firstRange.location + firstRange.length;
      searchRange.length = about.length - searchRange.location;

      secondRange = [about rangeOfString:closingScriptSubstring options:NSLiteralSearch range:searchRange];
      if (secondRange.location != NSNotFound) {
        // Extract text between locations
        firstRange.location += firstRange.length;

        NSString *pixelcloudLink =
          [about substringWithRange:NSMakeRange(firstRange.location, secondRange.location - firstRange.location)];
        NSString *shortcode = [pixelcloudLink substringFromIndex:pixelcloudLink.length - 4];

        // Add shortcode to growing list of existing codes
        [allPixelcloudCodes addObject:shortcode];
      }

      searchRange.location = secondRange.location + secondRange.length;
      searchRange.length = about.length - searchRange.location;
    } else {
      // no more substring to find
      break;
    }
  }

  return allPixelcloudCodes;
}

- (BOOL)renderPixelcloudPosts:(DEPatchLibraryInfo *)patchInfo
{
  id<DEPixelcloudProvider> const provider = DEPixelcloud.provider;
  if (!provider) {
    // Without Pixelcloud no media will load, so there is nothing to wait for.
    return YES;
  }

  // Parse patch about here to determine which models to make
  NSArray<NSString *> *allPixelcloudCodes;
  if ([patchInfo styleWithNewDocumentation]) {
    allPixelcloudCodes = [self findPixelcloudCodes:patchInfo.details];
  } else {
    allPixelcloudCodes = [self findPixelcloudCodes:patchInfo.about];
  }

  BOOL pixelcloudPostsReadyForDisplay = YES;

  for (NSString *shortcode : allPixelcloudCodes) {
    pixelcloudPostsReadyForDisplay =
      pixelcloudPostsReadyForDisplay && [[_pixelcloudURLs allKeys] containsObject:shortcode];

    if (!pixelcloudPostsReadyForDisplay) {
      auto __weak weakSelf = self;
      [provider mediaURLsForShortCode:shortcode
                              handler:^(NSString *mediaURL) {
                                [weakSelf _didFetchPixelcloudURL:mediaURL forShortCode:shortcode];
                              }];
    }
  }

  return pixelcloudPostsReadyForDisplay;
}

- (void)_didFetchPixelcloudURL:(NSString *)pixelcloudURL forShortCode:(NSString *)shortcode
{
  _pixelcloudURLs[shortcode] = pixelcloudURL;

  // Notify delegate to update component
  auto __weak weakSelf = self;
  dispatch_sync(dispatch_get_main_queue(), ^{
    [weakSelf.delegate refreshSelected];
  });
}

#pragma mark HTML Parsing

- (NSString *)findAndReplaceVariantScripts:(NSString *)descriptionHTML
                                 patchInfo:(DEPatchLibraryInfo *)patchInfo
                                deviceInfo:(DEDeviceInfo *)device
{
  if (patchInfo.type == DEPatchTypeNormal) {
    return descriptionHTML;
  }

  NSRange searchRange = NSMakeRange(0, descriptionHTML.length);
  NSRange firstRange;
  NSRange secondRange;

  // Required opening format of sempahore in HTML
  NSString *const scriptOpeningSubstring = @"<p><code>semaphore";
  NSString *const scriptClosingSubstring = @"</code></p>";

  while (searchRange.location < descriptionHTML.length) {
    searchRange.length = descriptionHTML.length - searchRange.location;
    firstRange = [descriptionHTML rangeOfString:scriptOpeningSubstring options:NSLiteralSearch range:searchRange];
    if (firstRange.location != NSNotFound) {
      // Starting point to replace from if following text is a script
      NSUInteger replacementLocation = firstRange.location;

      // Update search range to account for opening substring
      searchRange.location = firstRange.location + firstRange.length;
      searchRange.length = descriptionHTML.length - searchRange.location;

      secondRange = [descriptionHTML rangeOfString:scriptClosingSubstring options:NSLiteralSearch range:searchRange];
      if (secondRange.location != NSNotFound) {
        // Length of text to replace
        NSUInteger replacementLength = secondRange.location + secondRange.length - firstRange.location;
        firstRange.location += firstRange.length;

        // Extract script between starting and ending locations
        NSString *variantScript = [descriptionHTML
          substringWithRange:NSMakeRange(firstRange.location, secondRange.location - firstRange.location)];

        NSError *error;
        NSData *variantData = [variantScript dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary<NSString *, id> *variantProps = [NSJSONSerialization JSONObjectWithData:variantData
                                                                                     options:0
                                                                                       error:&error];

        if (!error) {
          NSDictionary<NSString *, id> *props = variantProps[@"component"][@"props"];
          NSString *variantPath = [[self imagePathForPatchInfo:patchInfo andProps:props
                                                     andDevice:device] absoluteString];
          NSString *variantHTML = variantPath
            ? [NSString
                stringWithFormat:@R"(<div><img class="layer-example-image inline" src="%@"/></div>)", variantPath]
            : @"";

          // Replace existing script with variant image HTML
          descriptionHTML =
            [descriptionHTML stringByReplacingCharactersInRange:NSMakeRange(replacementLocation, replacementLength)
                                                     withString:variantHTML];

          // Update search range to account for replacement
          searchRange.location = replacementLocation + variantHTML.length;
          searchRange.length = descriptionHTML.length - searchRange.location;
        } else {
          // TODO: Add error handling logic
          searchRange.location = secondRange.location + secondRange.length;
          searchRange.length = descriptionHTML.length - searchRange.location;
        }
      } else {
        // TODO: Add error handling logic
        // No other instances of substring
        break;
      }
    } else {
      // No other instances of substring
      break;
    }
  }

  return descriptionHTML;
}

// Parse through HTML content
- (NSString *)findAndReplacePixelcloudLinks:(NSString *)descriptionHTML
{
  NSRange searchRange = NSMakeRange(0, descriptionHTML.length);
  NSRange firstRange;
  NSRange secondRange;

  // Required opening format of sempahore
  NSString *const openingScriptSubstring = @"px(";
  NSString *const closingScriptSubstring = @")";

  while (searchRange.location < descriptionHTML.length) {
    searchRange.length = descriptionHTML.length - searchRange.location;
    firstRange = [descriptionHTML rangeOfString:openingScriptSubstring options:NSLiteralSearch range:searchRange];
    if (firstRange.location != NSNotFound) {
      NSUInteger replacementLocation = firstRange.location;

      // Find closing instance
      searchRange.location = firstRange.location + firstRange.length;
      searchRange.length = descriptionHTML.length - searchRange.location;

      secondRange = [descriptionHTML rangeOfString:closingScriptSubstring options:NSLiteralSearch range:searchRange];
      if (secondRange.location != NSNotFound) {
        // Extract text between locations
        NSUInteger replacementLength = secondRange.location + secondRange.length - firstRange.location;
        firstRange.location += firstRange.length;

        NSString *pixelcloudLink = [descriptionHTML
          substringWithRange:NSMakeRange(firstRange.location, secondRange.location - firstRange.location)];
        NSString *shortcode = [pixelcloudLink substringFromIndex:pixelcloudLink.length - 4];

        // Retrieve existing URL if it exists
        NSString *pixelcloudURL = _pixelcloudURLs[shortcode];

        NSString *pixelcloudHTML = pixelcloudURL
          ? [NSString stringWithFormat:@R"(<div><img src="%@" style="max-width: 100%%"/></div>)", pixelcloudURL]
          : @"";
        descriptionHTML =
          [descriptionHTML stringByReplacingCharactersInRange:NSMakeRange(replacementLocation, replacementLength)
                                                   withString:pixelcloudHTML];
      }

      searchRange.location = secondRange.location + secondRange.length;
      searchRange.length = descriptionHTML.length - searchRange.location;
    } else {
      // no more substring to find
      break;
    }
  }

  return descriptionHTML;
}

- (NSString *)findAndReplaceInternalDocumentationLinks:(NSString *)descriptionHTML
{
  NSRange searchRange = NSMakeRange(0, descriptionHTML.length);
  NSRange firstRange;
  NSRange secondRange;

  // Required opening format of sempahore
  NSString *const openingScriptSubstring = @"href=\"";
  NSString *const closingScriptSubstring = @"\"";

  while (searchRange.location < descriptionHTML.length) {
    searchRange.length = descriptionHTML.length - searchRange.location;
    firstRange = [descriptionHTML rangeOfString:openingScriptSubstring options:NSLiteralSearch range:searchRange];
    if (firstRange.location != NSNotFound) {
      NSUInteger replacementLocation = firstRange.location;

      // Find closing instance
      searchRange.location = firstRange.location + firstRange.length;
      searchRange.length = descriptionHTML.length - searchRange.location;

      secondRange = [descriptionHTML rangeOfString:closingScriptSubstring options:NSLiteralSearch range:searchRange];
      if (secondRange.location != NSNotFound) {
        // Extract text between locations
        NSUInteger replacementLength = secondRange.location + secondRange.length - firstRange.location;
        firstRange.location += firstRange.length;

        NSString *href = [descriptionHTML
          substringWithRange:NSMakeRange(firstRange.location, secondRange.location - firstRange.location)];
        NSURLComponents *urlComponents = [NSURLComponents componentsWithString:href];

        if (urlComponents.host == nil) {
          NSURL *absoluteHref = [[[NSURL URLWithString:@"https://origami.design/documentation/patches/"]
            URLByAppendingPathComponent:href] standardizedURL];
          NSString *hrefStr = [NSString stringWithFormat:@"href=\"%@\"", [absoluteHref absoluteString]];
          descriptionHTML =
            [descriptionHTML stringByReplacingCharactersInRange:NSMakeRange(replacementLocation, replacementLength)
                                                     withString:hrefStr];
        }
      }

      searchRange.location = secondRange.location + secondRange.length;
      searchRange.length = descriptionHTML.length - searchRange.location;
    } else {
      // no more substring to find
      break;
    }
  }

  return descriptionHTML;
}

@end
