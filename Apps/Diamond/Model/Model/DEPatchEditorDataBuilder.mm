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

#import "DEPatchEditorDataBuilder.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataJavascriptPrompt.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataShaderPrompt.h>
#import <Model/DERasterizedInfo.h>
#import <Model/DESelectedDevice.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorDataBuilder {
  DEPatchPosition _position;
  BOOL _hidden;
  NSSet<NSNumber *> *_Nullable _deleteWith;
  DEIdentifier _layerId;
  NSInteger _inputCountMin;
  NSInteger _inputCountMax;
  NSInteger _outputCountMin;
  NSInteger _outputCountMax;
  NSString *_Nullable _unlinkedPrototype;
  NSArray<DComponentReference *> *_Nullable _unlinkedComponentReferences;
  DEPatchEditorDataLibraryInfo *_Nullable _libraryInfo;
  NSSet<NSNumber *> *_Nullable _expandedLayerGroups;
  NSSet<NSString *> *_Nullable _expandedDataSections;
  NSSet<NSNumber *> *_Nullable _lockedLayers;
  NSOrderedSet<NSString *> *_Nullable _documentComponentOrdering;
  DESelectedDevice *_Nullable _selectedDevice;
  NSString *_Nullable _selectedDeviceColor;
  NSUInteger _javascriptAPIVersion;
  NSString *_Nullable _javascriptExpression;
  DEPatchEditorDataJavascriptPrompt *_Nullable _javascriptPrompt;
  DEPatchEditorDataShaderPrompt *_Nullable _shaderPrompt;
  NSString *_Nullable _componentId;
  DEPatchEditorDataVariableScope _variableScope;
  DECanvasEditorData *_Nullable _canvasEditorData;
  DERasterizedInfo *_Nullable _rasterizedHierarchy;
  BOOL _needsAutoLayout;
  JSONObj *_Nullable _scriptingMetadata;
  BOOL _isGenerated;
  NSString *_Nullable _generationSource;
  NSString *_Nullable _generationIdentifier;
  NSInteger _fixedInputCount;
}

+ (instancetype)patchEditorData
{
  return [self new];
}

+ (instancetype)patchEditorDataFromExistingPatchEditorData:(DEPatchEditorData *)existingPatchEditorData
{
  DEReportMustFixIfNil(existingPatchEditorData, @"Expected `existingPatchEditorData` to be non-nil");
  DEPatchEditorDataBuilder *builder = [self new];
  builder->_position = existingPatchEditorData.position;
  builder->_hidden = existingPatchEditorData.hidden;
  builder->_deleteWith = [existingPatchEditorData.deleteWith copy];
  builder->_layerId = existingPatchEditorData.layerId;
  builder->_inputCountMin = existingPatchEditorData.inputCountMin;
  builder->_inputCountMax = existingPatchEditorData.inputCountMax;
  builder->_outputCountMin = existingPatchEditorData.outputCountMin;
  builder->_outputCountMax = existingPatchEditorData.outputCountMax;
  builder->_unlinkedPrototype = [existingPatchEditorData.unlinkedPrototype copy];
  builder->_unlinkedComponentReferences = [existingPatchEditorData.unlinkedComponentReferences copy];
  builder->_libraryInfo = [existingPatchEditorData.libraryInfo copy];
  builder->_expandedLayerGroups = [existingPatchEditorData.expandedLayerGroups copy];
  builder->_expandedDataSections = [existingPatchEditorData.expandedDataSections copy];
  builder->_lockedLayers = [existingPatchEditorData.lockedLayers copy];
  builder->_documentComponentOrdering = [existingPatchEditorData.documentComponentOrdering copy];
  builder->_selectedDevice = [existingPatchEditorData.selectedDevice copy];
  builder->_selectedDeviceColor = [existingPatchEditorData.selectedDeviceColor copy];
  builder->_javascriptAPIVersion = existingPatchEditorData.javascriptAPIVersion;
  builder->_javascriptExpression = [existingPatchEditorData.javascriptExpression copy];
  builder->_javascriptPrompt = [existingPatchEditorData.javascriptPrompt copy];
  builder->_shaderPrompt = [existingPatchEditorData.shaderPrompt copy];
  builder->_componentId = [existingPatchEditorData.componentId copy];
  builder->_variableScope = existingPatchEditorData.variableScope;
  builder->_canvasEditorData = [existingPatchEditorData.canvasEditorData copy];
  builder->_rasterizedHierarchy = [existingPatchEditorData.rasterizedHierarchy copy];
  builder->_needsAutoLayout = existingPatchEditorData.needsAutoLayout;
  builder->_scriptingMetadata = [existingPatchEditorData.scriptingMetadata copy];
  builder->_isGenerated = existingPatchEditorData.isGenerated;
  builder->_generationSource = [existingPatchEditorData.generationSource copy];
  builder->_generationIdentifier = [existingPatchEditorData.generationIdentifier copy];
  builder->_fixedInputCount = existingPatchEditorData.fixedInputCount;
  return builder;
}

