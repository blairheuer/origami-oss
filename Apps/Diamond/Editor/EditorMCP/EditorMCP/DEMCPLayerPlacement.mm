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

#import "DEMCPLayerPlacement.h"

#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPLayerPlacement ()
- (instancetype)initWithParent:(DEIdentifier)parent
                    isTopLevel:(BOOL)isTopLevel
                         index:(NSUInteger)index NS_DESIGNATED_INITIALIZER;
@end

@implementation DEMCPLayerPlacement

- (instancetype)initWithParent:(DEIdentifier)parent isTopLevel:(BOOL)isTopLevel index:(NSUInteger)index
{
  self = [super init];
  if (self) {
    _parent = parent;
    _isTopLevel = isTopLevel;
    _index = index;
  }
  return self;
}

+ (DEMCPEditResult<DEMCPLayerPlacement *> *)placementForOperation:(NSDictionary<NSString *, id> *)operation
                                                      inContainer:(DEPatchContainer *)container
                                                              run:(DEMCPEditRun *)run
{
  DELayerHierarchy *const hierarchy = container.layerHierarchy;
  if (!hierarchy) {
    return [DEMCPEditResult resultWithErrorMessage:@"this container holds no layers."];
  }
  id const parentReference = operation[@"parent"];
  NSNumber *const index = DESafeNumber(operation[@"index"]);
  if (!parentReference || !index) {
    return [DEMCPEditResult
      resultWithErrorMessage:@"a layer needs `parent` (a layer that holds layers, or null for the top level) "
                              "and `index` (0 is the frontmost of its children)."];
  }
  if (index.doubleValue < 0 || index.doubleValue != floor(index.doubleValue)) {
    return [DEMCPEditResult resultWithErrorMessage:@"`index` is a whole number from 0 (the frontmost)."];
  }
  if (parentReference == [NSNull null]) {
    return [DEMCPEditResult resultWithValue:[[DEMCPLayerPlacement alloc] initWithParent:hierarchy.root.identifier
                                                                             isTopLevel:YES
                                                                                  index:index.unsignedIntegerValue]];
  }
  DEMCPEditResult<DEPatchInstance *> *const parentResult = [run patchForReference:parentReference
                                                                      inContainer:container];
  DEPatchInstance *const parent = parentResult.value;
  if (!parent) {
    return [DEMCPEditResult
      resultWithErrorMessage:[@"parent: " stringByAppendingString:parentResult.errorMessage ?: @"no such layer."]];
  }
  if (!parent.isLayer || ![hierarchy find:parent.identifier]) {
    return [DEMCPEditResult resultWithErrorMessage:@"parent is not a layer."];
  }
  if (![parent canContainChildLayers:run.modelController.mainLookup]) {
    return [DEMCPEditResult
      resultWithErrorMessage:
        [NSString
          stringWithFormat:@"parent %@ cannot hold layers (describe shows `canHaveChildren` for the layers that can).",
                           parent.name ?: parent.prototype]];
  }
  return [DEMCPEditResult resultWithValue:[[DEMCPLayerPlacement alloc] initWithParent:parent.identifier
                                                                           isTopLevel:NO
                                                                                index:index.unsignedIntegerValue]];
}

+ (DEMCPEditResult<NSArray<NSNumber *> *> *)layersForReferences:(nullable id)references
                                                    inContainer:(DEPatchContainer *)container
                                                            run:(DEMCPEditRun *)run
{
  NSArray *const list = DESafeArray(references);
  if (list.count == 0) {
    return [DEMCPEditResult resultWithErrorMessage:@"needs a list of layer ids."];
  }
  NSMutableOrderedSet<NSNumber *> *const identifiers = [NSMutableOrderedSet orderedSet];
  for (id reference in list) {
    DEMCPEditResult<DEPatchInstance *> *const patch = [run patchForReference:reference inContainer:container];
    DEPatchInstance *const layer = patch.value;
    if (!layer) {
      return [DEMCPEditResult resultWithErrorMessage:patch.errorMessage ?: @"no such layer."];
    }
    if (![container.layerHierarchy find:layer.identifier]) {
      return [DEMCPEditResult resultWithErrorMessage:[NSString stringWithFormat:@"%@ is not a layer.", reference]];
    }
    [identifiers addObject:@(layer.identifier)];
  }
  return [DEMCPEditResult resultWithValue:identifiers.array];
}

- (nullable NSString *)problemWithChildCount:(NSUInteger)count
{
  if (_index <= count) {
    return nil;
  }
  return [NSString
    stringWithFormat:
      @"index %lu is past the end: the parent has %lu %@, so index goes from 0 (frontmost) to %lu (backmost).",
      static_cast<unsigned long>(_index),
      static_cast<unsigned long>(count),
      count == 1 ? @"child" : @"children",
      static_cast<unsigned long>(count)];
}

@end

NS_ASSUME_NONNULL_END
