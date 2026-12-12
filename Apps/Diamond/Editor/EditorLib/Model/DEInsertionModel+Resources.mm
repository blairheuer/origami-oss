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

#import "DEInsertionModel+Resources.h"

#import <JavaScriptCore/JavaScriptCore.h>

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchModel+MutationsWithLibrary.h>
#import <Log/DLog.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+JS.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEValue+WireDefs.h>

static NSString *layerPrototypeForResourceInfo(DEResourceInfo *info)
{
  switch (info.type) {
    case DEResourceTypeImage:
      return DEPatchPrototypeImageLayer;
    case DEResourceTypeKeyframes:
      return DEPatchPrototypeKeyframesLayer;
    case DEResourceTypeVideo:
      return DEPatchPrototypeVideoLayer;
    case DEResourceTypeLottieAnimation:
      return DEPatchPrototypeLottieLayer;
    case DEResourceTypeModel3D:
    case DEResourceTypeDataFile:
    case DEResourceTypeScript:
    case DEResourceTypeSound:
    case DEResourceTypeSparkEffect:
    case DEResourceTypeUnknown:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEResourceType, info.type);
  }
}

static NSString *prototypeForResourceInfo(DEResourceInfo *info)
{
  switch (info.type) {
    case DEResourceTypeDataFile:
      return DEPatchPrototypeDataFile;
    case DEResourceTypeImage:
      return DEPatchPrototypeImage;
    case DEResourceTypeKeyframes:
      return DEPatchPrototypeKeyframes;
    case DEResourceTypeScript:
      return DEPatchPrototypeJavascript;
    case DEResourceTypeSound:
      return DEPatchPrototypeSound;
    case DEResourceTypeVideo:
      return DEPatchPrototypeVideo;
    case DEResourceTypeLottieAnimation:
      return DEPatchPrototypeLottieAnimation;
    case DEResourceTypeModel3D:
      return DEPatchPrototypeModel3D;
    case DEResourceTypeSparkEffect:
    case DEResourceTypeUnknown:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEResourceType, info.type);
  }
}

static DELayerPortTag resourcePortTagForResourceInfo(DEResourceInfo *info)
{
  switch (info.type) {
    case DEResourceTypeImage:
      return DELayerPortTag::Image;
    case DEResourceTypeKeyframes:
      return DELayerPortTag::KeyframesFile;
    case DEResourceTypeVideo:
      return DELayerPortTag::Video;
    case DEResourceTypeLottieAnimation:
      return DELayerPortTag::LottieAnimation;
    case DEResourceTypeModel3D:
    case DEResourceTypeDataFile:
    case DEResourceTypeSound:
    case DEResourceTypeScript:
    case DEResourceTypeSparkEffect:
    case DEResourceTypeUnknown:
      return (DELayerPortTag)DEIdentifierInvalid;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEResourceType, info.type);
  }
}

@implementation DEInsertionModel (Resources)

