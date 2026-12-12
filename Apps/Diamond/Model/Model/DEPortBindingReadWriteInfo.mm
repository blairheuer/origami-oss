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

#import "DEPortBindingReadWriteInfo.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPortBindingReadWriteInfo {
  DEBuiltinInstance *_bindingPatchForEntirePort;
  NSDictionary<NSNumber *, DEBuiltinInstance *> *_bindingPatchesForPortComponents;

  BOOL _wholePort;
  DEPatchInstance *_vectorPatch;

  // Internal state
  std::vector<DEPortMapping> _mapping;
  NSArray<DEPortModel *> *_affectedPorts;
}

- (instancetype)initWithBindingPatchForEntirePort:(nullable DEBuiltinInstance *)bindingForEntirePort
                                        layerPort:(DEPortModel *)layerPort
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _bindingPatchForEntirePort = bindingForEntirePort;
  _wholePort = YES;

  // Calculate affected ports so we can use it as a LUT
  _mapping = [self _portMappingForLayerPort:layerPort];
  _affectedPorts = [self _portsFromMapping:_mapping];

  return self;
}

- (instancetype)initWithBindingPatchesForPortComponents:
                  (nullable NSDictionary<NSNumber *, DEBuiltinInstance *> *)bindingPatchesForPortComponents
                                              layerPort:(DEPortModel *)layerPort
                                      hiddenVectorPatch:(nullable DEPatchInstance *)hiddenVectorPatch
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _vectorPatch = hiddenVectorPatch;
  _bindingPatchesForPortComponents = bindingPatchesForPortComponents;
  _wholePort = NO;

  // Calculate affected ports so we can use it as a LUT
  _mapping = [self _portMappingForLayerPort:layerPort];
  _affectedPorts = [self _portsFromMapping:_mapping];

  return self;
}

#pragma mark - Queries

- (NSArray<DEPortModel *> *)allPortsRepresentingLayerPort
{
  return _affectedPorts;
}

- (const std::vector<DEPortMapping>)portMappingForPortsRepresentingLayerPort
{
  return _mapping;
}

- (DEPortModel *)port
{
  DEReportMustFixIfNot(
    _wholePort,
    @"Trying to look up a whole port when this info model applies to components. use -portForComponent instead");
  return _affectedPorts.firstObject;
}

- (DEPortModel *)portForComponent:(NSUInteger)component
{
  DEReportMustFixIf(_wholePort, @"Trying to look up a component when this is backing a whole port. Use -port instead");
  return _affectedPorts[component];
}

#pragma mark - Building The Port Map

- (std::vector<DEPortMapping>)_portMappingForLayerPort:(DEPortModel *)layerPort
{
  std::vector<DEPortMapping> mapping;

  const auto pushPortMap = [&](DEPortModel *p, NSUInteger c) {
    mapping.push_back({
      .originalPort = layerPort,
      .portRepresentingOriginalPort = p,
      .component = c,
    });
  };

  if (_wholePort) {
    DEPortModel *port = [_bindingPatchForEntirePort valuePortForBindingPatchOrCombiner];
    pushPortMap(port, NSNotFound);
  } else {
    for (NSUInteger i = 0; i < DEValueTypeNumberOfComponents(layerPort.typeInfo.type); i++) {
      // Fallback to vector port if no binding for this component in the state
      DEPortModel *vectorInput = _vectorPatch.inputs.count > i ? _vectorPatch.inputs[i] : nil;

      DEBuiltinInstance *bindingPatch = _bindingPatchesForPortComponents[@(i)];
      DEPortModel *port = [bindingPatch valuePortForBindingPatchOrCombiner] ?: vectorInput;
      pushPortMap(port, i);
    }
  }
  return mapping;
}

- (NSArray<DEPortModel *> *)_portsFromMapping:(const std::vector<DEPortMapping> &)mapping
{
  NSMutableArray<DEPortModel *> *ports = [NSMutableArray array];
  for (const auto &it : mapping) {
    DEReportMustFixIfNil(it.portRepresentingOriginalPort, @"Expected this mapping to map to a valid port!");
    [ports addObject:it.portRepresentingOriginalPort];
  }
  return ports;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"DEPortBindingReadWriteInfo: allPorts %@", [self allPortsRepresentingLayerPort]];
}

@end
