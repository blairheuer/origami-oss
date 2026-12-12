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

#import "DERasterizeLayerFinder.h"

#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DENodeHierarchyIsolator.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DPair.h>
#import <Utils/NSURL+DEString.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DERasterizeLayerFinder {
  NSArray<DPair<DEPatchContainer *, DEPortBindingsState *> *> *_containersWithBindingsState;
  NSDictionary<NSNumber *, NSNumber *> *_containerToCanvasState;
  DIdentifierDictionary<DEValue *> *_values;
  NSSet<NSNumber *> *_valuesWithLayerIds;
  ResourceInfoBlock _resourceBlock;
}

- (instancetype)initWithContainer:(DEPatchContainer *)container
                    bindingsState:(DEPortBindingsState *)bindingsState
                    resourceBlock:(ResourceInfoBlock)resourceBlock
                           values:(DIdentifierDictionary<DEValue *> *)values
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _containersWithBindingsState = @[ [DPair newWithFirst:container second:bindingsState] ];
  _values = values;
  _containerToCanvasState = @{@(container.identifier) : @(DEIdentifierInvalid)};
  _valuesWithLayerIds = createValuesWithLayerIds(values);
  _resourceBlock = [resourceBlock copy];

  return self;
}

- (instancetype)initWithComposition:(DEComposition *)composition
                      resourceBlock:(ResourceInfoBlock)resourceBlock
                             values:(DIdentifierDictionary<DEValue *> *)values
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _resourceBlock = [resourceBlock copy];
  NSMutableArray<DEPatchContainer *> *allContainers = [composition.documentComponents.allObjects mutableCopy];
  [allContainers insertObject:composition.root atIndex:0];
  NSMutableArray *containersWithBindingsState = [NSMutableArray array];

  for (DEPatchContainer *container in allContainers) {
    auto newBindings = [DEPortBindingsState bindingsStateForCurrentContainer:container
                                                                canvasStates:composition.canvasStates
                                                            oldBindingsState:nil];
    [containersWithBindingsState addObject:[DPair newWithFirst:container second:newBindings]];
  }

  NSMutableDictionary<NSNumber *, NSNumber *> *containerToCanvasState = [NSMutableDictionary dictionary];
  [containerToCanvasState setObject:@(DEIdentifierInvalid) forKey:@(composition.root.identifier)];
  for (DECanvasStateModel *canvasState in composition.canvasStates) {
    if (canvasState.isComponent) {
      [containerToCanvasState setObject:@(canvasState.stateID) forKey:@(canvasState.patchID)];
    }
  }

  _containerToCanvasState = containerToCanvasState;
  _containersWithBindingsState = containersWithBindingsState;
  _values = values;
  _valuesWithLayerIds = createValuesWithLayerIds(values);

  return self;
}

// Utility method to determine if a portTag has a value changed, and if so, if it's different from the default.
static BOOL
valueForTagIsNotDefault(DEPatchInstance *instance, DEIdentifier tag, DIdentifierDictionary<DEValue *> *values)
{
  if (auto port = [instance findInputPortWithTag:tag]) {
    auto value = values[port.identifier];
    if (value && ![port.defaultValue isEqual:value]) {
      return YES;
    }
  }
  return NO;
}

+ (NSSet<NSString *> *)_prototypesOfInvalidLayers
{
  static NSSet<NSString *> *invalidPrototypes = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    invalidPrototypes = [NSSet setWithArray:@[
      DEPatchPrototypeVideoLayer,
      DEPatchPrototypeKeyframes1Layer,
      DEPatchPrototypeKeyframesLayer,
      DEPatchPrototypeParticleLayer,
      DEPatchPrototypeTextLayer,
      DEPatchPrototypeTextInputLayer,
      @"private.layer.blur",
      DEPatchPrototypeHLSLayer,
      DEPatchPrototypeLottieLayer,
    ]];
  });
  return invalidPrototypes;
}

// Create a set of values that are associated with with a layer (for ex: layer info, interactions, etc)
// This is a small optimization that will help us to discriminate faster the invalid layers, otherwise we would have to iterate through this array on each layer.
static NSSet<NSNumber *> *createValuesWithLayerIds(DIdentifierDictionary<DEValue *> *values)
{
  NSMutableSet<NSNumber *> *valuesWithLayerIds = [NSMutableSet set];
  [values enumerateObjects:^(DEIdentifier identifier, DEValue *_Nonnull value, BOOL *_Nonnull stop) {
    const auto portID = value.identifierValue;
    if (portID != DEIdentifierInvalid) {
      [valuesWithLayerIds addObject:@(portID)];
    }
  }];

  return valuesWithLayerIds;
}