- (DEInsertionModel *)_addLayerWithResourceInfo:(DEResourceInfo *)info
                                          value:(DEValue *)value
                                       position:(CGPoint)position
                                   patchLibrary:(DEPatchLibrary *)library
                                          focus:(DEEditorFocus *)focus
                                    parentLayer:(nullable DELayer *)parentLayer
                                        atIndex:(NSUInteger)index
                                 mutationSource:(DEMutationSource)mutationSource
                                     mainLookup:(id<DEMainLookup>)mainLookup
{
  // Is this a valid resource URL?
  if (!info) {
    return self;
  }

  // Do we have a valid layer prototype for this resource type?
  NSString *prototype = layerPrototypeForResourceInfo(info);
  if (!prototype) {
    return self;
  }

  DELibraryInstance layer = [library defaultNewInstanceForPrototype:prototype];
  DEReportMustFixIfNil(layer.instance, @"Couldn't find a layer patch with prototype %@", prototype);

  layer.instance = [layer.instance modelByChangingName:[info.name stringByDeletingPathExtension]];

  DIdentifierMutableDictionary<DEValue *> *values = [DIdentifierMutableDictionary mutableCopyOf:layer.values];
  DEPortModel *resourceInputPort = [layer.instance findInputPortWithTag:resourcePortTagForResourceInfo(info)];
  values[resourceInputPort.identifier] = value;

  // Set the right size
  DEFloatVec2 layerSize = (DEFloatVec2) {info.size.width / info.scale, info.size.height / info.scale};
  DEPortModel *sizePort = [layer.instance findInputPortWithTag:DELayerPortTag::Size];
  if (sizePort) {
    values[sizePort.identifier] =
      [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make({layerSize.x, layerSize.y})];
    // Default pasted images to have their aspect ratio constrained
    DEPortEditorData *sizePortEditorData = [sizePort.editorData withAspectRatioConstrained:YES];
    sizePort = [sizePort modelByApplyingEditorData:sizePortEditorData];
    layer.instance = [layer.instance modelByUpdatingPort:sizePort];
  }

  // Set the position
  DEPortModel *positionPort = [layer.instance findInputPortWithTag:DELayerPortTag::Position];
  if (positionPort) {
    values[positionPort.identifier] = [DEValue valueWithFloatVec2:{position.x, position.y}];
  }

  layer.values = values.immutableCopy;

  DEInsertionModel *result;
  if (parentLayer) {
    result = [self insertLayerInstanceFromLibrary:layer
                                        asChildOf:parentLayer
                                          atIndex:index
                                   mutationSource:mutationSource
                                       mainLookup:mainLookup];
  } else {
    result = [self insertInstanceFromLibrary:layer focus:focus mutationSource:mutationSource mainLookup:mainLookup];
  }

  result = [result insertionModelWithResources:[result.resources ?: @[] arrayByAddingObject:info]];
  result = [result insertionModelWithFocus:[DEEditorFocus layerPatch:layer.instance.identifier]];

  return result;
}

- (DEInsertionModel *)addLayerWithResourceInfo:(DEResourceInfo *)info
                                         value:(DEValue *)value
                                      position:(CGPoint)position
                                  patchLibrary:(DEPatchLibrary *)library
                                         focus:(DEEditorFocus *)focus
                                mutationSource:(DEMutationSource)mutationSource
                                    mainLookup:(id<DEMainLookup>)mainLookup
{
  return [self _addLayerWithResourceInfo:info
                                   value:value
                                position:position
                            patchLibrary:library
                                   focus:focus
                             parentLayer:nil
                                 atIndex:0
                          mutationSource:mutationSource
                              mainLookup:mainLookup];
}

- (DEInsertionModel *)addLayerWithResourceInfo:(DEResourceInfo *)info
                                         value:(DEValue *)value
                                      position:(CGPoint)position
                                  patchLibrary:(DEPatchLibrary *)library
                                   parentLayer:(DELayer *)parentLayer
                                       atIndex:(NSUInteger)index
                                mutationSource:(DEMutationSource)mutationSource
                                    mainLookup:(id<DEMainLookup>)mainLookup
{
  return [self _addLayerWithResourceInfo:info
                                   value:value
                                position:position
                            patchLibrary:library
                                   focus:self.focus
                             parentLayer:parentLayer
                                 atIndex:index
                          mutationSource:mutationSource
                              mainLookup:mainLookup];
}

- (DEInsertionModel *)addResourceAsConstantPatchWithResourceInfo:(DEResourceInfo *)info
                                                           value:(DEValue *)value
                                                   graphPosition:(CGPoint)graphPosition
                                                    patchLibrary:(DEPatchLibrary *)library
                                                      mainLookup:(id<DEMainLookup>)mainLookup
{
  // Is this a valid resource URL?
  if (!info) {
    return self;
  }

  // Create a patch with the right name
  DELibraryInstance newInstance = [library defaultNewInstanceForPrototype:prototypeForResourceInfo(info)];
  if (!newInstance.instance) {
    return self;
  }

  newInstance.instance = [[newInstance.instance modelByChangingName:[info.name stringByDeletingPathExtension]]
    modelWithPosition:graphPosition];

  DEPortModel *resourceInputPort = newInstance.instance.inputs.firstObject;
  newInstance.values = [newInstance.values copyWithObject:value forIdentifier:resourceInputPort.identifier];

  DEInsertionModel *result = [self insertInstanceFromLibrary:newInstance mainLookup:mainLookup];
  result = [result insertionModelWithResources:[result.resources ?: @[] arrayByAddingObject:info]];
  result = [result insertionModelWithFocus:[DEEditorFocus graphPatch:newInstance.instance.identifier]];
  return result;
}

