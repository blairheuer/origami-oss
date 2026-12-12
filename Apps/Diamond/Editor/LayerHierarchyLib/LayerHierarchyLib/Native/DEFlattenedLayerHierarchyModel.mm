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

#import "DEFlattenedLayerHierarchyModel.h"

#import <unordered_map>

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyEdit.h>
#import <Model/DEMainLookup.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Enumerate.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <DiamondPreferences/DEPreferences.h>

@interface DEFlattenedLayerHierarchyLayer ()
@property (nonatomic, assign) NSUInteger actualSublayersCount;
@end

@implementation DEFlattenedLayerHierarchyLayer

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _identifier = @(identifier);
  _sublayers = [NSMutableArray array];
  _maskedLayers = [NSMutableArray array];
  _actualSublayersCount = 0;

  return self;
}

- (BOOL)isMask
{
  return _maskedLayers.count > 0;
}

- (BOOL)isEqual:(id)object
{
  if (![object isKindOfClass:[self class]]) {
    return NO;
  }
  return (self.identifier.deIdentifierValue == [[(__typeof__(self))object identifier] deIdentifierValue]);
}

- (NSUInteger)hash
{
  return self.identifier.deIdentifierValue;
}

#pragma mark - Utilities

- (void)enumerateChildren:(void (^)(DEFlattenedLayerHierarchyLayer *_Nonnull child,
                                    DEFlattenedLayerHierarchyLayer *_Nonnull parent,
                                    DEFlattenedLayerHierarchyLayer *_Nullable maskedBy,
                                    BOOL *_Nonnull stop))visitor
{
  BOOL stop = NO;
  [self _enumerateChildrenHelper:visitor stop:&stop];
}

- (void)_enumerateChildrenHelper:(void (^)(DEFlattenedLayerHierarchyLayer *_Nonnull child,
                                           DEFlattenedLayerHierarchyLayer *_Nonnull parent,
                                           DEFlattenedLayerHierarchyLayer *_Nullable maskedBy,
                                           BOOL *_Nonnull stop))visitor
                            stop:(BOOL *)stop
{
  // This is all borrowed from DELayer (Utils).
  for (DEFlattenedLayerHierarchyLayer *child in self.sublayers) {
    visitor(child, self, nil, stop);
    if (*stop) {
      return;
    }

    // Recurse
    [child _enumerateChildrenHelper:visitor stop:stop];
    if (*stop) {
      return;
    }

    for (DEFlattenedLayerHierarchyLayer *masked in child.maskedLayers) {
      visitor(masked, self, child, stop);
      if (*stop) {
        return;
      }

      // Recurse
      [masked _enumerateChildrenHelper:visitor stop:stop];
      if (*stop) {
        return;
      }
    }
  }
}

@end

@implementation DEFlattenedLayerHierarchyModel {
  NSMutableDictionary<NSNumber *, DEFlattenedLayerHierarchyLayer *> *_layers;
  DELayerHierarchy *_originalNotReversedLayerHierarchy;
  DELayerHierarchy *_reversedLayerHierarchy;
}

- (instancetype)initWithLayerHierarchyModel:(DELayerHierarchy *)layerHierarchy
                                 patchGraph:(DEPatchGraph *)patchGraph
                               lockedLayers:(NSSet<NSNumber *> *)lockedLayers
                                 mainLookup:(id<DEMainLookup>)mainLookup
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _originalNotReversedLayerHierarchy = layerHierarchy;
  _reversedLayerHierarchy = [layerHierarchy reversed];

  _layers = [NSMutableDictionary dictionary];

  _layer = _layerFromLayerHierarchy(_reversedLayerHierarchy.root,
                                    _layers,
                                    patchGraph,
                                    lockedLayers,
                                    DEPreferences.showPatchAndPortIdentifiers,
                                    nil,
                                    nil,
                                    mainLookup);

  return self;
}

+ (instancetype)empty
{
  return [[DEFlattenedLayerHierarchyModel alloc] initWithLayerHierarchyModel:[DELayerHierarchy empty]
                                                                  patchGraph:[DEPatchGraph empty]
                                                                lockedLayers:[NSSet set]
                                                                  mainLookup:nil];
}

- (nullable DEFlattenedLayerHierarchyLayer *)layerWithIdentifier:(NSNumber *)layerIdentifier
{
  return _layers[layerIdentifier];
}

