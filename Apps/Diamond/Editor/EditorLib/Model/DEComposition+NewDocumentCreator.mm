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

#import "DEComposition+NewDocumentCreator.h"

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Engine/builtins/DeviceInfoPatch.h>
#import <Engine/builtins/getvec.h>
#import <Engine/builtins/layers.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEPatchInstance+Layout.h"

/**
 Helper struct to pass in some configuration parameters which influence how we create a new document
 */
struct DENewDocumentConfiguration {
  // When set to YES we will add default variables for things like device size
  BOOL addDefaultDataVariables = false;

  // The name of the default artboard
  std::string defaultArtboardName = "Artboard 1";

  // The background color of the default artboard
  DEFloatVec4 defaultBackgroundColor = {1.0, 1.0, 1.0, 1.0}; // White
};

using namespace diamond;

@implementation DEComposition (NewDocumentCreator)

+ (DEComponentNewDocumentCreator)newEmptyDocument
{
  DERoot *rootPatch = self.defaultRoot;
  DIdentifierDictionary<DEValue *> *values = [DIdentifierDictionary new];

  // Compile our empty document and allow any other helpers a chance to mutate
  DEComposition *newDocument = [DEComposition compositionWithRoot:rootPatch];

  // Add the default variables
  return {
    .composition = newDocument,
    .values = values,
  };
}

+ (DEComponentNewDocumentCreator)newDefaultDocumentUsingPatchLibrary:(DEPatchLibrary *)patchLibrary
{
  DERoot *rootPatch = self.defaultRoot;
  DIdentifierMutableDictionary<DEValue *> *values = [DIdentifierMutableDictionary new];
  NSMutableArray<DELayer *> *sublayerHierarchies = [NSMutableArray array];

  // Helper Fn to 'push' a new sublayer with an appropriate hierarchy
  const auto addSublayer = [&](DELibraryInstance sub) {
    // Create a new layer hierarchy for this model
    [sublayerHierarchies addObject:[DELayer modelWithIdentifier:sub.instance.identifier
                                                      sublayers:@[]
                                                   maskedLayers:@[]]];

    // Add this as a sublayer to our root
    rootPatch = [rootPatch modelByAddingPatch:sub.instance];
    [values addEntriesFrom:sub.values];
  };

  addSublayer([self colorFillLayerWithConfiguration:{} usingPatchLibrary:patchLibrary]);
  rootPatch = [rootPatch modelByUpdatingLayerHierarchyRoot:[DELayer modelWithIdentifier:DEIdentifierInvalid
                                                                              sublayers:sublayerHierarchies
                                                                           maskedLayers:@[]]];

  // Return the composition and values
  return {.composition = [DEComposition compositionWithRoot:rootPatch], .values = values.immutableCopy};
}

#pragma mark - Patch/Layer Factories

+ (DERoot *)defaultRoot
{
  return [DERoot rootWithIdentifier:DEIdentifierCreate() patchGraph:nil layerHierarchy:nil];
}

+ (DELibraryInstance)colorFillLayerWithConfiguration:(const DENewDocumentConfiguration &)configuration
                                   usingPatchLibrary:(DEPatchLibrary *)patchLibrary
{
  using namespace diamond::engine;

  DELibraryInstance colorFill = [patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeColorFill];

  if (DEIdentifier colorPort = [colorFill.instance inputPortIDForTag:LayerPorts::BackgroundColor]) {
    colorFill.values = [DIdentifierDictionary
      newWithSingleValue:[DEValue valueWithColorSRGBComponents:configuration.defaultBackgroundColor]
           forIdentifier:colorPort];
  }
  return colorFill;
}

@end