static BOOL
isInvalidImage(DEPatchInstance *instance, DIdentifierDictionary<DEValue *> *values, ResourceInfoBlock resourceBlock)
{
  if ([instance.prototype isEqualToString:DEPatchPrototypeImageLayer]) {
    // First check if there's an ImageURL value, if so, the image is not valid
    auto portImageURL = [instance findInputPortWithTag:DELayerPortTag::ImageURL];
    auto urlValue = values[portImageURL.identifier];

    if (urlValue) {
      NSURL *testURL = DEURLFromStringEncodingInvalidCharacters(urlValue.stringValue);
      if (testURL && [testURL scheme] && [testURL host]) {
        return YES;
      }
    }

    // If there's no ImageURL, then we need to check that the image is not a gif
    auto portImage = [instance findInputPortWithTag:DELayerPortTag::Image];
    auto imgValue = values[portImage.identifier];
    if (imgValue == nil) {
      return NO;
    }
    auto resource = resourceBlock(imgValue.opaqueValue);
    auto url = [resource URLForType:DEResourceInfoURLTypeFile];

    if (url == nil) {
      return NO;
    }

    if ([url.pathExtension isEqualToString:@"gif"]) {
      return YES;
    }
  }

  return NO;
}

- (NSSet<NSNumber *> *)_findSafeLayerIdsWithContainer:(DEPatchContainer *)pContainer
                                        bindingsState:(DEPortBindingsState *)pBindingsState
                                               values:(DIdentifierDictionary<DEValue *> *)pValues
{
  DENodeHierarchyIsolator *finder = [[DENodeHierarchyIsolator alloc] initWithContainer:pContainer
                                                                         bindingsState:pBindingsState
                                                                                values:pValues];

  ResourceInfoBlock resourceBlock = _resourceBlock;
  NSSet<NSNumber *> *valuesWithLayerIds = [_valuesWithLayerIds copy];
  DEHierarchyNodeStateChecker validationBlock = ^DEHierarchyNodeState(DEPatchInstance *instance,
                                                                      DELayer *layer,
                                                                      DELayer *parent,
                                                                      DEPatchContainer *container,
                                                                      DEPortBindingsState *bindingsState,
                                                                      DIdentifierDictionary<DEValue *> *values) {
    auto bindings = [bindingsState bindingsForLayerPatch:instance.identifier];
    const BOOL containsBindings = (bindings.count > 0);
    const BOOL containsInteractions = [valuesWithLayerIds containsObject:@(instance.identifier)];

    // If the layer contains bindings or interactions we cannot safely convert it.
    if (containsBindings || containsInteractions) {
      return DEHierarchyNodeStateInvalid;
    }

    // There are several types of layers (including all components) that we are marking as invalid too.
    if ([instance isComponent] || [self.class._prototypesOfInvalidLayers containsObject:instance.prototype]) {
      return DEHierarchyNodeStateInvalid;
    }

    // The image is not valid only when it has a gif or an imageURL value.
    if (isInvalidImage(instance, values, resourceBlock)) {
      return DEHierarchyNodeStateInvalid;
    }

    // Lastly check the layers doesn't have any transform, shadow
    if (valueForTagIsNotDefault(instance, DELayerPortTag::Scale, values) ||
        valueForTagIsNotDefault(instance, DELayerPortTag::Rotation, values) ||
        (valueForTagIsNotDefault(instance, DELayerPortTag::ShadowOffset, values) &&
         valueForTagIsNotDefault(instance, DELayerPortTag::ShadowOpacity, values))) {
      return DEHierarchyNodeStateInvalid;
    }

    const BOOL hasChildren = (layer.sublayers.count + layer.maskedLayers.count) > 0;
    if ([instance isGroup] && hasChildren) {
      return DEHierarchyNodeStateTracking;
    }
    return DEHierarchyNodeStateNonImportant;
  };

  return [finder isolatedHierarchyNodes:validationBlock];
}

- (void)enumerateLayers:
  (void (^_Nonnull)(DEPatchContainer *container, DEIdentifier canvasState, DEPatchInstance *layer))enumerateBlock
{
  for (DPair<DEPatchContainer *, DEPortBindingsState *> *containerBindingPair in _containersWithBindingsState) {
    DEPatchContainer *container = containerBindingPair.first;
    DEPortBindingsState *bindingsState = containerBindingPair.second;
    const DEIdentifier canvasState = [_containerToCanvasState[@(container.identifier)] deIdentifierValue];
    auto identifiers = [self _findSafeLayerIdsWithContainer:container bindingsState:bindingsState values:_values];

    NSMutableArray<DEPatchInstance *> *instances = [NSMutableArray arrayWithCapacity:identifiers.count];
    for (NSNumber *object in identifiers) {
      const DEIdentifier layerID = object.deIdentifierValue;
      if (DEPatchInstance *instance = [container.patchGraph findPatchWithIdentifier:layerID]) {
        [instances addObject:instance];
      }
    }

    for (DEPatchInstance *instance in instances) {
      enumerateBlock(container, canvasState, instance);
    }
  }
}

@end

NS_ASSUME_NONNULL_END
