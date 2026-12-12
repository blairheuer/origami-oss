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

#import "DEBuiltinInstance+Creation.h"

#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchEditorDataLibraryInfo+Utils.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Utils.h>
#import <diamond/foundation/builtins.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEBuiltinInstance (Creation)

+ (instancetype)publishedInputPatchForPort:(DEPortModel *)model position:(CGPoint)position
{
  return [self publishedPatchForPort:model isInput:YES position:position];
}

+ (instancetype)publishedOutputPatchForPort:(DEPortModel *)model position:(CGPoint)position
{
  return [self publishedPatchForPort:model isInput:NO position:position];
}

+ (instancetype)publishedPatchForPort:(DEPortModel *)model isInput:(BOOL)isInput position:(CGPoint)position
{
  DEPortEditorData *portEditorData = model.editorData;
  if (!portEditorData) {
    portEditorData = [[[DEPortEditorData defaultEditorData] withHidden:YES] withHiddenValue:YES];
  } else {
    portEditorData = [[model.editorData withHidden:YES] withReferenceRemoved];
  }
  DEPortModel *inputPort = [self _portWithPrototype:model
                                               name:nil
                                                tag:DESplitterPortTagInput
                                         editorData:isInput ? portEditorData : [DEPortEditorData defaultEditorData]];
  DEPortModel *outputPort = [self _portWithPrototype:model
                                                name:nil
                                                 tag:DESplitterPortTagResult
                                          editorData:!isInput ? portEditorData : [DEPortEditorData defaultEditorData]];

  return [self _splitterWithInput:inputPort
                           output:outputPort
                        prototype:isInput ? DEPatchPrototypeGroupInput : DEPatchPrototypeGroupOutput
                             name:model.name
                       editorData:[DEPatchEditorData editorDataWithPosition:position]
                       identifier:DEIdentifierCreate()];
}

+ (instancetype)bindingPatchModelBasedOffPort:(DEPortModel *)layerPort
                                   vectorPort:(nullable DEPortModel *)vectorPort
                                 onLayerPatch:(DEPatchInstance *)layerPatch
                                    component:(NSUInteger)component
                                     position:(CGPoint)position
{
  // Rename the title and value port of our binding patch to reflect what's being bound,
  // prepend the category for clarity.
  NSString *inputName = [layerPort proposedNameForBinding:component];

  return [self _createBindingTypeSplitterFrom:layerPort
                                   vectorPort:vectorPort
                                 onLayerPatch:layerPatch
                               isInputBinding:YES
                               usingInputName:inputName
                                     position:position
                                   identifier:DEIdentifierCreate()];
}

+ (instancetype)layerOutputPatchForPort:(DEPortModel *)layerPort
                           onLayerPatch:(DEPatchInstance *)layerPatch
                               position:(CGPoint)position
{
  return [self layerOutputPatchForPort:layerPort
                          onLayerPatch:layerPatch
                        withIdentifier:DEIdentifierCreate()
                              position:position];
}

+ (instancetype)layerOutputPatchForPort:(DEPortModel *)layerPort
                           onLayerPatch:(DEPatchInstance *)layerPatch
                         withIdentifier:(DEIdentifier)identifier
                               position:(CGPoint)position
{
  return [self _createBindingTypeSplitterFrom:layerPort
                                   vectorPort:nil
                                 onLayerPatch:layerPatch
                               isInputBinding:NO
                               usingInputName:layerPort.name
                                     position:position
                                   identifier:identifier];
}

#pragma mark - Helper Methods

+ (instancetype)_createBindingTypeSplitterFrom:(DEPortModel *)layerPort
                                    vectorPort:(nullable DEPortModel *)vectorPort
                                  onLayerPatch:(DEPatchInstance *)layerPatch
                                isInputBinding:(BOOL)isInputBinding
                                usingInputName:(NSString *)inputName
                                      position:(CGPoint)position
                                    identifier:(DEIdentifier)identifier
{
  DEPortModel *inputPort =
    [self _portWithPrototype:vectorPort ?: layerPort
                        name:inputName
                         tag:DESplitterPortTagInput
                  editorData:!isInputBinding ? [DEPortEditorData hidePort] : layerPort.editorData];

  DEPortModel *outputPort =
    [self _portWithPrototype:vectorPort ?: layerPort
                        name:layerPort.name
                         tag:DESplitterPortTagResult
                  editorData:isInputBinding ? [DEPortEditorData hidePort] : layerPort.editorData];

  auto *const editorData = [[[DEPatchEditorData editorDataWithPosition:position] withLayerId:layerPatch.identifier]
    withDeleteWith:[NSSet setWithObject:@(layerPatch.identifier)]];

  return [self _splitterWithInput:inputPort
                           output:outputPort
                        prototype:isInputBinding ? DEPatchPrototypeLayerBinding : DEPatchPrototypeLayerOutput
                             name:isInputBinding ? layerPort.name : layerPatch.name
                       editorData:editorData
                       identifier:identifier];
}

+ (DEPortModel *)_portWithPrototype:(DEPortModel *)prototype
                               name:(nullable NSString *)name
                                tag:(DEIdentifier)tag
                         editorData:(DEPortEditorData *)editorData
{
  name = name ?: @"";
  return [[DEPortModel alloc] initWithName:name
                                identifier:DEIdentifierCreate()
                                       tag:tag
                                  typeInfo:prototype.typeInfo
                              defaultValue:prototype.defaultValue
                                editorData:editorData
                              loopBehavior:prototype.loopBehavior
                             virtualPortID:DEIdentifierInvalid];
}

+ (instancetype)_splitterWithInput:(DEPortModel *)input
                            output:(DEPortModel *)output
                         prototype:(NSString *)prototype
                              name:(NSString *)name
                        editorData:(DEPatchEditorData *)editorData
                        identifier:(DEIdentifier)identifier
{
  return [self modelWithIdentifier:identifier
                           builtin:static_cast<DEIdentifier>(diamond::engine::Builtin::SPLITTER)
                         prototype:prototype
                componentReference:[DComponentReference emptyBecauseNotAComponent]
                              type:DEPatchTypeNormal
                              name:name
                            inputs:@[ input ]
                           outputs:@[ output ]
                        patchGraph:[DEPatchGraph empty]
                    layerHierarchy:nil
                        editorData:editorData
               replaceableBuiltins:nil
                  isPatchEphemeral:NO];
}

@end

NS_ASSUME_NONNULL_END
