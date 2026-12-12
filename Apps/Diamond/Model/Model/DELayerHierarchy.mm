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

#import "DELayerHierarchy.h"

#import <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DELayer.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DCombinedEnumerator.h>
#import <Utils/NSArray+DAdditions.h>

#import "DELayer+Mutations.h"
#import "DELayer+Utils.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerHierarchy {
  NSSet<NSNumber *> *_cachedIdentifierSet;

  // Keep track of last seen result in hierarchy when searching layers.
  DELayer *_previousResultLayer;
}

+ (instancetype)empty
{
  static DELayerHierarchy *sEmpty = [[self alloc] initWithRoot:[[DELayer alloc] initWithIdentifier:DEIdentifierInvalid
                                                                                         sublayers:@[]
                                                                                      maskedLayers:@[]]];
  return sEmpty;
}

- (instancetype)initWithRoot:(DELayer *)root
{
  self = [super init];
  if (self) {
    _root = [root copy];
  }
  return self;
}

+ (instancetype)newWithRoot:(DELayer *)root
{
  return [[self alloc] initWithRoot:root];
}

- (instancetype)initWithTopLayers:(NSArray<DELayer *> *)topLayers
{
  return [self initWithRoot:[[DELayer alloc] initWithIdentifier:DEIdentifierInvalid
                                                      sublayers:topLayers ?: @[]
                                                   maskedLayers:@[]]];
}

- (nullable DELayer *)find:(DEIdentifier)identifier
{
  return [self _find:identifier parent:_root];
}

- (nullable DELayer *)_find:(DEIdentifier)identifier parent:(DELayer *)parent
{
  if (parent.identifier == identifier) {
    return parent;
  }
  for (DELayer *sub in parent.sublayers) {
    DELayer *found = [self _find:identifier parent:sub];
    if (found) {
      return found;
    }
  }
  for (DELayer *sub in parent.maskedLayers) {
    DELayer *found = [self _find:identifier parent:sub];
    if (found) {
      return found;
    }
  }

  return nil;
}

- (nullable DELayer *)findParentOfLayerWithIdentifier:(DEIdentifier)identifier
{
  return [self _findParentOfLayerWithIdentifier:identifier parent:_root];
}

- (nullable DELayer *)_findParentOfLayerWithIdentifier:(DEIdentifier)identifier parent:(DELayer *)parent
{
  // Is this layer the parent of the specified layer?
  for (DELayer *l in parent.sublayers) {
    if (l.identifier == identifier) {
      return parent;
    }

    // If it's a mask of the sublayer, this is also the parent.
    if ([l.maskedLayers any:^BOOL(DELayer *m) {
          return (m.identifier == identifier);
        }]) {
      return parent;
    }

    // Recurse on sublayer
    DELayer *model = [self _findParentOfLayerWithIdentifier:identifier parent:l];
    if (model) {
      return model;
    }
  }

  // Recurse on masked layers
  for (DELayer *m in parent.maskedLayers) {
    DELayer *model = [self _findParentOfLayerWithIdentifier:identifier parent:m];
    if (model) {
      return model;
    }
  }
  return nil;
}

- (nullable DELayer *)findMaskOfLayerWithIdentifier:(DEIdentifier)identifier
{
  return [self _findMaskOfLayerWithIdentifier:identifier parent:_root];
}

- (nullable DELayer *)_findMaskOfLayerWithIdentifier:(DEIdentifier)identifier parent:(DELayer *)parent
{
  // Is this layer the mask of the specified layer?
  for (DELayer *m in parent.maskedLayers) {
    if (m.identifier == identifier) {
      return parent;
    }

    // Recurse on masked layer
    DELayer *model = [self _findMaskOfLayerWithIdentifier:identifier parent:m];
    if (model) {
      return model;
    }
  }

  // Recurse on sublayers
  for (DELayer *m in parent.sublayers) {
    DELayer *model = [self _findMaskOfLayerWithIdentifier:identifier parent:m];
    if (model) {
      return model;
    }
  }
  return nil;
}

- (void)enumerateChildren:(void (^)(DELayer *_Nonnull child,
                                    DELayer *_Nonnull parent,
                                    DELayer *_Nullable maskedBy,
                                    NSUInteger level,
                                    BOOL *_Nonnull stop))visitor
{
  BOOL stop = NO;
  [self _enumerateChildrenOf:_root level:0 block:visitor stop:&stop];
}

