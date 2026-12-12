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

#import "DTreeUtils.h"

#import <DEReportObjC/DEReportObjC.h>

#import "DIndexedStack.h"
#import "NSArray+DAdditions.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DTreeUtils

+ (NSArray<__kindof id<DTreeProtocol>> *)arrayFromTree:(id<DTreeProtocol>)t traversal:(DTreeTraversal)traversal
{
  __block NSMutableArray<id<DTreeProtocol>> *m = [NSMutableArray array];
  [self.class enumerateNode:t
                  traversal:traversal
                 usingBlock:^(id<DTreeProtocol> node) {
                   [m addObject:node];
                 }];
  return m.count ? m : nil;
}

+ (void)enumerateNode:(id<DTreeProtocol>)root
            traversal:(DTreeTraversal)traversal
           usingBlock:(void (^_Nonnull)(id<DTreeProtocol> node))block
{
  if (root) {
    block(root);
    for (id<DTreeProtocol> child in root.children) {
      [self.class enumerateNode:child traversal:traversal usingBlock:block];
    }
  }
}

/*
 This method does a DFS traversal on the tree.
 On this traversal It keeps a Stack of the visited parents + the index position of each of the parents using DIndexedStack.
 Then when we find out a repeated key on the nodes we append the index path to that node.
 */
static void _recursivelyFindCycles(id<DTreeProtocol> node,
                                   NSInteger index,
                                   DIndexedStack *stack,
                                   NSMutableSet<NSIndexPath *> *paths)
{
  BOOL isSeen = [stack contains:node.key];

  if (node.children.count == 0 && !isSeen) {
    return;
  }

  [stack push:node.key withIndex:index];

  if (isSeen) {
    [paths addObject:stack.indexPath];
  }

  for (NSUInteger i = 0; i < node.children.count; i++) {
    id<DTreeProtocol> obj = node.children[i];
    _recursivelyFindCycles(obj, i, stack, paths);
  }

  [stack pop];
}

+ (NSSet<NSIndexPath *> *)pathsOfCircularDependencies:(id<DTreeProtocol>)t
{
  NSMutableSet<NSIndexPath *> *paths = [NSMutableSet set];
  DIndexedStack *stack = [DIndexedStack new];
  _recursivelyFindCycles(t, 0, stack, paths);
  return paths;
}

+ (NSArray<id> *)nodesInTree:(id<DTreeProtocol>)root byIndexPath:(NSIndexPath *)indexPath
{
  if (indexPath.length < 2 || [indexPath indexAtPosition:0] != 0) {
    DEReportWarning(
      @"Parameter indexPath should have at least two elements, as it expects the first element to be always 0");
    return @[];
  }

  // This list when valid, will always include root.
  NSMutableArray<id<DTreeProtocol>> *list = [NSMutableArray array];
  [list addObject:root];

  id<DTreeProtocol> node = root;

  for (NSUInteger i = 1; i < indexPath.length; i++) {
    NSUInteger idx = [indexPath indexAtPosition:i];
    if (idx >= node.children.count) {
      return @[];
    }

    node = node.children[idx];
    [list addObject:node];
  }

  return list;
}

static id<DTreeProtocol>
_updateParentWithUpdatedNode(id<DTreeProtocol> parent, id<DTreeProtocol> updatedNode, NSUInteger idx)
{
  NSArray<id<DTreeProtocol>> *newNodes =
    [parent.children mapObjects:^id(id object, NSUInteger index, __unused BOOL *stop) {
      if (index == idx) {
        return updatedNode;
      }
      return object;
    }];

  return [parent treeWithChildren:newNodes];
}

+ (nullable id<DTreeProtocol>)updateTree:(id<DTreeProtocol>)root
                         nodeAtIndexPath:(NSIndexPath *)path
                       withUpdatingBlock:(id (^)(id<DTreeProtocol> oldNode))updatingBlock
{
  NSArray<id<DTreeProtocol>> *nodeList = [DTreeUtils nodesInTree:root byIndexPath:path];
  if (nodeList.count <= 1) {
    DECReportMustFix(@"Couldn't get the nodes from the path %@, this is likely a bad bug.", path);
    return nil;
  }

  id<DTreeProtocol> updatedNode = updatingBlock(nodeList.lastObject);

  for (NSInteger i = nodeList.count - 2; i >= 0; i--) {
    id<DTreeProtocol> parent = nodeList[i];
    NSUInteger idx = [path indexAtPosition:i + 1];
    updatedNode = _updateParentWithUpdatedNode(parent, updatedNode, idx);
  }
  return updatedNode;
}

@end

NS_ASSUME_NONNULL_END
