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

#import "DEPatchContainer+Debug.h"

#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchContainer (Debug)

- (BOOL)hasInvalidLayerHierarchy
{
  // If our layer hierarchy is nil but we have at least one sublayer of type DEPatchTypeLayer
  // then we can assume this is broken
  if (self.layerHierarchy.root.sublayers.count == 0) {
    // Check to see if we have subpatches that are layers
    for (DEPatchInstance *sub in self.patchGraph.patches) {
      if (sub.type == DEPatchTypeLayer) {
        return YES;
      }
    }
  }
  return NO;
}

- (instancetype)modelByRestoringInvalidLayerHierarchy
{
  // Build up a new layer hierarchy with all the sublayers of type DEPatchTypeLayer
  // This won't restore the entire structure but will at least re-expose the layers to the user
  NSArray<DELayer *> *childModels = [self.patchGraph.patches map:^id(DEPatchInstance *obj) {
    if (obj.type == DEPatchTypeLayer) {
      return [[DELayer alloc] initWithIdentifier:obj.identifier sublayers:@[] maskedLayers:@[]];
    }
    // Skip patches
    return nil;
  }];

  DELayer *newHierarchy = [[DELayer alloc] initWithIdentifier:self.identifier sublayers:childModels maskedLayers:@[]];
  return [self modelByUpdatingLayerHierarchyRoot:newHierarchy];
}

@end
