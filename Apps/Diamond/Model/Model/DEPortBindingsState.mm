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

#import "DEPortBindingsState.h"

#import <map>
#import <vector>

#import <unordered_set>

#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingReadWriteInfo.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPortBindingsState {
  // LayerId -> layer PortID -> PortBindingModel
  NSDictionary<NSNumber *, NSDictionary<NSNumber *, DEPortBindingModel *> *> *_bindingModelsByLayerId;
  NSSet<NSNumber *> *_canvasArtboardIdentifiers;
  DEPatchContainer *_currentContainer;
}

+ (instancetype)bindingsStateForCurrentContainer:(DEPatchContainer *)currentContainer
                                    canvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                                oldBindingsState:(nullable DEPortBindingsState *)oldState
{
  // Nothing has changed so we can just return the old bindings state
  if (oldState && [currentContainer isEqual:oldState->_currentContainer]) {
    return oldState;
  }

  // Prepare the new binding info!
  NSDictionary<NSNumber *, NSDictionary<NSNumber *, DEPortBindingModel *> *> *oldBindingModels =
    oldState ? oldState->_bindingModelsByLayerId : nil;

  NSMutableDictionary<NSNumber *, NSDictionary<NSNumber *, DEPortBindingModel *> *> *newBindingModels =
    [NSMutableDictionary dictionary];

  /*
   Basic algorithm for building up port bindings:
   - We traverse all layer patches in the current container
   - For each layer we see what's connected to each input
   - If something is connected we then walk backwards from the layer port
   - While doing this we build up a map of <State Identifier, DEPatchInstance>
   - If we encounter a hidden vector we traverse all connected components
   - In this case this binding is NOT a whole port binding
   */

  // Enumerate all layer patches
  for (DEPatchInstance *subpatch in currentContainer.patchGraph.patches) {
    // Skip non-layer patches
    if (subpatch.type != DEPatchTypeLayer) {
      continue;
    }

    // Get the old binding state for this layer
    NSMutableDictionary<NSNumber *, DEPortBindingModel *> *newLayerBindings = [NSMutableDictionary dictionary];

    // Enumerate ports
    for (DEPortModel *layerPort in subpatch.inputs) {
      // Keep track of new/old bindings
      DEPortBindingModel *newBindingModel = [DEPortBindingModel modelWithLayerPort:layerPort
                                                                        layerPatch:subpatch
                                                                       onContainer:currentContainer];

      if (newBindingModel) {
        newLayerBindings[@(layerPort.identifier)] = newBindingModel;
      }
    }

    // Map by patch identifier
    if (newLayerBindings.count > 0) {
      newBindingModels[@(subpatch.identifier)] = newLayerBindings;
    }
  }

  // Only update binding models if it has actually changed.
  if ([oldBindingModels isEqualToDictionary:newBindingModels]) {
    return oldState;
  }

  // Return our new state!
  DEPortBindingsState *state = [DEPortBindingsState new];
  state->_bindingModelsByLayerId = newBindingModels;
  state->_currentContainer = currentContainer;
  state->_canvasArtboardIdentifiers = [canvasStates mapToSet:^id(DECanvasStateModel *obj) {
    return @(obj.stateID);
  }];
  return state;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

#pragma mark - Equality

- (BOOL)isEqual:(id)object
{
  return ([object isKindOfClass:self.class] && [self isEqualToBindingsState:object]);
}

- (BOOL)isEqualToBindingsState:(DEPortBindingsState *)other
{
  if (self == other) {
    return true;
  }

  return (_bindingModelsByLayerId == other->_bindingModelsByLayerId ||
          [_bindingModelsByLayerId isEqualToDictionary:other->_bindingModelsByLayerId]) &&
    [_currentContainer isEqual:other->_currentContainer];
}

#pragma mark - Binding Queries

- (NSArray<NSNumber *> *)layersWithBindings
{
  NSMutableSet<NSNumber *> *layers = [NSMutableSet set];
  for (NSNumber *n in _bindingModelsByLayerId) {
    NSDictionary<NSNumber *, DEPortBindingModel *> *bindingsForLayer = _bindingModelsByLayerId[n];
    if (bindingsForLayer.count > 0) {
      [layers addObject:n];
    }
  }
  return layers.allObjects;
}

- (NSArray<DEPortBindingModel *> *)bindingsForLayerPatch:(DEIdentifier)layerPatchId
{
  NSDictionary<NSNumber *, DEPortBindingModel *> *layerDictionary = _bindingModelsByLayerId[@(layerPatchId)];
  return layerDictionary.allValues;
}

- (nullable DEPortBindingModel *)bindingForLayerPort:(DEIdentifier)layerPortId onPatch:(DEIdentifier)layerPatchId
{
  return _bindingModelsByLayerId[@(layerPatchId)][@(layerPortId)];
}

- (BOOL)binding:(DEPortBindingModel *)binding hasActiveValueForWholePortInCanvasState:(DEIdentifier)state
{
  if ([_canvasArtboardIdentifiers containsObject:@(state)]) {
    return [self binding:binding hasActiveValueForWholePortInArtboards:_canvasArtboardIdentifiers];
  }
  return binding.isBoundToEntirePort;
}

- (BOOL)binding:(DEPortBindingModel *)binding
  hasActiveValueForWholePortInArtboards:(NSSet<NSNumber *> *)artboardIdentifiers
{
  return [binding isBoundToEntirePort];
}

- (BOOL)binding:(DEPortBindingModel *)binding
  hasActiveValueForComponent:(NSUInteger)component
               inCanvasState:(DEIdentifier)state
{
  if ([_canvasArtboardIdentifiers containsObject:@(state)]) {
    return [self binding:binding hasActiveValueForComponent:component inArtboards:_canvasArtboardIdentifiers];
  }
  return !binding.isBoundToEntirePort && [binding componentBound:component];
}

- (BOOL)binding:(DEPortBindingModel *)binding
  hasActiveValueForComponent:(NSUInteger)component
                 inArtboards:(NSSet<NSNumber *> *)artboardIdentifiers
{
  return [binding componentBound:component];
}

@end
