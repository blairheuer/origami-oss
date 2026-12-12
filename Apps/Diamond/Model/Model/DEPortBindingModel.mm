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

#import "DEPortBindingModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingReadWriteInfo.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>

@implementation DEPortBindingModel {
  DEPortBindingReadWriteInfo *_readWriteInfo;
  DEBuiltinInstance *_bindingPatchForEntirePort;
  NSDictionary<NSNumber *, DEBuiltinInstance *> *_bindingPatchesForPortComponents;
}

+ (instancetype)_modelWithLayerPort:(DEPortModel *)layerPort
                         layerPatch:(DEPatchInstance *)layerPatch
                  hiddenVectorPatch:(nullable DEPatchInstance *)hiddenVectorPatch
                           isOutput:(BOOL)output
                      readWriteInfo:(DEPortBindingReadWriteInfo *)readWriteInfo
          bindingPatchForEntirePort:(nullable DEBuiltinInstance *)bindingPatchForEntirePort
    bindingPatchesForPortComponents:
      (nullable NSDictionary<NSNumber *, DEBuiltinInstance *> *)bindingPatchesForPortComponents
{
  DEPortBindingModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_layerPort = layerPort;
  model->_layerPatch = layerPatch;
  model->_readWriteInfo = readWriteInfo;
  model->_bindingPatchForEntirePort = bindingPatchForEntirePort;
  model->_bindingPatchesForPortComponents = bindingPatchesForPortComponents;
  model->_isBoundToEntirePort = hiddenVectorPatch ? NO : YES;
  model->_isOutputBinding = output;
  model->_hiddenVectorPatch = hiddenVectorPatch;

  return model;
}

+ (DEPortBindingModel *)_outputPortBindingModelInPatch:(DEPatchContainer *)currentContainer
                                               forPort:(DEPortModel *)portModel
                                                 patch:(DEPatchInstance *)patch
{
  DEBuiltinInstance *bindingPatchForEntirePort = nil;

  for (DEConnectionModel *connection in [currentContainer findConnectionsFromOutputPort:portModel.identifier]) {
    if (DEBuiltinInstance *bindingPatch = [currentContainer findPatchWithIdentifier:connection.toPatch];
        bindingPatch.isLayerOutput) {
      // Unclear what this is expected to do with multiple layer outputs.
      bindingPatchForEntirePort = bindingPatch;
      break;
    }
  }

  return [DEPortBindingModel _modelWithLayerPort:portModel
                                      layerPatch:patch
                               hiddenVectorPatch:nil
                                        isOutput:YES
                                   readWriteInfo:nil
                       bindingPatchForEntirePort:bindingPatchForEntirePort
                 bindingPatchesForPortComponents:nil];
}

+ (DEPortBindingModel *)_portBindingModelInPatch:(DEPatchContainer *)currentContainer
                                    forWholePort:(DEPortModel *)portModel
                                           patch:(DEPatchInstance *)patch
{
  DEBuiltinInstance *bindingPatchForEntirePort = nil;

  if (DEConnectionModel *const connection = [currentContainer findConnectionToInputPort:portModel.identifier]) {
    if (DEBuiltinInstance *bindingPatch = [currentContainer findPatchWithIdentifier:connection.fromPatch]) {
      bindingPatchForEntirePort = bindingPatch;
    }
  }

  // Populate the general read write info
  DEPortBindingReadWriteInfo *readWriteInfo =
    [[DEPortBindingReadWriteInfo alloc] initWithBindingPatchForEntirePort:bindingPatchForEntirePort
                                                                layerPort:portModel];

  return [DEPortBindingModel _modelWithLayerPort:portModel
                                      layerPatch:patch
                               hiddenVectorPatch:nil
                                        isOutput:NO
                                   readWriteInfo:readWriteInfo
                       bindingPatchForEntirePort:bindingPatchForEntirePort
                 bindingPatchesForPortComponents:nil];
}

+ (DEPortBindingModel *)_portBindingModelInPatch:(DEPatchContainer *)currentContainer
                             forComponentsOnPort:(DEPortModel *)portModel
                                           patch:(DEPatchInstance *)patch
                                     vectorPatch:(DEPatchInstance *)vectorPatch
{
  NSMutableDictionary<NSNumber *, DEPatchModel *> *bindingPatchesForPortComponents = [NSMutableDictionary dictionary];

  // Traverse for each component of the vector
  for (NSUInteger componentIdx = 0; componentIdx < vectorPatch.inputs.count; ++componentIdx) {
    DEPortModel *const vectorPort = vectorPatch.inputs[componentIdx];
    if (DEConnectionModel *const connection = [currentContainer findConnectionToInputPort:vectorPort.identifier]) {
      if (DEPatchInstance *bindingPatch = [currentContainer findPatchWithIdentifier:connection.fromPatch]) {
        bindingPatchesForPortComponents[@(componentIdx)] = bindingPatch;
      }
    }
  }

  // Populate the general read write info
  DEPortBindingReadWriteInfo *readWriteInfo =
    [[DEPortBindingReadWriteInfo alloc] initWithBindingPatchesForPortComponents:[bindingPatchesForPortComponents copy]
                                                                      layerPort:portModel
                                                              hiddenVectorPatch:vectorPatch];

  return [DEPortBindingModel _modelWithLayerPort:portModel
                                      layerPatch:patch
                               hiddenVectorPatch:vectorPatch
                                        isOutput:NO
                                   readWriteInfo:readWriteInfo
                       bindingPatchForEntirePort:nil
                 bindingPatchesForPortComponents:[bindingPatchesForPortComponents copy]];
}

