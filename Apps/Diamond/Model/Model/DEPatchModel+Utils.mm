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

#import "DEPatchModel+Utils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModelArraySearch.h>
#import <Model/DEPortValueReader.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/layer_ports.h>
#import <diamond/utils/random.h>

#import "DECommonPatches.h"
#import "DEConnectionModel.h"
#import "DEConnectionModel+Utils.h"
#import "DELayer+Mutations.h"
#import "DELayer+Utils.h"
#import "DELayerHierarchy.h"
#import "DEPatchEditorData.h"
#import "DEPortEditorData.h"

NS_ASSUME_NONNULL_BEGIN

NSString *const defaultPatchTitle = @"Untitled";

// This is to be used for both DEPatchInstance and DEPatchContainer
static void mapValuesFromPortTagToPortID(NSDictionary<NSNumber *, DEValue *> *tagToValue,
                                         DIdentifierMutableDictionary<DEValue *> *outValues,
                                         NSArray *inputPorts)
{
  [tagToValue
    enumerateKeysAndObjectsUsingBlock:^(NSNumber *_Nonnull portTag, DEValue *_Nonnull value, BOOL *_Nonnull stop) {
      if (auto input = [DEPortModelArraySearch findPortByTag:portTag.deIdentifierValue inPorts:inputPorts]) {
        // Only set the value if it isn't already default, or it is needed to override a previously set value
        if (![input.defaultValue isEqualToDEValue:value] || outValues[input.identifier] != nil) {
          outValues[input.identifier] = value;
        }
      } else {
        DECReportMustFix(@"%@ tag was not found", portTag);
      }
    }];
}

@implementation DEPatchInstance (Utils)
- (NSArray<DEPortModel *> *)visibleInputs
{
  return [DEPortModelArraySearch visiblePortsFromPorts:self.inputs];
}

- (NSArray<DEPortModel *> *)visibleOutputs
{
  return [DEPortModelArraySearch visiblePortsFromPorts:self.outputs];
}

- (BOOL)layoutIsEnabledForContainerWithPortReader:(id<DEPortValueReader>)portValuesReader
                                       mainLookup:(id<DEMainLookup>)mainLookup
{
  if ([self isLayoutSystemContainer:mainLookup]) {
    // Find the layout enabled port
    DEPortModel *layoutEnabled = [self findInputPortWithTag:DELayerPortTag::FlexLayoutEnabled];
    if (!layoutEnabled) {
      return NO;
    }

    // Read the value
    DEValue *value = [portValuesReader readValueForPort:layoutEnabled ofPatch:self];
    return value.boolValue;
  }
  return NO;
}

- (BOOL)layoutPositionIsAbsoluteWithPortReader:(id<DEPortValueReader>)portValuesReader
{
  DEPortModel *absolutePort = [self findInputPortWithTag:DELayerPortTag::PositionType];
  if (absolutePort) {
    DEValue *positionTypeValue = [portValuesReader readValueForPort:absolutePort ofPatch:self];
    auto type = (diamond::engine::PositionType)positionTypeValue.integerValue;
    return type == diamond::engine::PositionType::ABSOLUTE;
  }
  return NO;
}

- (void)mapValuesFromPortTagToPortID:(NSDictionary<NSNumber *, DEValue *> *)tagToValue
                               addTo:(DIdentifierMutableDictionary<DEValue *> *)values
{
  mapValuesFromPortTagToPortID(tagToValue, values, self.inputs);
}

- (NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)inputsByTag
{
  return [self _portBytTagForPorts:self.inputs];
}

- (NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)outputsByTag
{
  return [self _portBytTagForPorts:self.outputs];
}

- (NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)_portBytTagForPorts:(NSArray<DEPortModel *> *)ports
{
  NSMutableDictionary<NSNumber *, NSArray<DEPortModel *> *> *dictionary = [NSMutableDictionary new];
  for (DEPortModel *port in ports) {
    NSNumber *key = @(port.tag);
    NSArray<DEPortModel *> *portForTag = [dictionary objectForKey:key] ?: [NSArray new];
    portForTag = [portForTag arrayByAddingObject:port];
    [dictionary setObject:portForTag forKey:@(port.tag)];
  }
  return dictionary;
}

- (NSArray<DEPortModel *> *)inputsByType:(DEValueType)type
{
  return [self _portBytType:type forPorts:self.inputs];
}

- (NSArray<DEPortModel *> *)outputsByType:(DEValueType)type
{
  return [self _portBytType:type forPorts:self.outputs];
}

- (NSArray<DEPortModel *> *)_portBytType:(DEValueType)type forPorts:(NSArray<DEPortModel *> *)ports
{
  return [ports filter:^BOOL(DEPortModel *_Nonnull port) {
    return port.typeInfo.type == type;
  }];
}

- (NSArray<DEPortModel *> *)untaggedInputs
{
  return [self.inputs filter:^BOOL(DEPortModel *_Nonnull port) {
    return port.tag == DEIdentifierInvalid;
  }];
}

- (BOOL)hasBeenRenamed
{
  return ![self.name isEqualToString:defaultPatchTitle];
}