- (DEPatchEditorData *)build
{
  return [[DEPatchEditorData alloc] initWithPosition:_position
                                              hidden:_hidden
                                          deleteWith:_deleteWith
                                             layerId:_layerId
                                       inputCountMin:_inputCountMin
                                       inputCountMax:_inputCountMax
                                      outputCountMin:_outputCountMin
                                      outputCountMax:_outputCountMax
                                   unlinkedPrototype:_unlinkedPrototype
                         unlinkedComponentReferences:_unlinkedComponentReferences
                                         libraryInfo:_libraryInfo
                                 expandedLayerGroups:_expandedLayerGroups
                                expandedDataSections:_expandedDataSections
                                        lockedLayers:_lockedLayers
                           documentComponentOrdering:_documentComponentOrdering
                                      selectedDevice:_selectedDevice
                                 selectedDeviceColor:_selectedDeviceColor
                                javascriptAPIVersion:_javascriptAPIVersion
                                javascriptExpression:_javascriptExpression
                                    javascriptPrompt:_javascriptPrompt
                                        shaderPrompt:_shaderPrompt
                                         componentId:_componentId
                                       variableScope:_variableScope
                                    canvasEditorData:_canvasEditorData
                                 rasterizedHierarchy:_rasterizedHierarchy
                                     needsAutoLayout:_needsAutoLayout
                                   scriptingMetadata:_scriptingMetadata
                                         isGenerated:_isGenerated
                                    generationSource:_generationSource
                                generationIdentifier:_generationIdentifier
                                     fixedInputCount:_fixedInputCount];
}

- (instancetype)withPosition:(DEPatchPosition)position
{
  _position = position;
  return self;
}

- (instancetype)withHidden:(BOOL)hidden
{
  _hidden = hidden;
  return self;
}

- (instancetype)withDeleteWith:(nullable NSSet<NSNumber *> *)deleteWith
{
  _deleteWith = [deleteWith copy];
  return self;
}

- (instancetype)withLayerId:(DEIdentifier)layerId
{
  _layerId = layerId;
  return self;
}

- (instancetype)withInputCountMin:(NSInteger)inputCountMin
{
  _inputCountMin = inputCountMin;
  return self;
}

- (instancetype)withInputCountMax:(NSInteger)inputCountMax
{
  _inputCountMax = inputCountMax;
  return self;
}

- (instancetype)withOutputCountMin:(NSInteger)outputCountMin
{
  _outputCountMin = outputCountMin;
  return self;
}

- (instancetype)withOutputCountMax:(NSInteger)outputCountMax
{
  _outputCountMax = outputCountMax;
  return self;
}

- (instancetype)withUnlinkedPrototype:(nullable NSString *)unlinkedPrototype
{
  _unlinkedPrototype = [unlinkedPrototype copy];
  return self;
}