+ (nullable instancetype)modelWithLayerPort:(DEPortModel *)layerPort
                                 layerPatch:(DEPatchInstance *)layerPatch
                                onContainer:(DEPatchContainer *)container
{
  __block DEPortBindingModel *binding = nil;
  [container
    traverseBackwardsFromPort:layerPort
               traversedBlock:^DEPortModel *_Nullable(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                 // Ok! Let's see exactly what we are bound to
                 if ([connectedPatch isHiddenVecBindingPatch]) {
                   // Components are bound
                   binding = [self _portBindingModelInPatch:container
                                        forComponentsOnPort:layerPort
                                                      patch:layerPatch
                                                vectorPatch:connectedPatch];
                 } else if ([connectedPatch isLayerBindingOrCombiner]) {
                   // Whole port is bound
                   binding = [self _portBindingModelInPatch:container forWholePort:layerPort patch:layerPatch];
                 } else if ([connectedPatch isGlobalWirelessBroadcaster] && layerPort.editorData.globalVariableProxy) {
                   // This is used for global variable propagation, just ignore it.
                 } else {
                   // We are connected to a patch that we shouldn't be connected to!
                   // This should be treated as an error - and we should fix documents that have gotten into this state
                   DECReportMustFix(@"Unexpected patch type \"%@\" connected to a layer port!",
                                    connectedPatch.prototype);
                 }

                 // Don't continue traversing here
                 return nil;
               }];

  if (!binding) {
    // Try to find the binding in the output ports then.
    [container traverseConnectionsFromPatchInstance:layerPatch
                                               port:layerPort
                                     traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                                       DEConnectionModel *traversedConnection) {
                                       if (connectedPatch.isLayerOutput) {
                                         binding = [self _outputPortBindingModelInPatch:container
                                                                                forPort:layerPort
                                                                                  patch:layerPatch];
                                       }

                                       // stop traversing after the first found connection.
                                       return DETraversalActionStop;
                                     }];
  }

  return binding;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

#pragma mark - Binding Info

- (BOOL)componentBound:(NSUInteger)component
{
  return !_isBoundToEntirePort && _bindingPatchesForPortComponents[@(component)] != nil;
}

- (BOOL)isBoundToEntirePortOrComponent
{
  return _isBoundToEntirePort || _bindingPatchesForPortComponents.count > 0;
}

- (nullable DEBuiltinInstance *)patchRepresentingBindingForEntirePort
{
  if (!_isBoundToEntirePort) {
    DEReportMustFix(@"This should only be used when bound to the entire port");
    return nil;
  }
  return _bindingPatchForEntirePort;
}

- (nullable DEBuiltinInstance *)patchRepresentingBindingForPortComponent:(NSUInteger)component
{
  if (_isBoundToEntirePort) {
    DEReportMustFix(@"This should only be used when bound to component(s) of a port");
    return nil;
  }
  return _bindingPatchesForPortComponents[@(component)];
}

#pragma mark - Target Port

- (const std::optional<DEPatchPortPair>)targetPortAndPatchForComponent:(NSUInteger)component
{
  std::optional<DEPatchPortPair> result = std::nullopt;
  if (_isBoundToEntirePort) {
    if (component != NSNotFound) {
      DEReportMustFix(@"Not valid to ask for a component port when bound to the entire port");
    } else {
      result = (DEPatchPortPair) {.patch = _layerPatch, .port = _layerPort};
    }
  } else { // !_isBoundToEntirePort
    if (component == NSNotFound) {
      DEReportMustFix(@"Not valid to ask for a whole port when only components are bound");
    } else if (component >= _hiddenVectorPatch.inputs.count) {
      DEReportMustFix(@"Trying to find a target port for a component out of range (%lu)", (unsigned long)component);
    } else {
      result = (DEPatchPortPair) {.patch = _hiddenVectorPatch, .port = _hiddenVectorPatch.inputs[component]};
    }
  }
  return result;
}

#pragma mark - Read/Write info

- (nullable DEPortModel *)portForComponent:(NSUInteger)component
{
  DEPortModel *result = nil;
  if (_isBoundToEntirePort) {
    if (component != NSNotFound) {
      DEReportMustFix(@"Not valid to ask for a component port when bound to the entire port");
    } else {
      result = [self portRepresentingLayerPort];
      if (result == nil) {
        const auto pair = [self targetPortAndPatchForComponent:NSNotFound];
        if (pair.has_value()) {
          result = pair->port;
        }
      }
    }
  } else { // !_isBoundToEntirePort
    if (component == NSNotFound) {
      DEReportMustFix(@"Not valid to ask for a whole port when only components are bound");
    } else {
      result = [self portRepresentingLayerPortComponent:component];
      if (result == nil) {
        const auto pair = [self targetPortAndPatchForComponent:component];
        if (pair.has_value()) {
          result = pair->port;
        }
      }
    }
  }
  return result;
}

- (nullable DEPortModel *)portRepresentingLayerPort
{
  if (!_isBoundToEntirePort) {
    DEReportMustFix(@"This should only be used when bound to the entire port");
    return nil;
  }
  return [self readWriteInfoModel].port;
}

- (nullable DEPortModel *)portRepresentingLayerPortComponent:(NSUInteger)component
{
  if (_isBoundToEntirePort) {
    DEReportMustFix(@"This should only be used when bound to component(s) of a port");
    return nil;
  }
  return [[self readWriteInfoModel] portForComponent:component];
}

- (DEPortBindingReadWriteInfo *)readWriteInfoModel
{
  return _readWriteInfo;
}

#pragma mark - Debug

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p> | %@ (Whole port binding: %@)",
                                    NSStringFromClass(self.class),
                                    self,
                                    self.layerPort.name,
                                    self.isBoundToEntirePort ? @"YES" : @"NO"];
}

@end