- (BOOL)isEqualExceptForEditorData:(DEPatchInstance *)other
{
  if (other == self) {
    return YES;
  }

  return other && (self.identifier == other.identifier) && (self.builtin == other.builtin) &&
    (self.prototype == other.prototype || [self.prototype isEqualToString:other.prototype]) &&
    (self.type == other.type) && (self.name == other.name || [self.name isEqualToString:other.name]) &&
    (self.inputs == other.inputs || [self.inputs isEqual:other.inputs]) &&
    (self.outputs == other.outputs || [self.outputs isEqual:other.outputs]);
}

@end

@implementation DEPatchContainer (Utils)
- (BOOL)isReferenceLayerInsideASublayerContainer:(nonnull NSSet<NSNumber *> *)selectedLayerIDs
{
  const DEIdentifier referenceLayerID = [self.layerHierarchy.root insertionReferenceLayerID:selectedLayerIDs];
  DELayer *const parentLayer = [self.layerHierarchy findParentOfLayerWithIdentifier:referenceLayerID];
  if (!parentLayer) {
    return NO;
  }
  DEPatchInstance *const parentPatch = [self findPatchWithIdentifier:parentLayer.identifier];
  return parentPatch.isSublayerContainer;
}

- (CGSize)estimatedComponentSizeWithStaticValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
{
  CGSize componentSize = self.editorData.canvasEditorData.resizableSize;
  if (!CGSizeEqualToSize(CGSizeZero, componentSize)) {
    return componentSize;
  }

  CGSize result = CGSizeMake(300, 300);
  DELayer *topGroup = self.layerHierarchy.root.sublayers.firstObject;
  DEPatchInstance *topGroupInstance = [self.patchGraph findPatchWithIdentifier:topGroup.identifier];

  if (topGroupInstance) {
    if (DEPortModel *sizePort = [topGroupInstance findInputPortWithTag:DELayerPortTag::Size]) {
      DEValue *staticTopGroupSize = staticPortValues[sizePort.identifier];
      if (staticTopGroupSize) {
        diamond::engine::DimensionVec2 dimensionVec2Value = staticTopGroupSize.dimensionVec2Value;
        result = CGSizeMake(dimensionVec2Value.x.asBool() ? dimensionVec2Value.x.asScalar() : 300,
                            dimensionVec2Value.y.asBool() ? dimensionVec2Value.y.asScalar() : 300);
      }
    }
  }
  return result;
}

- (void)mapValuesFromPortTagToPortID:(NSDictionary<NSNumber *, DEValue *> *)tagToValue
                               addTo:(DIdentifierMutableDictionary<DEValue *> *)values
{
  mapValuesFromPortTagToPortID(tagToValue, values, self.inputs);
}

- (NSArray<DEPortModel *> *)visibleInputs
{
  return [DEPortModelArraySearch visiblePortsFromPorts:self.inputs];
}

- (NSArray<DEPortModel *> *)visibleOutputs
{
  return [DEPortModelArraySearch visiblePortsFromPorts:self.outputs];
}

static NSArray *connectionsByMappingIdentifiers(NSArray *connections, DEIdentifierMap map)
{
  return [connections mapObjects:^id(DEConnectionModel *model, NSUInteger idx, BOOL *stop) {
    return [DEConnectionModel modelWithFromPortIdentifier:map(model.fromPort)
                                        ofPatchIdentifier:map(model.fromPatch)
                                         toPortIdentifier:map(model.toPort)
                                        ofPatchIdentifier:map(model.toPatch)];
  }];
}

- (NSArray<DEConnectionModel *> *)remappedConnections:(DEIdentifierMap)identifierMap
{
  return connectionsByMappingIdentifiers(self.patchGraph.connections, identifierMap);
}

- (BOOL)isEqualExceptForEditorData:(DEPatchContainer *)other
{
  if (other == self) {
    return YES;
  }

  return other && (self.identifier == other.identifier) && (self.builtin == other.builtin) &&
    (self.prototype == other.prototype || [self.prototype isEqualToString:other.prototype]) &&
    (self.type == other.type) && (self.name == other.name || [self.name isEqualToString:other.name]) &&
    (self.inputs == other.inputs || [self.inputs isEqual:other.inputs]) &&
    (self.outputs == other.outputs || [self.outputs isEqual:other.outputs]) &&
    (self.patchGraph.patches == other.patchGraph.patches ||
     [self.patchGraph.patches isEqual:other.patchGraph.patches]) &&
    (self.layerHierarchy == other.layerHierarchy || [self.layerHierarchy isEqual:other.layerHierarchy]) &&
    (self.patchGraph.connections == other.patchGraph.connections ||
     [self.patchGraph.connections isEqual:other.patchGraph.connections]);
}

@end

@implementation DEBuiltin (Utils)
- (instancetype)copyByChangingAllIdentifiersRecursively
{
  return [self copyByApplyingIdentifierMap:DEIdentifierMapForReshufflingNotForLocalComponents()];
}

@end

@implementation DEBuiltinInstance (Utils)
- (instancetype)copyByChangingAllIdentifiersRecursively
{
  return [self copyByApplyingIdentifierMap:DEIdentifierMapForReshufflingNotForLocalComponents()];
}

@end
NS_ASSUME_NONNULL_END