- (instancetype)withUnlinkedComponentReferences:(nullable NSArray<DComponentReference *> *)unlinkedComponentReferences
{
  _unlinkedComponentReferences = [unlinkedComponentReferences copy];
  return self;
}

- (instancetype)withLibraryInfo:(nullable DEPatchEditorDataLibraryInfo *)libraryInfo
{
  _libraryInfo = [libraryInfo copy];
  return self;
}

- (instancetype)withExpandedLayerGroups:(nullable NSSet<NSNumber *> *)expandedLayerGroups
{
  _expandedLayerGroups = [expandedLayerGroups copy];
  return self;
}

- (instancetype)withExpandedDataSections:(nullable NSSet<NSString *> *)expandedDataSections
{
  _expandedDataSections = [expandedDataSections copy];
  return self;
}

- (instancetype)withLockedLayers:(nullable NSSet<NSNumber *> *)lockedLayers
{
  _lockedLayers = [lockedLayers copy];
  return self;
}

- (instancetype)withDocumentComponentOrdering:(nullable NSOrderedSet<NSString *> *)documentComponentOrdering
{
  _documentComponentOrdering = [documentComponentOrdering copy];
  return self;
}

- (instancetype)withSelectedDevice:(nullable DESelectedDevice *)selectedDevice
{
  _selectedDevice = [selectedDevice copy];
  return self;
}

- (instancetype)withSelectedDeviceColor:(nullable NSString *)selectedDeviceColor
{
  _selectedDeviceColor = [selectedDeviceColor copy];
  return self;
}

- (instancetype)withJavascriptAPIVersion:(NSUInteger)javascriptAPIVersion
{
  _javascriptAPIVersion = javascriptAPIVersion;
  return self;
}

- (instancetype)withJavascriptExpression:(nullable NSString *)javascriptExpression
{
  _javascriptExpression = [javascriptExpression copy];
  return self;
}

- (instancetype)withJavascriptPrompt:(nullable DEPatchEditorDataJavascriptPrompt *)javascriptPrompt
{
  _javascriptPrompt = [javascriptPrompt copy];
  return self;
}

- (instancetype)withShaderPrompt:(nullable DEPatchEditorDataShaderPrompt *)shaderPrompt
{
  _shaderPrompt = [shaderPrompt copy];
  return self;
}

- (instancetype)withComponentId:(nullable NSString *)componentId
{
  _componentId = [componentId copy];
  return self;
}

- (instancetype)withVariableScope:(DEPatchEditorDataVariableScope)variableScope
{
  _variableScope = variableScope;
  return self;
}

- (instancetype)withCanvasEditorData:(nullable DECanvasEditorData *)canvasEditorData
{
  _canvasEditorData = [canvasEditorData copy];
  return self;
}

- (instancetype)withRasterizedHierarchy:(nullable DERasterizedInfo *)rasterizedHierarchy
{
  _rasterizedHierarchy = [rasterizedHierarchy copy];
  return self;
}

- (instancetype)withNeedsAutoLayout:(BOOL)needsAutoLayout
{
  _needsAutoLayout = needsAutoLayout;
  return self;
}

- (instancetype)withScriptingMetadata:(nullable JSONObj *)scriptingMetadata
{
  _scriptingMetadata = [scriptingMetadata copy];
  return self;
}

- (instancetype)withIsGenerated:(BOOL)isGenerated
{
  _isGenerated = isGenerated;
  return self;
}

- (instancetype)withGenerationSource:(nullable NSString *)generationSource
{
  _generationSource = [generationSource copy];
  return self;
}

- (instancetype)withGenerationIdentifier:(nullable NSString *)generationIdentifier
{
  _generationIdentifier = [generationIdentifier copy];
  return self;
}

- (instancetype)withFixedInputCount:(NSInteger)fixedInputCount
{
  _fixedInputCount = fixedInputCount;
  return self;
}

@end

NS_ASSUME_NONNULL_END