- (NSArray<DEFlattenedLayerHierarchyLayer *> *)layersWithPrototypes:(NSSet<NSString *> *)prototypes
{
  NSMutableArray<DEFlattenedLayerHierarchyLayer *> *foundLayers = [NSMutableArray array];
  for (DEFlattenedLayerHierarchyLayer *layer in _layers.allValues) {
    if ([prototypes containsObject:layer.patch.prototype]) {
      [foundLayers addObject:layer];
    }
  }

  return [foundLayers copy];
}

- (DELayerHierarchy *)layerHierarchy
{
  // Reversing the layer hierarchy is expensive for large hierarchies.
  if (!_reversedLayerHierarchy) {
    _reversedLayerHierarchy = [_originalNotReversedLayerHierarchy reversed];
  }
  return _reversedLayerHierarchy;
}

inline DEFlattenedLayerHierarchyLayer *
_layerFromLayerHierarchy(DELayer *layerHierarchy,
                         NSMutableDictionary<NSNumber *, DEFlattenedLayerHierarchyLayer *> *layerLookupTable,
                         DEPatchGraph *patchGraph,
                         NSSet<NSNumber *> *lockedLayers,
                         BOOL showDebugInfo,
                         DEFlattenedLayerHierarchyLayer *_Nullable parent,
                         DEFlattenedLayerHierarchyLayer *_Nullable maskingLayer,
                         id<DEMainLookup> mainLookup)
{
  DEFlattenedLayerHierarchyLayer *layer =
    [[DEFlattenedLayerHierarchyLayer alloc] initWithIdentifier:layerHierarchy.identifier];
  layer.parent = parent;
  layer.maskingLayer = maskingLayer;
  layer.hasMask = (maskingLayer != nil);
  layer.locked = [lockedLayers containsObject:@(layerHierarchy.identifier)];
  layer.patch = [patchGraph findPatchWithIdentifier:layerHierarchy.identifier];
  layer.canContainChildLayers = [layer.patch canContainChildLayers:mainLookup];
  layer.shouldContainVirtualSublayer = [layer.patch shouldContainVirtualSublayer];
  layer.showDebugInfo = showDebugInfo;

  for (DELayer *sublayerHierarchy in layerHierarchy.sublayers) {
    DEFlattenedLayerHierarchyLayer *sublayer = _layerFromLayerHierarchy(
      sublayerHierarchy, layerLookupTable, patchGraph, lockedLayers, showDebugInfo, layer, nil, mainLookup);

    for (DELayer *maskedLayerHierarchy in sublayerHierarchy.maskedLayers) {
      DEFlattenedLayerHierarchyLayer *maskedLayer = _layerFromLayerHierarchy(
        maskedLayerHierarchy, layerLookupTable, patchGraph, lockedLayers, showDebugInfo, layer, sublayer, mainLookup);
      [sublayer.maskedLayers addObject:maskedLayer];

      [layer.sublayers addObject:maskedLayer];
    }
    layer.actualSublayersCount += 1;
    [layer.sublayers addObject:sublayer];
  }

  layerLookupTable[layer.identifier] = layer;

  return layer;
}

@end