- (void)_enumerateChildrenOf:(DELayer *)layer
                       level:(NSUInteger)level
                       block:(void (^)(DELayer *_Nonnull child,
                                       DELayer *_Nonnull parent,
                                       DELayer *_Nullable maskedBy,
                                       NSUInteger level,
                                       BOOL *_Nonnull stop))visitor
                        stop:(BOOL *)stop
{
  for (DELayer *child in layer.sublayers.reverseObjectEnumerator) {
    for (DELayer *masked in child.maskedLayers.reverseObjectEnumerator) {
      visitor(masked, layer, child, level, stop);
      if (*stop) {
        return;
      }

      [self _enumerateChildrenOf:masked level:level + 1 block:visitor stop:stop];
      if (*stop) {
        return;
      }
    }

    visitor(child, layer, nil, level, stop);
    if (*stop) {
      return;
    }

    [self _enumerateChildrenOf:child level:level + 1 block:visitor stop:stop];
    if (*stop) {
      return;
    }
  }
}

- (nullable instancetype)layerHierarchyByRemovingLayerFromMask:(DEIdentifier)maskedLayerID
{
  DELayerHierarchy *updatedLayerHierarchy = self;
  DELayer *layer = [self find:maskedLayerID];

  DELayer *mask = [self findMaskOfLayerWithIdentifier:maskedLayerID];
  if (!mask) {
    return nil;
  }

  // Remove from old location
  updatedLayerHierarchy = [updatedLayerHierarchy layerHierarchyByRemovingLayersPassingTest:^BOOL(DELayer *l) {
    return l.identifier == maskedLayerID;
  }];

  DELayer *maskParent = [updatedLayerHierarchy findParentOfLayerWithIdentifier:mask.identifier];

  if (!maskParent) {
    DEReportMustFix(@"Couldn't find a parent of layer with id:%llu", mask.identifier);
    return nil;
  }

  NSInteger maskIndexInParent =
    [maskParent.sublayers indexOfObjectPassingTest:^BOOL(DELayer *l, NSUInteger idx, BOOL *stop) {
      return (l.identifier == mask.identifier);
    }];
  if (maskIndexInParent == NSNotFound) {
    return nil;
  }

  NSMutableArray<DELayer *> *newParentSublayers = [maskParent.sublayers mutableCopy];
  // Insert this layer above the masking layer.
  [newParentSublayers insertObject:layer atIndex:maskIndexInParent + 1];
  DELayer *newParent = [DELayer modelWithIdentifier:maskParent.identifier
                                          sublayers:newParentSublayers
                                       maskedLayers:maskParent.maskedLayers];

  // Replace maskParent with updated version
  updatedLayerHierarchy = [updatedLayerHierarchy layerHierarchyByReplacingLayerWithId:newParent.identifier
                                                                            withLayer:newParent];
  return updatedLayerHierarchy;
}

- (instancetype)layerHierarchyByReplacingLayerWithId:(DEIdentifier)identifier withLayer:(DELayer *)layer
{
  DELayer *newRoot = [_root replaceLayerWithIdentifier:identifier withLayer:layer];
  return [DELayerHierarchy newWithRoot:newRoot];
}

- (instancetype)layerHierarchyByReplacingLayerWithId:(DEIdentifier)identifier withLayers:(NSArray<DELayer *> *)layers
{
  DELayer *newRoot = [_root replaceLayerWithIdentifier:identifier withLayers:layers];
  return [DELayerHierarchy newWithRoot:newRoot];
}

