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

#import "DEPatchEditorData.h"

#import <Model/DComponentReference.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DEPatchEditorDataJavascriptPrompt.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataShaderPrompt.h>
#import <Model/DERasterizedInfo.h>
#import <Model/DESelectedDevice.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorData

- (instancetype)initWithPosition:(DEPatchPosition)position
                          hidden:(BOOL)hidden
                      deleteWith:(nullable NSSet<NSNumber *> *)deleteWith
                         layerId:(DEIdentifier)layerId
                   inputCountMin:(NSInteger)inputCountMin
                   inputCountMax:(NSInteger)inputCountMax
                  outputCountMin:(NSInteger)outputCountMin
                  outputCountMax:(NSInteger)outputCountMax
               unlinkedPrototype:(nullable NSString *)unlinkedPrototype
     unlinkedComponentReferences:(nullable NSArray<DComponentReference *> *)unlinkedComponentReferences
                     libraryInfo:(nullable DEPatchEditorDataLibraryInfo *)libraryInfo
             expandedLayerGroups:(nullable NSSet<NSNumber *> *)expandedLayerGroups
            expandedDataSections:(nullable NSSet<NSString *> *)expandedDataSections
                    lockedLayers:(nullable NSSet<NSNumber *> *)lockedLayers
       documentComponentOrdering:(nullable NSOrderedSet<NSString *> *)documentComponentOrdering
                  selectedDevice:(nullable DESelectedDevice *)selectedDevice
             selectedDeviceColor:(nullable NSString *)selectedDeviceColor
            javascriptAPIVersion:(NSUInteger)javascriptAPIVersion
            javascriptExpression:(nullable NSString *)javascriptExpression
                javascriptPrompt:(nullable DEPatchEditorDataJavascriptPrompt *)javascriptPrompt
                    shaderPrompt:(nullable DEPatchEditorDataShaderPrompt *)shaderPrompt
                     componentId:(nullable NSString *)componentId
                   variableScope:(DEPatchEditorDataVariableScope)variableScope
                canvasEditorData:(nullable DECanvasEditorData *)canvasEditorData
             rasterizedHierarchy:(nullable DERasterizedInfo *)rasterizedHierarchy
                 needsAutoLayout:(BOOL)needsAutoLayout
               scriptingMetadata:(nullable JSONObj *)scriptingMetadata
                     isGenerated:(BOOL)isGenerated
                generationSource:(nullable NSString *)generationSource
            generationIdentifier:(nullable NSString *)generationIdentifier
                 fixedInputCount:(NSInteger)fixedInputCount
{
  self = [super init];
  if (self) {
    _position = position;
    _hidden = hidden;
    _deleteWith = [deleteWith copy];
    _layerId = layerId;
    _inputCountMin = inputCountMin;
    _inputCountMax = inputCountMax;
    _outputCountMin = outputCountMin;
    _outputCountMax = outputCountMax;
    _unlinkedPrototype = [unlinkedPrototype copy];
    _unlinkedComponentReferences = [unlinkedComponentReferences copy];
    _libraryInfo = [libraryInfo copy];
    _expandedLayerGroups = [expandedLayerGroups copy];
    _expandedDataSections = [expandedDataSections copy];
    _lockedLayers = [lockedLayers copy];
    _documentComponentOrdering = [documentComponentOrdering copy];
    _selectedDevice = [selectedDevice copy];
    _selectedDeviceColor = [selectedDeviceColor copy];
    _javascriptAPIVersion = javascriptAPIVersion;
    _javascriptExpression = [javascriptExpression copy];
    _javascriptPrompt = [javascriptPrompt copy];
    _shaderPrompt = [shaderPrompt copy];
    _componentId = [componentId copy];
    _variableScope = variableScope;
    _canvasEditorData = [canvasEditorData copy];
    _rasterizedHierarchy = [rasterizedHierarchy copy];
    _needsAutoLayout = needsAutoLayout;
    _scriptingMetadata = [scriptingMetadata copy];
    _isGenerated = isGenerated;
    _generationSource = [generationSource copy];
    _generationIdentifier = [generationIdentifier copy];
    _fixedInputCount = fixedInputCount;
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
  if (![object isKindOfClass:[DEPatchEditorData class]]) {
    return NO;
  }
  DEPatchEditorData *other = object;
  return CGPointEqualToPoint(_position, other->_position) && _hidden == other->_hidden &&
    DEModelObjectsEqual(_deleteWith, other->_deleteWith) && _layerId == other->_layerId &&
    _inputCountMin == other->_inputCountMin && _inputCountMax == other->_inputCountMax &&
    _outputCountMin == other->_outputCountMin && _outputCountMax == other->_outputCountMax &&
    DEModelObjectsEqual(_unlinkedPrototype, other->_unlinkedPrototype) &&
    DEModelObjectsEqual(_unlinkedComponentReferences, other->_unlinkedComponentReferences) &&
    DEModelObjectsEqual(_libraryInfo, other->_libraryInfo) &&
    DEModelObjectsEqual(_expandedLayerGroups, other->_expandedLayerGroups) &&
    DEModelObjectsEqual(_expandedDataSections, other->_expandedDataSections) &&
    DEModelObjectsEqual(_lockedLayers, other->_lockedLayers) &&
    DEModelObjectsEqual(_documentComponentOrdering, other->_documentComponentOrdering) &&
    DEModelObjectsEqual(_selectedDevice, other->_selectedDevice) &&
    DEModelObjectsEqual(_selectedDeviceColor, other->_selectedDeviceColor) &&
    _javascriptAPIVersion == other->_javascriptAPIVersion &&
    DEModelObjectsEqual(_javascriptExpression, other->_javascriptExpression) &&
    DEModelObjectsEqual(_javascriptPrompt, other->_javascriptPrompt) &&
    DEModelObjectsEqual(_shaderPrompt, other->_shaderPrompt) &&
    DEModelObjectsEqual(_componentId, other->_componentId) && _variableScope == other->_variableScope &&
    DEModelObjectsEqual(_canvasEditorData, other->_canvasEditorData) &&
    DEModelObjectsEqual(_rasterizedHierarchy, other->_rasterizedHierarchy) &&
    _needsAutoLayout == other->_needsAutoLayout && DEModelObjectsEqual(_scriptingMetadata, other->_scriptingMetadata) &&
    _isGenerated == other->_isGenerated && DEModelObjectsEqual(_generationSource, other->_generationSource) &&
    DEModelObjectsEqual(_generationIdentifier, other->_generationIdentifier) &&
    _fixedInputCount == other->_fixedInputCount;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashPoint(_position));
  hash = DEModelHashCombine(hash, _hidden);
  hash = DEModelHashCombine(hash, _deleteWith.hash);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_layerId));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_inputCountMin));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_inputCountMax));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_outputCountMin));
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_outputCountMax));
  hash = DEModelHashCombine(hash, _unlinkedPrototype.hash);
  hash = DEModelHashCombine(hash, _unlinkedComponentReferences.hash);
  hash = DEModelHashCombine(hash, _libraryInfo.hash);
  hash = DEModelHashCombine(hash, _expandedLayerGroups.hash);
  hash = DEModelHashCombine(hash, _expandedDataSections.hash);
  hash = DEModelHashCombine(hash, _lockedLayers.hash);
  hash = DEModelHashCombine(hash, _documentComponentOrdering.hash);
  hash = DEModelHashCombine(hash, _selectedDevice.hash);
  hash = DEModelHashCombine(hash, _selectedDeviceColor.hash);
  hash = DEModelHashCombine(hash, _javascriptAPIVersion);
  hash = DEModelHashCombine(hash, _javascriptExpression.hash);
  hash = DEModelHashCombine(hash, _javascriptPrompt.hash);
  hash = DEModelHashCombine(hash, _shaderPrompt.hash);
  hash = DEModelHashCombine(hash, _componentId.hash);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_variableScope));
  hash = DEModelHashCombine(hash, _canvasEditorData.hash);
  hash = DEModelHashCombine(hash, _rasterizedHierarchy.hash);
  hash = DEModelHashCombine(hash, _needsAutoLayout);
  hash = DEModelHashCombine(hash, _scriptingMetadata.hash);
  hash = DEModelHashCombine(hash, _isGenerated);
  hash = DEModelHashCombine(hash, _generationSource.hash);
  hash = DEModelHashCombine(hash, _generationIdentifier.hash);
  return DEModelHashCombine(hash, static_cast<NSUInteger>(_fixedInputCount));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t position: {%g, %g}; \n\t hidden: %d; \n\t deleteWith: %@; \n\t layerId: %llu; \n\t inputCountMin: %td; \n\t inputCountMax: %td; \n\t outputCountMin: %td; \n\t outputCountMax: %td; \n\t unlinkedPrototype: %@; \n\t unlinkedComponentReferences: %@; \n\t libraryInfo: %@; \n\t expandedLayerGroups: %@; \n\t expandedDataSections: %@; \n\t lockedLayers: %@; \n\t documentComponentOrdering: %@; \n\t selectedDevice: %@; \n\t selectedDeviceColor: %@; \n\t javascriptAPIVersion: %tu; \n\t javascriptExpression: %@; \n\t javascriptPrompt: %@; \n\t shaderPrompt: %@; \n\t componentId: %@; \n\t variableScope: %d; \n\t canvasEditorData: %@; \n\t rasterizedHierarchy: %@; \n\t needsAutoLayout: %d; \n\t scriptingMetadata: %@; \n\t isGenerated: %d; \n\t generationSource: %@; \n\t generationIdentifier: %@; \n\t fixedInputCount: %td; \n",
      [super description],
      static_cast<double>(_position.x),
      static_cast<double>(_position.y),
      _hidden,
      _deleteWith,
      static_cast<unsigned long long>(_layerId),
      _inputCountMin,
      _inputCountMax,
      _outputCountMin,
      _outputCountMax,
      _unlinkedPrototype,
      _unlinkedComponentReferences,
      _libraryInfo,
      _expandedLayerGroups,
      _expandedDataSections,
      _lockedLayers,
      _documentComponentOrdering,
      _selectedDevice,
      _selectedDeviceColor,
      _javascriptAPIVersion,
      _javascriptExpression,
      _javascriptPrompt,
      _shaderPrompt,
      _componentId,
      static_cast<int>(_variableScope),
      _canvasEditorData,
      _rasterizedHierarchy,
      _needsAutoLayout,
      _scriptingMetadata,
      _isGenerated,
      _generationSource,
      _generationIdentifier,
      _fixedInputCount];
}

@end

NS_ASSUME_NONNULL_END
