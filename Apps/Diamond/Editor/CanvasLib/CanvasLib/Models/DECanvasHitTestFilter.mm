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

#import "DECanvasHitTestFilter.h"

#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSSet+DAdditions.h>

#pragma mark - Filters

DEHitTestFilter DECanvasFilterOutFillLayers()
{
  return ^(DEIdentifier layerId, DEIdentifier builtin, NSString *prototype) {
    if ([prototype isEqualToString:DEPatchPrototypeColorFill] ||
        [prototype isEqualToString:DEPatchPrototypeGradientFill]) {
      // Filter these out
      return NO;
    }

    // Default to include
    return YES;
  };
}

#pragma mark - DECanvasHitTestLayer

// Simple object to hold some additional state that we can use to filter hit test results
// in certain contexts (e.g. we don't want to hit color fills unless you're making an interaction)
@interface DECanvasHitTestLayer : NSObject
@property (nonatomic, assign) DEIdentifier layerId;
@property (nonatomic, assign) DEIdentifier builtin;
@property (nonatomic, copy) NSString *prototype;
@end

@implementation DECanvasHitTestLayer
@end

// Make it slightly easier to pass this around
using DEHitTestMap = NSMutableDictionary<NSNumber *, NSSet<DECanvasHitTestLayer *> *>;

#pragma mark - DECanvasHitTestFilter

@implementation DECanvasHitTestFilter {
  NSArray<DECanvasStateModel *> *_canvasStates;
  DEPatchContainer *_currentContainer;
  NSSet<NSNumber *> *_lockedLayers;
  DEHitTestMap *_hitTestMap;
}

+ (instancetype)hitTestFilterForCurrentContainer:(DEPatchContainer *)currentContainer
                                    canvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
{
  DECanvasHitTestFilter *filter = [[self alloc] init];
  if (!filter) {
    return nil;
  }

  filter->_currentContainer = currentContainer;
  filter->_lockedLayers = currentContainer.editorData.lockedLayers;
  filter->_canvasStates = [canvasStates copy];

  // Pre calculate our hit test layers per artboard
  [filter _invalidateHitTestMap];

  return filter;
}

#pragma mark - Pre-calculations

- (NSSet<DECanvasHitTestLayer *> *)_hitTestResultsForRoot:(DELayer *)hierarchy
                                                    patch:(DEPatchContainer *)currentContainer
                                                artboards:(NSSet<NSNumber *> *)artboards
{
  NSMutableSet<DECanvasHitTestLayer *> *hitTestResultsForRootRoot = [NSMutableSet set];
  [self _traverseHierarchy:hierarchy
                        patch:currentContainer
                    artboards:artboards
               parentIsLocked:NO
    resultsForCurrentArtboard:hitTestResultsForRootRoot];
  return hitTestResultsForRootRoot;
}

- (void)_invalidateHitTestMap
{
  // This will build up a map of canvas state identifiers -> set of layers that are valid for selection in that artboard
  // Child states won't be included in this map so we need to look up the tree to find our root entry
  _hitTestMap = [DEHitTestMap dictionary];

  // Find out all the artboard identifiers
  NSSet<NSNumber *> *const artboardIDs = [_canvasStates mapToSet:^id(DECanvasStateModel *canvasState) {
    return @(canvasState.patchID);
  }];

  // Traverse all the layers from the extinct home state
  _hitTestMap[@0] = [self _hitTestResultsForRoot:_currentContainer.layerHierarchy.root
                                           patch:_currentContainer
                                       artboards:artboardIDs];

  // Enumerate all the root states (artboards) and map stateID -> set of layers
  for (DECanvasStateModel *canvasState in _canvasStates) {
    // Find the layer hierarchy for this tree
    DELayer *model = _currentContainer.layerHierarchy.root;
    if (canvasState.renderRootIdentifier != DEIdentifierInvalid) {
      // We need to use the cause patch as artboards are powered by sublayer containers and so we
      // need to query the children on the outside
      model = [_currentContainer.layerHierarchy find:canvasState.patchID];
    }

    _hitTestMap[@(canvasState.stateID)] = [self _hitTestResultsForRoot:model
                                                                 patch:_currentContainer
                                                             artboards:artboardIDs];
  }
}

