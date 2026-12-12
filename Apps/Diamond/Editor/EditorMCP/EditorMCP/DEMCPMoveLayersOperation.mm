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

#import "DEMCPMoveLayersOperation.h"

#import <EditorLib/DEInsertionModel+LayerArrangementMutations.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPLayerPlacement.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPMoveLayersOperation

- (NSString *)name
{
  return @"moveLayers";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DELayerHierarchy *hierarchy = container.layerHierarchy;
  if (!hierarchy) {
    return @"this container holds no layers.";
  }
  DEMCPEditResult<NSArray<NSNumber *> *> *const layersResult =
    [DEMCPLayerPlacement layersForReferences:operation[@"ids"] inContainer:container run:run];
  NSArray<NSNumber *> *const layers = layersResult.value;
  if (!layers) {
    return [@"moveLayers `ids` " stringByAppendingString:layersResult.errorMessage ?: @""];
  }
  DEMCPEditResult<DEMCPLayerPlacement *> *const placementResult = [DEMCPLayerPlacement placementForOperation:operation
                                                                                                 inContainer:container
                                                                                                         run:run];
  DEMCPLayerPlacement *const placement = placementResult.value;
  if (!placement) {
    return placementResult.errorMessage;
  }
  NSSet<NSNumber *> *const moved = [NSSet setWithArray:layers];
  if (!placement.isTopLevel &&
      ([moved containsObject:@(placement.parent)] ||
       [hierarchy areAnyAncestorsOfLayer:placement.parent inIdentifierSet:moved])) {
    return @"a layer cannot move into itself or into one of its children.";
  }

  // Masked layers leave their masks first; a mask keeps the layers it masks.
  for (NSNumber *layer in layers) {
    if ([hierarchy isLayerMasked:layer.deIdentifierValue]) {
      hierarchy = [hierarchy layerHierarchyByRemovingLayerFromMask:layer.deIdentifierValue] ?: hierarchy;
    }
  }
  NSArray<DELayer *> *const movedLayers = [layers map:^id _Nullable(NSNumber *layer) {
    return [hierarchy find:layer.deIdentifierValue];
  }];
  DELayerHierarchy *const remaining = [hierarchy layerHierarchyByRemovingLayersPassingTest:^BOOL(DELayer *layer) {
    return [moved containsObject:@(layer.identifier)];
  }];
  DELayer *const parent = placement.isTopLevel ? remaining.root : [remaining find:placement.parent];
  if (!parent || movedLayers.count != layers.count) {
    return @"Origami could not find those layers in the layer list.";
  }
  if (NSString *const problem = [placement problemWithChildCount:parent.sublayers.count]) {
    return [problem stringByAppendingString:@" (Counted without the layers being moved.)"];
  }

  // Stored back to front: the slot `index` from the front, and the first layer given frontmost.
  NSMutableArray<DELayer *> *const sublayers = [parent.sublayers mutableCopy];
  [sublayers insertObjects:movedLayers.reverseObjectEnumerator.allObjects
                 atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(parent.sublayers.count - placement.index,
                                                                              movedLayers.count)]];
  DELayer *const updatedParent = [parent modelWithSublayers:sublayers];
  DELayerHierarchy *const updated = placement.isTopLevel
    ? [DELayerHierarchy newWithRoot:updatedParent]
    : [remaining layerHierarchyByReplacingLayerWithId:parent.identifier withLayer:updatedParent];
  return [run insert:[[run insertionModelForContainer:container]
                       insertionModelWithPatch:[container modelByUpdatingLayerHierarchy:updated]]];
}

@end

NS_ASSUME_NONNULL_END