- (nullable instancetype)layerHierarchyByUnmaskingLayer:(DEIdentifier)maskLayerID
{
  // Update the mask to not be a mask anymore
  DELayer *mask = [self find:maskLayerID];
  DELayer *unmasked = [DELayer modelWithIdentifier:mask.identifier sublayers:mask.sublayers maskedLayers:@[]];

  // Find the mask's parent
  // Note that if C is a group with BMask masking layer B, then B
  // will have the parent C and the maskParent BMask.

  DELayer *newMaskParent;
  if (DELayer *maskParent = [self findMaskOfLayerWithIdentifier:maskLayerID]) {
    // Found in maskedLayers of a parent layer, so adjust and replace into maskedLayers.
    NSInteger maskIndexInParent = [maskParent.maskedLayers indexOfObject:mask];
    if (maskIndexInParent == NSNotFound) {
      DEReportMustFix(@"Unable to find index in parent");
      return nil;
    }

    NSMutableArray<DELayer *> *newMaskParentMaskedLayers = [maskParent.maskedLayers mutableCopy];
    [newMaskParentMaskedLayers replaceObjectAtIndex:maskIndexInParent withObject:unmasked];
    NSRange range = {(NSUInteger)(maskIndexInParent + 1), mask.maskedLayers.count};
    [newMaskParentMaskedLayers insertObjects:mask.maskedLayers atIndexes:[NSIndexSet indexSetWithIndexesInRange:range]];

    newMaskParent = [DELayer modelWithIdentifier:maskParent.identifier
                                       sublayers:maskParent.sublayers
                                    maskedLayers:newMaskParentMaskedLayers];
  } else if (DELayer *layerParent = [self findParentOfLayerWithIdentifier:maskLayerID]) {
    // If we were not in a mask, then we should be in layerParent's sublayers

    // Found in sublayers of a parent layer, so adjust and replace into sublayers.
    NSInteger maskIndexInParent = [layerParent.sublayers indexOfObject:mask];
    if (maskIndexInParent == NSNotFound) {
      DEReportMustFix(@"Unable to find index in parent");
      return nil;
    }

    NSMutableArray<DELayer *> *newMaskParentSublayers = [layerParent.sublayers mutableCopy];
    [newMaskParentSublayers replaceObjectAtIndex:maskIndexInParent withObject:unmasked];
    NSRange range = {(NSUInteger)(maskIndexInParent + 1), mask.maskedLayers.count};
    [newMaskParentSublayers insertObjects:mask.maskedLayers atIndexes:[NSIndexSet indexSetWithIndexesInRange:range]];

    newMaskParent = [DELayer modelWithIdentifier:layerParent.identifier
                                       sublayers:newMaskParentSublayers
                                    maskedLayers:layerParent.maskedLayers];
  } else {
    // Parent for layer not found, not sure what to do, so do nothing.
    return nil;
  }

  return [self layerHierarchyByReplacingLayerWithId:newMaskParent.identifier withLayer:newMaskParent];
}

- (nullable instancetype)layerHierarchyByUnmaskingLayers:(NSArray<NSNumber *> *)maskedLayers
{
  DELayerHierarchy *newLayerHierarchy = self;
  for (NSNumber *layerID in maskedLayers) {
    DELayer *mask = [self find:layerID.deIdentifierValue];
    if (mask && mask.maskedLayers.count > 0) {
      newLayerHierarchy = [newLayerHierarchy layerHierarchyByUnmaskingLayer:layerID.deIdentifierValue];
      if (!newLayerHierarchy) {
        // If one of the models can be unmasked then return nil.
        return nil;
      }
    }
  }
  return newLayerHierarchy;
}

- (instancetype)layerHierarchyByKeepingLayersPassingTest:(BOOL (^)(DELayer *model))test
{
  DELayer *newRoot = [_root modelByFilteringLayerHierarchy:test];
  if (newRoot != _root) {
    return [DELayerHierarchy newWithRoot:newRoot];
  } else {
    return self;
  }
}

- (instancetype)layerHierarchyByRemovingLayersPassingTest:(BOOL (^)(DELayer *l))shouldRemove
{
  DELayer *newRoot = [self _layerHierarchyByRemovingLayersPassingTest:shouldRemove parent:_root];
  if (newRoot != _root) {
    return [DELayerHierarchy newWithRoot:newRoot];
  } else {
    return self;
  }
}