- (DEInsertionModel *)addResourceAsJavascriptPatchWithResourceInfo:(DEResourceInfo *)info
                                                             value:(DEValue *)value
                                                          position:(CGPoint)position
                                                      patchLibrary:(DEPatchLibrary *)library
                                                        mainLookup:(id<DEMainLookup>)mainLookup
                                                    resourceSource:(DEResourceSource)source
                                                             error:(NSString **)error
{
  // Is this a valid resource URL?
  if (!info) {
    return self;
  }

  // Create a patch with the right name
  NSString *prototype = DEPatchPrototypeJavascript;

  DELibraryInstance newInstance = [library defaultNewInstanceForPrototype:prototype];
  if (!newInstance.instance) {
    return self;
  }

  NSURL *file = [info URLForType:DEResourceInfoURLTypeFile];
  if (!file) {
    return self;
  }

  NSError *urlError;
  NSString *code = [NSString stringWithContentsOfURL:file encoding:NSUTF8StringEncoding error:&urlError];
  if (!code) {
    DLogInfo(@"Could not load the script '%@' : %@", file.lastPathComponent, urlError.localizedDescription);
    return self;
  }

  // Only when the JS File doesn't come from a Template change its name.
  if (source == DEResourceSource::ExternalFile) {
    newInstance.instance = [newInstance.instance modelByChangingName:[info.name stringByDeletingPathExtension]];
  }

  newInstance.instance = [newInstance.instance modelWithPosition:position];

  newInstance.instance = [newInstance.instance modelWithPortsFromScript:code preferredTypeInfo:nil error:error];
  if (!newInstance.instance) {
    return self;
  }

  DEPortModel *resourceInputPort = newInstance.instance.inputs.firstObject;
  newInstance.values = [newInstance.values copyWithObject:value forIdentifier:resourceInputPort.identifier];

  DEInsertionModel *result = [self insertInstanceFromLibrary:newInstance mainLookup:mainLookup];
  result = [[result insertionModelWithResources:[result.resources ?: @[] arrayByAddingObject:info]]
    insertionModelWithFocus:[DEEditorFocus graphPatch:newInstance.instance.identifier]];
  return result;
}

- (DEInsertionModel *)addResourcesAsLoop:(NSArray<DEResourceInfo *> *)resourceInfos
                                  values:(NSArray<DEValue *> *)resourceValues
                                    type:(DEValueType)type
                           graphPosition:(CGPoint)graphPosition
                            patchLibrary:(DEPatchLibrary *)library
                              mainLookup:(id<DEMainLookup>)mainLookup
                                outPatch:(DEPatchModel **)outPatch
{
  DELibraryInstance builder = [library defaultNewInstanceForPrototype:DEPatchPrototypeLoopBuilder];
  DEReportMustFixIfNil(builder.instance, @"Couldn't find the loop builder patch!");

  // Change type and the number of inputs
  builder.instance = [builder.instance modelWithPosition:graphPosition];
  builder.instance = [builder.instance modelByChangingVariantType:type
                                                          subtype:(DEValueSubtype) { }
                                                usingPatchLibrary:library];
  builder.instance = [builder.instance modelByChangingInputPortCountTo:resourceInfos.count];

  if (outPatch) {
    *outPatch = builder.instance;
  }

  // Set the port values
  DIdentifierMutableDictionary<DEValue *> *values = [DIdentifierMutableDictionary mutableCopyOf:builder.values];
  NSArray<DEPortModel *> *portModels = builder.instance.inputs;
  NSUInteger portIdx = 0;
  for (DEValue *value in resourceValues) {
    // Just in case something got out of sync here we don't want to crash
    if (portIdx >= portModels.count) {
      break;
    }

    DEPortModel *model = portModels[portIdx];
    values[model.identifier] = value;

    portIdx++;
  }
  builder.values = values.immutableCopy;

  DEInsertionModel *result = [self insertInstanceFromLibrary:builder mainLookup:mainLookup];
  result = [result insertionModelWithResources:[result.resources ?: @[] arrayByAddingObjectsFromArray:resourceInfos]];
  return result;
}

@end
