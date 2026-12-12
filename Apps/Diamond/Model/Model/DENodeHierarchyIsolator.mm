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

#import "DENodeHierarchyIsolator.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECommonPatches.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEValue.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DENodeHierarchyIsolator {
  DEPatchContainer *_container;
  DEPortBindingsState *_bindingsState;
  DIdentifierDictionary<DEValue *> *_values;
}

- (instancetype)initWithContainer:(DEPatchContainer *)container
                    bindingsState:(DEPortBindingsState *)bindingsState
                           values:(DIdentifierDictionary<DEValue *> *)values
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _container = container;
  _bindingsState = bindingsState;
  _values = values;

  return self;
}

/// Traverses the whole tree hierarchy recursively
/// If a node is not valid we invalidate all its parents
/// If a node has finished checking all its children and the whole subhierarchy is valid, it keeps track of that
/// and ultimately that's what is being collected by the set.
- (void)walkThroughLayerTree:(DELayer *)node
                      parent:(nullable DELayer *)parent
          validateLayerBlock:(DEHierarchyNodeStateChecker)validateLayerBlock
                        path:(NSMutableArray *)path
               trackingNodes:(NSMutableSet *)trackingNodes
{
  const BOOL isRoot = (parent == nil);
  DEHierarchyNodeState nodeState = DEHierarchyNodeStateNonImportant;
  BOOL shouldProcessNode = YES;

  if (!isRoot) {
    // get the layer
    DEPatchInstance *instance = [_container.patchGraph findPatchWithIdentifier:node.identifier];

    if (!instance) {
      DEReportMustFix(@"unexpected instance not found with id %llu", node.identifier);
      return;
    }

    // Add the current instance to the path to keep track of the location of each node.
    [path addObject:@(instance.identifier)];
    nodeState = validateLayerBlock(instance, node, parent, _container, _bindingsState, _values);

    switch (nodeState) {
      case DEHierarchyNodeStateNonImportant:
        // ignore if the node is not invalid and neither need to be tracked.
        break;
      case DEHierarchyNodeStateTracking:
        [trackingNodes addObject:@(instance.identifier)];
        break;
      case DEHierarchyNodeStateInvalid:
        // If a node is not valid remove all its parents from the set.
        for (NSNumber *identifier in path) {
          [trackingNodes removeObject:identifier];
        }
        break;
      case DEHierarchyNodeStateSkip:
        shouldProcessNode = NO;
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEHierarchyNodeState, nodeState);
        break;
    }
  }

  if (shouldProcessNode) {
    for (DELayer *layer in node.allLayers) {
      [self walkThroughLayerTree:layer
                          parent:node
              validateLayerBlock:validateLayerBlock
                            path:path
                   trackingNodes:trackingNodes];
    }
  }

  // If a parent node has finished all its descendants and its still on the set remove all its children from the set
  // we do this to keep only the top-level items.
  if (nodeState == DEHierarchyNodeStateTracking && [trackingNodes containsObject:@(node.identifier)]) {
    for (DELayer *layer in node.allLayers) {
      [trackingNodes removeObject:@(layer.identifier)];
    }
  }

  if (!isRoot) {
    // At the end update the path by popping the current node
    [path removeLastObject];
  }
}

- (NSSet<NSNumber *> *)isolatedHierarchyNodes:(DEHierarchyNodeStateChecker)validateLayerBlock
{
  NSMutableArray *path = [NSMutableArray array];
  NSMutableSet *trackingNodes = [NSMutableSet set];
  [self walkThroughLayerTree:_container.layerHierarchy.root
                      parent:nil
          validateLayerBlock:validateLayerBlock
                        path:path
               trackingNodes:trackingNodes];
  return trackingNodes;
}

@end

NS_ASSUME_NONNULL_END
