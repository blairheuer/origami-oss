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

#import "DEPortModelArraySearch.h"

#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPortEditorData.h>
#import <Model/DETypeInfo+Factories.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/layer_ports.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPortModelArraySearch
using namespace diamond::engine::LayerPorts;
using namespace diamond::engine;
+ (nullable DEPortModel *)findPortByIdentifier:(DEIdentifier)identifier inPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return port.identifier == identifier;
  }];
}

+ (nullable DEPortModel *)findPortByName:(NSString *)name inPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return [port.name isEqualToString:name];
  }];
}

+ (nullable DEPortModel *)findPortByName:(NSString *)name
                                category:(NSString *)category
                                 inPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return ([port.editorData.category isEqualToString:category] && [port.name isEqualToString:name]);
  }];
}

+ (nullable DEPortModel *)findPortByTag:(DEIdentifier)tag inPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return port.tag == tag;
  }];
}

+ (nullable DEPortModel *)findEnabledPortInPorts:(NSArray<DEPortModel *> *)ports forPatchType:(DEPatchType)patchType
{
  if (patchType != DEPatchTypeLayer) {
    return nil;
  }
  return [self findPortByTag:LayerPortTag::Enable inPorts:ports];
}

+ (nullable DEPortModel *)firstVisiblePort:(NSArray<DEPortModel *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return !port.editorData.hidden;
  }];
}

+ (nullable DEPortModel *)valueInputPortForBindingPatchOrCombinerInPorts:(NSArray<DEPortModel *> *)inputPorts
                                                               prototype:(NSString *)prototype
{
  if (DEPatchPrototypeIsLayerBinding(prototype)) {
    return [self firstVisiblePort:inputPorts];
  } else if (DEPatchPrototypeIsCombiner(prototype)) {
    return [self findPortByTag:DECombinerPortTag::DECombinerPortTagValue inPorts:inputPorts];
  }
  return nil;
}

+ (nullable DEPortModel *)startValueInputPortForBindingPatchOrCombiner:(NSArray<DEPortModel *> *)inputPorts
                                                             prototype:(NSString *)prototype
{
  if (DEPatchPrototypeIsLayerBinding(prototype)) {
    return [self firstVisiblePort:inputPorts];
  } else if (DEPatchPrototypeIsCombiner(prototype)) {
    // If the progress port is hidden we want to write to value as this is emulating a traditional binding
    if ([self findPortByTag:DECombinerPortTagProgress inPorts:inputPorts].editorData.hidden) {
      return [self findPortByTag:DECombinerPortTagValue inPorts:inputPorts];
    }
    return [self findPortByTag:DECombinerPortTagStartValue inPorts:inputPorts];
  }
  return nil;
}

+ (DEIdentifier)firstPortID:(NSArray<DEPortModel *> *)ports
{
  return ports.count > 0 ? ports.firstObject.identifier : DEIdentifierInvalid;
}

+ (DEPortModel *)firstPortWithTypeInfo:(DETypeInfo *)typeInfo inPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return [port.typeInfo isEqual:typeInfo];
  }];
}

+ (NSArray<DEPortModel *> *)findPortsOfLayerType:(NSArray<DEPortModel *> *)ports
{
  DETypeInfo *const typeInfo = [self _layerPortTypeInfo];
  return [ports objectsPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return [port.typeInfo isEqual:typeInfo];
  }];
}

+ (DEPortModel *)firstLayerTypePort:(NSArray<DEPortModel *> *)ports
{
  return [self firstPortWithTypeInfo:[self _layerPortTypeInfo] inPorts:ports];
}

+ (DETypeInfo *)_layerPortTypeInfo
{
  const DEValueSubtype subtype = {.unstructuredSubtype = DEValueSubtypeUnstructured::LayerID};
  return [DETypeInfo typeInfoWithType:DEValueType::UNSTRUCTURED subtype:subtype];
}

+ (DEPortModel *)bestPortForConnectionWithTypeInfo:(DETypeInfo *)typeInfo ports:(NSArray<DEPortModel *> *)ports
{
  BOOL hasGenericSubtype =
    DEValueSubtypesAreEqual(typeInfo.subtype, (DEValueSubtype) {.floatSubtype = DEValueSubtypeFloat::Generic});

  __block DEPortModel *typeAndSubtypeMatch = nil;
  __block DEPortModel *typeMatchOnly = nil;
  __block DEPortModel *visibleMatch = nil;

  [ports enumerateObjectsUsingBlock:^(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    // We only want visible ports, so skip hidden ones.
    if (port.editorData.hidden) {
      return;
    }

    BOOL typeMatches = port.typeInfo.type == typeInfo.type;
    BOOL subtypeMatches = DEValueSubtypesAreEqual(port.typeInfo.subtype, typeInfo.subtype);

    // The first port that matches type and subtype will be preferred, so grab it and we can stop.
    if (!typeAndSubtypeMatch && typeMatches && (subtypeMatches || hasGenericSubtype)) {
      typeAndSubtypeMatch = port;
      *stop = YES;
    }

    // Grab the first port that matches only the type (if it matches subtype we'd already return above),
    // as a fallback if we cannot match type and subtype.
    if (!typeMatchOnly && typeMatches) {
      typeMatchOnly = port;
    }

    // Grab the first visible port as a worst case fallback.
    if (!visibleMatch) {
      visibleMatch = port;
    }
  }];

  return typeAndSubtypeMatch ?: typeMatchOnly ?: visibleMatch;
}

+ (DEPortModel *)bestPortToPassthroughToOtherPort:(DEPortModel *)otherPort ports:(NSArray<DEPortModel *> *)ports
{
  DEPortModel *bestPort;

  // If the other port has a tag, try to find a port that specifies that tag is its passthrough port.
  if (otherPort.tag) {
    bestPort = [ports de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
      return port.editorData.passthroughForPortTag == otherPort.tag;
    }];
  }

  // If nothing specified, then fallback to the typeinfo logic above.
  if (!bestPort) {
    bestPort = [self bestPortForConnectionWithTypeInfo:otherPort.typeInfo ports:ports];
  }

  return bestPort;
}

+ (NSArray<DEPortModel *> *)visiblePortsFromPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports filter:^BOOL(DEPortModel *port) {
    return !port.editorData.hidden;
  }];
}

@end

NS_ASSUME_NONNULL_END