- (DELayer *)_layerHierarchyByRemovingLayersPassingTest:(BOOL (^)(DELayer *l))shouldRemove parent:(DELayer *)parent
{
  if (!shouldRemove) {
    return nil;
  }
  if (shouldRemove(parent)) {
    return nil;
  }

  NSArray *sublayers = [parent.sublayers map:^id(DELayer *sub) {
    return [self _layerHierarchyByRemovingLayersPassingTest:shouldRemove parent:sub];
  }];

  NSArray *maskedLayers = [parent.maskedLayers map:^id(DELayer *sub) {
    return [self _layerHierarchyByRemovingLayersPassingTest:shouldRemove parent:sub];
  }];

  // See if we've actually changed anything
  if ((sublayers == parent.sublayers || [sublayers isEqualToArray:parent.sublayers]) &&
      (maskedLayers == parent.maskedLayers || [maskedLayers isEqualToArray:parent.maskedLayers])) {
    return parent;
  }

  return [DELayer modelWithIdentifier:parent.identifier sublayers:sublayers maskedLayers:maskedLayers];
}

- (nullable instancetype)layerHierarchyByTransferringSublayer:(DEIdentifier)sublayerID
                                                           to:(DEIdentifier)newParentID
                                                      atIndex:(NSUInteger)index
{
  DEReportMustFixIf(sublayerID == newParentID, @"Cannot move sublayer to itself");
  if (newParentID == _root.identifier && _root.sublayers.count > index) {
    if (_root.sublayers[index].identifier == sublayerID) {
      return self;
    }
  }

  auto sublayer = [self find:sublayerID];
  if (!sublayer) {
    DEReportMustFix(@"Sublayer was not found in the hierarchy");
    return self;
  }

  // Find the parent of the sublayer and then remove it from there.
  auto oldSource = [self findParentOfLayerWithIdentifier:sublayerID];
  if (!oldSource) {
    DEReportMustFix(@"Couldn't find a parent of layer with id:%llu", sublayerID);
    return self;
  }

  auto newSource = [oldSource modelWithSublayers:[oldSource.sublayers filter:^BOOL(DELayer *obj) {
                                return (obj.identifier != sublayerID);
                              }]];
  auto updatedLayerHierarchy = [self layerHierarchyByReplacingLayerWithId:oldSource.identifier withLayer:newSource];

  // Then find the new parent, and insert the sublayer in the corresponding index
  auto newParent = [updatedLayerHierarchy find:newParentID];
  if (!newParent) {
    DEReportMustFix(@"New Parent was not found in the hierarchy");
    return self;
  }

  auto newDestination = [newParent modelWithSublayers:[newParent.sublayers arrayByAddingObject:sublayer]];
  newDestination = [newDestination modelByMovingSublayer:sublayer.identifier toIndex:index];

  // Update the final layerHierarchy
  return [updatedLayerHierarchy layerHierarchyByReplacingLayerWithId:newParent.identifier withLayer:newDestination];
}

- (BOOL)areAnyAncestorsOfLayer:(DEIdentifier)layer inIdentifierSet:(NSSet<NSNumber *> *)identifiers
{
  // Can't contain the parent if we just have 1 identifier (and it's ourself)
  if (identifiers.count == 1 && [[identifiers anyObject] isEqual:@(layer)]) {
    return NO;
  }

  DELayer *child = [self find:layer];
  if (!child) {
    return NO;
  }

  const auto nextParent = [&](DELayer *c) { return [self findParentOfLayerWithIdentifier:c.identifier]; };

  DELayer *parent = nextParent(child);
  while (parent) {
    if ([identifiers containsObject:@(parent.identifier)]) {
      return YES;
    }
    parent = nextParent(parent);
  }
  return NO;
}

- (NSArray<NSNumber *> *)allParentsIdsOfLayer:(DEIdentifier)identifier
{
  NSMutableArray<NSNumber *> *identifiers = [NSMutableArray array];
  std::vector<DEIdentifier> path;
  _parentPathOfIdentifier(_root, identifier, path);
  for (const auto layerID : path) {
    // exclude root.
    if (layerID != _root.identifier) {
      [identifiers addObject:@(layerID)];
    }
  }
  return [identifiers copy];
}

- (nullable DELayer *)findLowestCommonAncestorOfLayersWithIds:(NSArray<NSNumber *> *)identifiers
{
  std::vector<std::vector<DEIdentifier>> paths;
  for (NSNumber *identifier in identifiers) {
    std::vector<DEIdentifier> tmpPath;
    _parentPathOfIdentifier(_root, identifier.deIdentifierValue, tmpPath);
    paths.push_back(tmpPath);
  }
  size_t minSize = _smallestVectorSize(paths);
  BOOL found = NO;
  DEIdentifier lca = DEIdentifierInvalid;

  for (NSUInteger index = 1; index < minSize; ++index) {
    if (!_vectorsEqualAtIndex(paths, index)) {
      found = YES;
      lca = paths[0][index - 1];
      break;
    }
  }

  // If it wasn't found in the loop, then the latest one is the lca
  if (!found && minSize > 0) {
    lca = paths[0][minSize - 1];
  }

  return [self find:lca];
}