@implementation DEFlattenedLayerHierarchyModel (Mutations)
- (void)applyEditScript:(NSArray<DELayerHierarchyEdit *> *)editScript
   withCurrentContainer:(DEPatchContainer *)currentContainer
             mainLookup:(id<DEMainLookup>)mainLookup
                   each:(void (^)(DELayerHierarchyEdit *))eachBlock
{
  _originalNotReversedLayerHierarchy = currentContainer.layerHierarchy;
  // Invalidate the reversed layer hierarchy, it will be computed lazily when needed.
  _reversedLayerHierarchy = nil;

  for (DELayerHierarchyEdit *edit in editScript) {
    [edit
      matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
        DEFlattenedLayerHierarchyLayer *inserting =
          [[DEFlattenedLayerHierarchyLayer alloc] initWithIdentifier:node.identifier];
        inserting.showDebugInfo = DEPreferences.showPatchAndPortIdentifiers;
        DELayerHierarchyEdit *transformedInsert = [self _handleInsert:[self _insertFromEdit:edit] inserting:inserting];
        DEFlattenedLayerHierarchyLayer *inserted = self->_layers[@(node.identifier)];
        inserted.patch = [currentContainer.patchGraph findPatchWithIdentifier:node.identifier];
        inserted.canContainChildLayers = [inserted.patch canContainChildLayers:mainLookup];
        inserted.shouldContainVirtualSublayer = [inserted.patch shouldContainVirtualSublayer];
        eachBlock(transformedInsert);

        [self _updateMask:inserted.maskingLayer ifMaskedCountBecame:1 each:eachBlock];
      }
      update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
        // n/a
      }
      delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
        DEFlattenedLayerHierarchyLayer *deleting = self->_layers[@(node)];
        DEFlattenedLayerHierarchyLayer *masking = deleting.maskingLayer;

        DELayerHierarchyEdit *transformedDelete = [self _handleDelete:[self _deleteFromEdit:edit]];
        eachBlock(transformedDelete);

        [self _updateMask:masking ifMaskedCountBecame:0 each:eachBlock];
      }
      move:^(DEIdentifier node,
             DEIdentifier fromParent,
             NSUInteger fromIndex,
             BOOL fromMaskedLayers,
             DEIdentifier toParent,
             NSUInteger toIndex,
             BOOL toMaskedLayers) {
        DEFlattenedLayerHierarchyLayer *moving = self->_layers[@(node)];
        DEFlattenedLayerHierarchyLayer *maskingBefore = moving.maskingLayer;

        // we handle a move operation by simulating a Delete and an Insert
        DELayerHierarchyEdit *remove = [self _handleDelete: {node, fromParent, fromIndex, fromMaskedLayers}];
        DELayer *dummy = [[DELayer alloc] initWithIdentifier:node sublayers:@[] maskedLayers:@[]];
        DELayerHierarchyEdit *insert = [self _handleInsert: {dummy, toParent, toIndex, toMaskedLayers}
                                                 inserting:moving];
        DELayerHierarchyEdit *transformedMove = [self _mergeDelete:remove withInsertion:insert];
        eachBlock(transformedMove);

        // Move Masked Layers along if any
        if (moving.isMask) {
          DEMoveEdit mov = [self _moveFromEdit:transformedMove];
          [self _movedMaskedLayersAlong:mov each:eachBlock];
        }

        // Update the Masking Layers if necessary
        DEFlattenedLayerHierarchyLayer *maskingAfter = moving.maskingLayer;
        if (maskingBefore != maskingAfter) {
          [self _updateMask:maskingBefore ifMaskedCountBecame:0 each:eachBlock];
          [self _updateMask:maskingAfter ifMaskedCountBecame:1 each:eachBlock];
        }
      }];
  }
}

struct DEInsertEdit {
  DELayer *node;
  DEIdentifier intoParent;
  NSUInteger atIndex;
  BOOL intoMaskedLayers;
};

struct DEDeleteEdit {
  DEIdentifier node;
  DEIdentifier fromParent;
  NSUInteger fromIndex;
  BOOL fromMaskedLayers;
};

struct DEMoveEdit {
  DEIdentifier node;
  DEIdentifier fromParent;
  NSUInteger fromIndex;
  BOOL fromMaskedLayers;
  DEIdentifier toParent;
  NSUInteger toIndex;
  BOOL toMaskedLayers;
};

- (DEInsertEdit)_insertFromEdit:(DELayerHierarchyEdit *)edit
{
  __block DEInsertEdit result;
  [edit
    matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
      result.node = node;
      result.intoParent = intoParent;
      result.atIndex = atIndex;
      result.intoMaskedLayers = intoMaskedLayers;
    }
    update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
      // n/a
    }
    delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
      // n/a
    }
    move:^(DEIdentifier node,
           DEIdentifier fromParent,
           NSUInteger fromIndex,
           BOOL fromMaskedLayers,
           DEIdentifier toParent,
           NSUInteger toIndex,
           BOOL toMaskedLayers) {
      // n/a
    }];
  return result;
}

- (DEDeleteEdit)_deleteFromEdit:(DELayerHierarchyEdit *)edit
{
  __block DEDeleteEdit result;
  [edit
    matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
      // n/a
    }
    update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
      // n/a
    }
    delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
      result.node = node;
      result.fromParent = fromParent;
      result.fromIndex = fromIndex;
      result.fromMaskedLayers = fromMaskedLayers;
    }
    move:^(DEIdentifier node,
           DEIdentifier fromParent,
           NSUInteger fromIndex,
           BOOL fromMaskedLayers,
           DEIdentifier toParent,
           NSUInteger toIndex,
           BOOL toMaskedLayers) {
      // n/a
    }];
  return result;
}