- (void)_traverseHierarchy:(DELayer *)hierarchy
                      patch:(DEPatchContainer *)currentContainer
                  artboards:(NSSet<NSNumber *> *)artboards
             parentIsLocked:(BOOL)parentIsLocked
  resultsForCurrentArtboard:(NSMutableSet<DECanvasHitTestLayer *> *)hitTestResultsForArtboard
{
  void (^traverseSubHierarchy)(NSArray *) = ^(NSArray *children) {
    for (DELayer *subHierarchy in children) {
      // Is this a component with a sublayer container?
      DEPatchInstance *patchInstance = [currentContainer.patchGraph findPatchWithIdentifier:subHierarchy.identifier];
      if (!patchInstance) {
        continue;
      }

      // If this model is an artboard we can just skip recursion
      if ([artboards containsObject:@(patchInstance.identifier)]) {
        continue;
      }

      // Check if we are currently locked
      BOOL locked = parentIsLocked || [self->_lockedLayers containsObject:@(patchInstance.identifier)];

      // Add ourself and traverse our children. We never want to hit test screens directly so skip if this is a screen
      if (!locked && ![patchInstance isArtboard]) {
        DECanvasHitTestLayer *layer = [DECanvasHitTestLayer new];
        layer.layerId = patchInstance.identifier;
        layer.builtin = patchInstance.builtin;
        layer.prototype = patchInstance.prototype;
        [hitTestResultsForArtboard addObject:layer];
      }

      // Pass down the same set as this isn't a new artboard just a sub hierarchy of the current artboard
      [self _traverseHierarchy:subHierarchy
                            patch:currentContainer
                        artboards:artboards
                   parentIsLocked:locked
        resultsForCurrentArtboard:hitTestResultsForArtboard];
    }
  };

  // Make sure we include masked layers and sublayers!
  traverseSubHierarchy(hierarchy.sublayers);
  traverseSubHierarchy(hierarchy.maskedLayers);
}

#pragma mark - Query methods

- (NSSet<DECanvasHitTestLayer *> *)_layersAvailableToHitInState:(DEIdentifier)canvasStateID
{
  DECanvasStateModel *canvasState =
    [_canvasStates de_firstObjectPassingTest:^BOOL(DECanvasStateModel *obj, NSUInteger idx, BOOL *stop) {
      return obj.stateID == canvasStateID;
    }];
  if (!canvasState) {
    return nil;
  }

  NSSet<DECanvasHitTestLayer *> *layersForState = _hitTestMap[@(canvasState.stateID)];

  // Also append all the topLayerSet to allow interactions with those on any artboard.
  if (auto topLayerSet = _hitTestMap[@(DEIdentifierInvalid)]) {
    layersForState = [layersForState setByAddingObjectsFromSet:topLayerSet];
  }

  return layersForState;
}

- (NSSet<NSNumber *> *)layersAvailableToHitInState:(DEIdentifier)canvasState
{
  return [self layersAvailableToHitInState:canvasState excludeFilter:nil];
}

- (NSSet<NSNumber *> *)layersAvailableToHitInState:(DEIdentifier)canvasState excludeFilter:(DEHitTestFilter)filter
{
  NSSet<DECanvasHitTestLayer *> *results = [self _layersAvailableToHitInState:canvasState];

  // Filter the results
  return [results map:^id(DECanvasHitTestLayer *obj) {
    if (!filter || filter(obj.layerId, obj.builtin, obj.prototype)) {
      return @(obj.layerId);
    }
    return nil;
  }];
}

- (DERendererHitTestFilter)hitTestFilterForState:(DEIdentifier)state excludeFilter:(DEHitTestFilter)filter
{
  NSSet *availableToHit = [self layersAvailableToHitInState:state excludeFilter:filter];
  return ^(const diamond::engine::PatchIndexPath &path) {
    return [availableToHit containsObject:@(path.legacyPatchID())];
  };
}

@end