- (nullable DELayer *)findHighestLayerIn:(NSArray<NSNumber *> *)layerIds
{
  __block DELayer *result = nil;
  [self enumerateChildren:^(DELayer *_Nonnull child,
                            DELayer *_Nonnull parent,
                            DELayer *_Nullable maskedBy,
                            NSUInteger level,
                            BOOL *_Nonnull stop) {
    if ([layerIds containsObject:@(child.identifier)]) {
      // Found one, so bail now
      result = child;
      *stop = YES;
    }
  }];
  return result;
}

- (nullable DELayer *)findNewSelectionAfterDeletingLayers:(NSSet<NSNumber *> *)layersToDelete
{
  return [self _helperFindNewSelectionInLayer:self.root afterDeletingLayers:layersToDelete];
}

// If this return non-nil then that means we found a deleted layer and are returning the closest sibling or the parent. If this
// returns nil, then we didn't find a deleted layer
- (nullable DELayer *)_helperFindNewSelectionInLayer:(DELayer *)layer
                                 afterDeletingLayers:(NSSet<NSNumber *> *)layersToDelete
{
  DELayer *previousLayer = nil;
  BOOL foundADeletedChild = NO;

  // Technically our masked layers are not our children, they are our siblings. However, this works pretty well for almost
  // all cases. The one bad case is when a non-masked layer is deleted, it might skip over the masked layers which look
  // like siblings and instead select the masking layer a few rows down in the layer list.
  for (DELayer *sublayer in [DCombinedEnumerator combineEnumerators:layer.sublayers, layer.maskedLayers, nil]) {
    BOOL layerIsDeleted = [layersToDelete containsObject:@(sublayer.identifier)];

    if (foundADeletedChild) {
      if (!layerIsDeleted) {
        // Sweet. This is the next sibling which has not been deleted. Return it
        return sublayer;
      } // else, keep searching forwards for an undeleted layer
    } else {
      if (layerIsDeleted) {
        if (previousLayer) {
          return previousLayer;
        }
        // If there was no previous layer we keep searching for the next sibling
        foundADeletedChild = YES;
      } else {
        previousLayer = sublayer;

        // A child of this layer may have been deleted
        if (DELayer *selectionFoundByChild = [self _helperFindNewSelectionInLayer:sublayer
                                                              afterDeletingLayers:layersToDelete]) {
          return selectionFoundByChild;
        }
      }
    }
  }
  if (foundADeletedChild && layer.identifier != DEIdentifierInvalid && layer.identifier != self.root.identifier) {
    // If we got here we found a deleted sublayer, but we didn't find any undeleted siblings.
    // Return the parent, but only if it is not the root (indicated by the identifier).
    return layer;
  }

  // Nothing deleted in this layer or in our recursive children
  return nil;
}

- (nullable DELayer *)findPrevResultAfterSelectingLayers:(NSSet<NSNumber *> *)selectedLayers
                                       usingTheseResults:(NSSet<NSNumber *> *)results
{
  _previousResultLayer = nil;
  return [self _helperFindPrevSelectionInLayer:self.root
                           afterSelectingLayer:selectedLayers
                             usingTheseResults:(NSSet<NSNumber *> *)results];
}