- (DEMoveEdit)_moveFromEdit:(DELayerHierarchyEdit *)edit
{
  __block DEMoveEdit result;
  [edit
    matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
      // n/a
    }
    update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
      // n/a
    }
    delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
      // n/a
    }
    move:^(DEIdentifier node,
           DEIdentifier fromParent,
           NSUInteger fromIndex,
           BOOL fromMaskedLayers,
           DEIdentifier toParent,
           NSUInteger toIndex,
           BOOL toMaskedLayers) {
      result.node = node;
      result.fromParent = fromParent;
      result.fromIndex = fromIndex;
      result.fromMaskedLayers = fromMaskedLayers;
      result.toParent = toParent;
      result.toIndex = toIndex;
      result.toMaskedLayers = toMaskedLayers;
    }];
  return result;
}

- (DELayerHierarchyEdit *)_handleInsert:(const DEInsertEdit &)insert
                              inserting:(DEFlattenedLayerHierarchyLayer *)inserting
{
  DEFlattenedLayerHierarchyLayer *parent = [self layerWithIdentifier:@(insert.intoParent)];

  NSUInteger destinationArrayCount = insert.intoMaskedLayers ? parent.maskedLayers.count : parent.actualSublayersCount;
  NSUInteger reversedIndex = destinationArrayCount - insert.atIndex;
  if (insert.intoMaskedLayers) {
    inserting.maskingLayer = parent;
    inserting.hasMask = YES;
    [parent.maskedLayers insertObject:inserting atIndex:reversedIndex];

    DEFlattenedLayerHierarchyLayer *maskingLayer = parent;
    parent = parent.parent;
    NSUInteger indexOfMaskingLayer =
      [parent.sublayers indexOfObjectPassingTest:^BOOL(
                          DEFlattenedLayerHierarchyLayer *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
        return [obj.identifier isEqualToNumber:maskingLayer.identifier];
      }];
    reversedIndex = indexOfMaskingLayer - insert.atIndex;
  } else {
    inserting.maskingLayer = nil;
    inserting.hasMask = NO;
    parent.actualSublayersCount += 1;
    // if we are trying to insert at zero, that index is correct
    // otherwise, we need to account for the mixed-in masked layers
    if (reversedIndex != 0) {
      // we start from the back
      NSUInteger fixedIndex = parent.sublayers.count;
      // this is the number of actual sublayers we need to skip
      NSUInteger sublayersToSkip = insert.atIndex;
      while (sublayersToSkip > 0) {
        fixedIndex--; // for the layer
        fixedIndex -= parent.sublayers[fixedIndex].maskedLayers.count; // skip all the maskedLayers
        sublayersToSkip--;
      }
      reversedIndex = fixedIndex;
    }
  }

  inserting.parent = parent;

  [parent.sublayers insertObject:inserting atIndex:reversedIndex];

  self->_layers[inserting.identifier] = inserting;

  return [DELayerHierarchyEdit insertWithNode:insert.node
                                   intoParent:parent.identifier.deIdentifierValue
                                      atIndex:reversedIndex
                             intoMaskedLayers:insert.intoMaskedLayers];
}

- (DELayerHierarchyEdit *)_handleDelete:(const DEDeleteEdit &)del
{
  // We only delete layers that have no sublayers or masked layers, therefore
  // we don't have to worry about deleting its children first

  DEFlattenedLayerHierarchyLayer *parent = [self layerWithIdentifier:@(del.fromParent)];

  if (del.fromMaskedLayers) {
    [parent.maskedLayers removeObjectAtIndex:parent.maskedLayers.count - del.fromIndex - 1];
    parent = parent.parent;
  } else {
    parent.actualSublayersCount -= 1;
  }

  const NSUInteger fixedIndex = [parent.sublayers
    indexOfObjectPassingTest:^BOOL(DEFlattenedLayerHierarchyLayer *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      return obj.identifier.deIdentifierValue == del.node;
    }];
  if (fixedIndex == NSNotFound) {
    DEReportMustFix(@"Unable to find index of layer to delete. Layer list may be out of sync.");
    return nil;
  }

  DEFlattenedLayerHierarchyLayer *removing = parent.sublayers[fixedIndex];
  removing.parent = nil;

  [parent.sublayers removeObjectAtIndex:fixedIndex];

  [self->_layers removeObjectForKey:@(del.node)];

  return [DELayerHierarchyEdit deleteWithNode:del.node
                                   fromParent:parent.identifier.deIdentifierValue
                                    fromIndex:fixedIndex
                             fromMaskedLayers:del.fromMaskedLayers];
}

