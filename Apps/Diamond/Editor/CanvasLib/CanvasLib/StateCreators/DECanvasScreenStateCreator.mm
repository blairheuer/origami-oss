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

#import "DECanvasScreenStateCreator.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Utils/NSString+DUniqueString.h>

@implementation DECanvasScreenStateCreator

+ (NSString *)layerPrototypeForArtboardWithPlatform:(NSString *)platform
{
  return DEPatchPrototypeScreenForPlatform(platform);
}

+ (nullable DEInsertionModel *)modelByCreatingArtboardForLayer:(DEPatchInstance *)layer
                                             suggestedPosition:(CGPoint)position
                                currentContainerInsertionModel:(DEInsertionModel *)current
                                                  absoluteSize:(CGSize)size
{
  DEPatchEditorData *ed = layer.editorData ?: [DEPatchEditorData editorDataWithPosition:CGPointZero];

  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithIdentifier:DEIdentifierCreate()
                                                                               position:position
                                                                          resizableSize:size];

  DEPatchContainer *currentContainer = current.patch;
  currentContainer = [currentContainer
    modelByReplacingPatch:layer
                withPatch:[layer modelByApplyingEditorData:[ed withCanvasEditorData:canvasEditorData]]];
  current = [current insertionModelWithPatch:currentContainer];
  current = [current insertionModelWithCanvasState:canvasEditorData.identifier];
  return [current insertionModelWithFocus:[DEEditorFocus canvasState:canvasEditorData.identifier
                                                             patchID:layer.identifier]];
}

+ (nullable DPair<DEInsertionModel *, DECanvasEditorData *> *)
  modelByCreatingScreenWithPosition:(CGPoint)suggestedPosition
     currentContainerInsertionModel:(DEInsertionModel *)current
                    currentNameList:(nullable NSArray<NSString *> *)nameList
                       patchLibrary:(DEPatchLibrary *)patchLibrary
                             device:(DEDeviceInfo *)device
                         mainLookup:(nullable id<DEMainLookup>)mainLookup
{
  // Find a screen.
  NSString *prototype = DEPatchPrototypeScreenForPlatform(device.platform);
  DELibraryInstance screenModel = [patchLibrary defaultNewInstanceForPrototype:prototype];
  if (!screenModel.instance) {
    return nil; // No-op
  }

  // Get a name for this new state
  NSString *const prefix = NSLocalizedString(@"Artboard", nil);
  NSString *name = [NSString uniqueNameForPrefix:prefix currentNames:nameList];

  screenModel.instance = [screenModel.instance modelByChangingName:name];

  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithIdentifier:DEIdentifierCreate()
                                                                               position:suggestedPosition
                                                                          resizableSize:CGSizeZero];

  DEPatchEditorData *ed = screenModel.instance.editorData ?: [DEPatchEditorData editorDataWithPosition:CGPointZero];
  screenModel.instance = [screenModel.instance modelByApplyingEditorData:[ed withCanvasEditorData:canvasEditorData]];

  // Insert the screen model with an empty focus, so the artboard is being added at the top level
  current = [current insertInstanceFromLibrary:screenModel focus:nil mainLookup:mainLookup];
  current = [current insertionModelWithFocus:[DEEditorFocus canvasState:canvasEditorData.identifier
                                                                patchID:screenModel.instance.identifier]];
  current = [current insertionModelWithCanvasState:canvasEditorData.identifier];

  return [DPair newWithFirst:current second:canvasEditorData];
}

@end