// If this return non-nil then that means we found a selected layer and are returning the closest result layer that is above the selected layer.
// returns nil, then we didn't find a selected layer
- (nullable DELayer *)_helperFindPrevSelectionInLayer:(DELayer *)layer
                                  afterSelectingLayer:(NSSet<NSNumber *> *)selectedLayers
                                    usingTheseResults:(NSSet<NSNumber *> *)results
{
  BOOL foundASelectedLayer = NO;

  // Technically our masked layers are not our children, they are our siblings. However, this works pretty well for almost
  // all cases. The one bad case is when a non-masked layer is selected, it might skip over the masked layers which look
  // like siblings and instead select the masking layer a few rows down in the layer list.
  for (DELayer *sublayer in [DCombinedEnumerator combineEnumerators:layer.sublayers, layer.maskedLayers, nil]) {
    const BOOL layerIsSelected = [selectedLayers containsObject:@(sublayer.identifier)];
    const BOOL layerIsResult = [results containsObject:@(sublayer.identifier)];

    if (foundASelectedLayer) {
      // Sweet. This is the previous result. Return it
      return sublayer;
    } else {
      // else, keep searching forwards for an result layer
      if (layerIsSelected) {
        if (_previousResultLayer) {
          return _previousResultLayer;
        }
        // If there was no previous layer we keep searching for the next sibling
        foundASelectedLayer = YES;
      } else {
        _previousResultLayer = layerIsResult ? sublayer : _previousResultLayer;

        // A child of this layer may have been selected
        if (DELayer *selectionFoundByChild = [self _helperFindPrevSelectionInLayer:sublayer
                                                               afterSelectingLayer:selectedLayers
                                                                 usingTheseResults:results]) {
          return _previousResultLayer;
        }
      }
    }
  }
  if (foundASelectedLayer) {
    // If we got here we found a selected sublayer, but we didn't find any unselected siblings. Return the parent
    return layer;
  }

  // Nothing selected in this layer or in our recursive children
  return nil;
}

static size_t _smallestVectorSize(const std::vector<std::vector<DEIdentifier>> &paths)
{
  size_t minSize = SIZE_MAX;
  for (const auto &path : paths) {
    if (minSize > path.size()) {
      minSize = path.size();
    }
  }
  return (minSize == SIZE_MAX) ? 0 : minSize;
}

static BOOL _vectorsEqualAtIndex(const std::vector<std::vector<DEIdentifier>> &paths, NSUInteger index)
{
  if (!paths.empty()) {
    DEIdentifier prevValue = paths[0][index];
    for (const auto &path : paths) {
      if (path[index] != prevValue) {
        return NO;
      }
    }
  }
  return YES;
}

static BOOL _parentPathOfIdentifier(DELayer *root, DEIdentifier identifier, std::vector<DEIdentifier> &path)
{
  if (root.identifier == identifier) {
    return YES;
  }

  path.push_back(root.identifier);

  for (DELayer *sub in root.sublayers) {
    if (_parentPathOfIdentifier(sub, identifier, path)) {
      return YES;
    }
  }

  for (DELayer *sub in root.maskedLayers) {
    if (_parentPathOfIdentifier(sub, identifier, path)) {
      return YES;
    }
  }

  path.pop_back();
  return NO;
}

- (NSSet<NSNumber *> *)identifierSet
{
  // This is expensive to compute and the result is always the same, since we are immutable,
  // so cache the response to return on subsequent calls.
  @synchronized(self) {
    if (_cachedIdentifierSet == nil) {
      _cachedIdentifierSet = [_root identifiersInModel];
    }
  }
  return _cachedIdentifierSet;
}

// Returns an Array of the top-level layers in the current hierarchy.
- (NSArray<NSNumber *> *)legacy_topLayerIDs
{
  if (_root.identifier != DEIdentifierInvalid) {
    return @[ @(_root.identifier) ];
  }
  NSMutableArray<NSNumber *> *result = [NSMutableArray array];
  for (DELayer *l in _root.sublayers) {
    [result addObject:@(l.identifier)];
  }
  for (DELayer *l in _root.maskedLayers) {
    [result addObject:@(l.identifier)];
  }
  return result;
}

- (NSArray<DELayer *> *)topLayers
{
  /*
   Note that we don't return root.maskedLayers. That doesn't make sense, because
   maskedLayers are *siblings* and the root has no siblings.
   */
  return _root.sublayers;
}

- (BOOL)isLayerMask:(DEIdentifier)layerId
{
  DELayer *hm = [self find:layerId];
  return hm && hm.maskedLayers.count > 0;
}

- (BOOL)isLayerMasked:(DEIdentifier)layerId
{
  __block BOOL result = NO;
  [self enumerateChildren:^(DELayer *_Nonnull child,
                            DELayer *_Nonnull parent,
                            DELayer *_Nullable maskedBy,
                            NSUInteger level,
                            BOOL *_Nonnull stop) {
    if (child.identifier == layerId) {
      result = maskedBy != nil;
      *stop = YES;
    }
  }];
  return result;
}