- (DELayerHierarchyEdit *)_mergeDelete:(DELayerHierarchyEdit *)deletion withInsertion:(DELayerHierarchyEdit *)insertion
{
  DEDeleteEdit del = [self _deleteFromEdit:deletion];
  DEInsertEdit ins = [self _insertFromEdit:insertion];
  return [DELayerHierarchyEdit moveWithNode:del.node
                                 fromParent:del.fromParent
                                  fromIndex:del.fromIndex
                           fromMaskedLayers:del.fromMaskedLayers
                                   toParent:ins.intoParent
                                    toIndex:ins.atIndex
                             toMaskedLayers:ins.intoMaskedLayers];
}

// After a mask has been moved, this method moves all of its masked layers
- (void)_movedMaskedLayersAlong:(DEMoveEdit)mov each:(void (^)(DELayerHierarchyEdit *))eachBlock
{
  DEFlattenedLayerHierarchyLayer *moving = self->_layers[@(mov.node)];

  NSUInteger i = 0;
  for (DEFlattenedLayerHierarchyLayer *maskedLayer in [moving.maskedLayers reverseObjectEnumerator]) {
    DEFlattenedLayerHierarchyLayer *from = [self layerWithIdentifier:@(mov.fromParent)];
    DEFlattenedLayerHierarchyLayer *to = [self layerWithIdentifier:@(mov.toParent)];

    BOOL sameParent = mov.fromParent == mov.toParent;
    BOOL movedToLowerIndex = mov.toIndex < mov.fromIndex;
    NSUInteger fromAdjustment = 1;
    NSUInteger toAdjustment = 1;
    if (sameParent) {
      fromAdjustment = (movedToLowerIndex) ? 0 : i + 1;
      toAdjustment = i + 1;
    } else {
      fromAdjustment = i + 1;
      toAdjustment = 0;
    }
    NSUInteger maskedLayerFromIndex = mov.fromIndex - fromAdjustment;
    NSUInteger maskedLayerToIndex = mov.toIndex == 0 ? 0 : mov.toIndex - toAdjustment;
    [from.sublayers removeObjectAtIndex:maskedLayerFromIndex];
    [to.sublayers insertObject:maskedLayer atIndex:maskedLayerToIndex];
    maskedLayer.parent = to;

    DELayerHierarchyEdit *move = [DELayerHierarchyEdit moveWithNode:maskedLayer.identifier.deIdentifierValue
                                                         fromParent:mov.fromParent
                                                          fromIndex:maskedLayerFromIndex
                                                   fromMaskedLayers:YES
                                                           toParent:mov.toParent
                                                            toIndex:maskedLayerToIndex
                                                     toMaskedLayers:YES];
    eachBlock(move);
    i++;
  }
}

- (void)_updateMask:(DEFlattenedLayerHierarchyLayer *)mask
  ifMaskedCountBecame:(NSUInteger)newMaskedCount
                 each:(void (^)(DELayerHierarchyEdit *))eachBlock
{
  if (!mask) {
    return;
  }

  // if we added a mask to a layer and it it's first
  // or we remove the last masked layer from it
  // we update the masking layer too
  if (mask && mask.maskedLayers.count == newMaskedCount) {
    // we don't compute the index of the masking layer because we don't need it
    // if we ever do, a simple indexOfObjectPassingTest will do
    NSUInteger indexOfMaskingLayer = NSNotFound;
    eachBlock([DELayerHierarchyEdit updateWithNode:mask.identifier.deIdentifierValue
                                          inParent:mask.parent.identifier.deIdentifierValue
                                           atIndex:indexOfMaskingLayer
                                    inMaskedLayers:mask.hasMask]);
  }
}

@end