- (NSArray<NSNumber *> *)layerIDsInOrder:(NSArray<NSNumber *> *)layerIDs
{
  NSMutableSet<NSNumber *> *const layerIDSet = [NSMutableSet setWithArray:layerIDs];

  NSMutableArray<NSNumber *> *result = [NSMutableArray new];
  [self enumerateChildren:^(DELayer *_Nonnull child,
                            DELayer *_Nonnull parent,
                            DELayer *_Nullable maskedBy,
                            NSUInteger level,
                            BOOL *_Nonnull stop) {
    NSNumber *const identifierNumber = @(child.identifier);
    if ([layerIDSet containsObject:identifierNumber]) {
      [result addObject:identifierNumber];
      [layerIDSet removeObject:identifierNumber];
      if (layerIDSet.count == 0) {
        *stop = YES;
      }
    }
  }];
  return [result copy];
}

- (instancetype)reversed
{
  DELayer *newRoot = _layerHierarchyModelByReversing(_root);
  return [DELayerHierarchy newWithRoot:newRoot];
}

inline DELayer *_layerHierarchyModelByReversing(DELayer *layer)
{
  // No need to reverse if we have nothing to reverse.
  if ((layer.sublayers.count == 0) && (layer.maskedLayers.count == 0)) {
    return layer;
  }

  NSArray<DELayer *> *reversedSublayers = [layer.sublayers reverseMap:^DELayer *(DELayer *sublayer) {
    return _layerHierarchyModelByReversing(sublayer);
  }];

  NSArray<DELayer *> *reversedMaskedLayers = [layer.maskedLayers reverseMap:^DELayer *(DELayer *maskLayer) {
    return _layerHierarchyModelByReversing(maskLayer);
  }];

  return [[layer modelWithSublayers:reversedSublayers] modelWithMaskedLayers:reversedMaskedLayers];
}

- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map
{
  DELayer *newRoot = [self _copyOfLayer:_root byApplyingIdentifierMap:map];
  return [DELayerHierarchy newWithRoot:newRoot];
}

- (DELayer *)_copyOfLayer:(DELayer *)layer byApplyingIdentifierMap:(DEIdentifierMap)map
{
  NSArray<DELayer *> *sub = [layer.sublayers mapObjects:^id(DELayer *sublayer, NSUInteger idx, BOOL *stop) {
    return [self _copyOfLayer:sublayer byApplyingIdentifierMap:map];
  }];
  NSArray<DELayer *> *subClip = [layer.maskedLayers mapObjects:^id(DELayer *sublayer, NSUInteger idx, BOOL *stop) {
    return [self _copyOfLayer:sublayer byApplyingIdentifierMap:map];
  }];
  // At the moment, we have layers with DEIdentifierInvalid that must remain DEIdentifierInvalid, not get mapped to a new id
  DEIdentifier newId = layer.identifier != DEIdentifierInvalid ? map(layer.identifier) : DEIdentifierInvalid;
  return [DELayer modelWithIdentifier:newId sublayers:sub maskedLayers:subClip];
}

- (NSString *)recursiveDescription
{
  NSMutableString *ms = [NSMutableString string];

  [self enumerateChildren:^(DELayer *_Nonnull child,
                            DELayer *_Nonnull parent,
                            DELayer *_Nullable maskedBy,
                            NSUInteger level,
                            BOOL *_Nonnull stop) {
    for (NSUInteger i = 0; i < level; i++) {
      [ms appendString:@"-"];
    }
    BOOL isMasked = maskedBy != nil;
    [ms appendFormat:@"-%@ %@\n", isMasked ? @"v" : @"", @(child.identifier)];
  }];

  return ms;
}

#pragma mark - NSCopying

- (nonnull id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

#pragma mark - Equality and Hash

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DELayerHierarchy class]] && [self isEqualToLayerHierarchy:object];
}

- (BOOL)isEqualToLayerHierarchy:(DELayerHierarchy *)other
{
  return other && [_root isEqual:other->_root];
}

- (NSUInteger)hash
{
  return [_root hash];
}

@end

NS_ASSUME_NONNULL_END
