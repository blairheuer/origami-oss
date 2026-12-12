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

#import "DELayerHierarchyDiff.h"

#import <deque>
#import <vector>

#import <Model/DELayer.h>
#import <Model/DELayerHierarchyEdit.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/container/F14Map.h>
#import <folly/container/F14Set.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DELayerHierarchyTraversalNext) {
  DELayerHierarchyTraversalProceed,
  DELayerHierarchyTraversalSkipChildren,
};

@interface DELayer (Traversal)

- (void)bfsForEach:
  (DELayerHierarchyTraversalNext (^)(DELayer *node, DELayer *_Nullable parent, NSUInteger index, BOOL inMask))block;
@end

@implementation DELayer (Traversal)

- (void)bfsForEach:
  (DELayerHierarchyTraversalNext (^)(DELayer *node, DELayer *_Nullable parent, NSUInteger index, BOOL inMask))block
{
  std::deque<std::tuple<DELayer *, DELayer *, NSUInteger, BOOL>> q;
  q.emplace_back(self, nil, 0, NO);
  while (!q.empty()) {
    DELayer *node;
    DELayer *_Nullable parent;
    NSUInteger index;
    BOOL inMask;
    std::tie(node, parent, index, inMask) = q.front();
    q.pop_front();

    DELayerHierarchyTraversalNext next = block(node, parent, index, inMask);

    if (next == DELayerHierarchyTraversalProceed) {
      NSUInteger i = 0;
      for (DELayer *sublayer in node.sublayers) {
        q.emplace_back(sublayer, node, i, NO);
        i++;
      }

      i = 0;
      for (DELayer *maskedLayer in node.maskedLayers) {
        q.emplace_back(maskedLayer, node, i, YES);
        i++;
      }
    }
  }
}

@end

@interface DEMutableNode : NSObject
@property (nonatomic, assign) DEIdentifier identifier;
@property (nullable, nonatomic, assign) DEMutableNode *parent;
@property (nonatomic, assign) BOOL inMaskedLayers;
@property (nonatomic, strong) NSMutableArray<DEMutableNode *> *sublayers;
@property (nonatomic, strong) NSMutableArray<DEMutableNode *> *maskedLayers;
@property (nonatomic, strong) DELayer *original;

- (void)postOrderForEach:
  (void (^)(DEMutableNode *node, DEMutableNode *_Nullable parent, NSUInteger index, BOOL inMask))block;
@end

@implementation DEMutableNode

- (void)postOrderForEach:
  (void (^)(DEMutableNode *node, DEMutableNode *_Nullable parent, NSUInteger index, BOOL inMask))block
{
  [self _postOrderForEachNode:self parent:nil index:0 inMask:NO block:block];
}

- (void)
  _postOrderForEachNode:(DEMutableNode *)node
                 parent:(nullable DEMutableNode *)parent
                  index:(NSUInteger)index
                 inMask:(BOOL)inMask
                  block:
                    (void (^)(DEMutableNode *node, DEMutableNode *_Nullable parent, NSUInteger index, BOOL inMask))block
{
  if (!block) {
    return;
  }

  NSUInteger i = 0;
  for (DEMutableNode *sublayer in node.sublayers) {
    [self _postOrderForEachNode:sublayer parent:node index:i inMask:NO block:block];
    i++;
  }

  i = 0;
  for (DEMutableNode *maskedLayer in node.maskedLayers) {
    [self _postOrderForEachNode:maskedLayer parent:node index:i inMask:YES block:block];
    i++;
  }

  block(node, parent, index, inMask);
}

- (void)dealloc
{
  _parent = nil;
}

@end

/// This is a private class, a Method Object, used to calculate the edit script
/// between two Layer Hierarchies.
/// The reason is a Method Object is to avoid passing all the variables around.
/// Each instance of this class is for a single use--if you want to compute several
/// edit scripts between different Layer Hierarchies, create new instances.
///
/// The algorithm to compute the edit script is taken from the paper
/// "Change Detection in Hierarchically Structured Information" by Chawathe et al,
/// which you can find here: http://ilpubs.stanford.edu:8090/115/1/1995-46.pdf
@interface DELayerHierarchyDiffer : NSObject
@end
@implementation DELayerHierarchyDiffer {
  // This is the original set of nodes that matches between nodes in the input left and right
  folly::F14FastSet<DEIdentifier> _initialMatchSet;

  // This is a copy of _initialMatchSet that we update as we find edit operations
  folly::F14FastSet<DEIdentifier> _ongoingMatchSet;

  // This is the resulting edit script
  NSMutableArray<DELayerHierarchyEdit *> *_editScript;

  // The original, immutable, input left tree
  DELayer *_originalLeft;
  // A mutable copy of the input left tree. We update this bad boy as we find edit operations
  DEMutableNode *_left;
  // We index left nodes by id for the matching phase
  folly::F14FastMap<DEIdentifier, DEMutableNode *> _leftNodesById;
  // The original, immutable, input right tree
  DELayer *_right;
  // This is an immutable index of the right tree, from node id to (parentNode, indexInParent, inMask, nodeItself)
  folly::F14FastMap<DEIdentifier, std::tuple<DELayer *, NSUInteger, BOOL, DELayer *>> _rightTreeIndex;

  // These are sets of ids that track whether a given node is in order in the left and right trees respectively.
  folly::F14FastSet<DEIdentifier> _leftInOrder;
  folly::F14FastSet<DEIdentifier> _rightInOrder;
}

- (instancetype)initWithLeft:(DELayer *)left to:(DELayer *)right
{
  self = [super init];
  if (self) {
    _originalLeft = left;
    _right = right;
  }
  return self;
}

- (NSArray<DELayerHierarchyEdit *> *)calculate
{
  if (_originalLeft == _right) {
    return @[];
  }

  _left = [self _convertToMutable:_originalLeft parent:nil inMaskedLayers:NO];

  [self _match:_left to:_right];

  _editScript = [NSMutableArray array];

  _ongoingMatchSet = _initialMatchSet;

  [_right bfsForEach:^(DELayer *_Nonnull rightNode, DELayer *_Nullable rightParent, NSUInteger _index, BOOL inMask) {
    DEMutableNode *leftNode = [self _inLeft:rightNode];

    if (leftNode == nil) {
      // This is the case that a node exists in the new tree but not in the old tree. It is an insertion.
      DEMutableNode *rightParentInLeft = [self _inLeft:rightParent];

      // Find the position to insert into
      NSInteger k = [self _findPos:rightNode maskedLayers:inMask];

      // Create node to be added
      // Important: we always insert leaf nodes, so no sublayers or masked layers.
      DELayer *toAdd = [[DELayer alloc] initWithIdentifier:rightNode.identifier sublayers:@[] maskedLayers:@[]];

      leftNode = [DEMutableNode new];
      leftNode.identifier = rightNode.identifier;
      leftNode.sublayers = [NSMutableArray array];
      leftNode.maskedLayers = [NSMutableArray array];
      leftNode.original = toAdd;

      const auto edit = [DELayerHierarchyEdit insertWithNode:toAdd
                                                  intoParent:rightParentInLeft.identifier
                                                     atIndex:k
                                            intoMaskedLayers:inMask];
      [self->_editScript addObject:edit];

      // Add new match
      [self _registerNewMatchFrom:leftNode to:rightNode];

      // Apply insertion
      if (inMask) {
        [rightParentInLeft.maskedLayers insertObject:leftNode atIndex:k];
      } else {
        [rightParentInLeft.sublayers insertObject:leftNode atIndex:k];
      }
      leftNode.parent = rightParentInLeft;
      leftNode.inMaskedLayers = inMask;
    } else if (rightParent != nil) {
      DEMutableNode *rightParentInLeft = [self _inLeft:rightParent];
      DEMutableNode *leftParent = leftNode.parent;

      // This handles the case where a node was updated. Currently, it only checks that
      // prototypes are equal. This could be improved by accepting an equality function
      // and maybe comparing values of layers.
      BOOL areTheyEqual = YES;
      if (!areTheyEqual) {
        NSUInteger k = leftNode.inMaskedLayers ? [leftParent.maskedLayers indexOfObject:leftNode]
                                               : [leftParent.sublayers indexOfObject:leftNode];
        const auto edit = [DELayerHierarchyEdit updateWithNode:leftNode.identifier
                                                      inParent:leftParent.identifier
                                                       atIndex:k
                                                inMaskedLayers:leftNode.inMaskedLayers];
        [self->_editScript addObject:edit];
      }

      // This handles the case where a node has a different parent
      // or it has the same parent but has been moved between the sublayers and maskedLayers arrays
      if ((![self _matchContainsLeft:leftParent right:rightParent inMatchSet:self->_initialMatchSet]) ||
          inMask != leftNode.inMaskedLayers) {
        NSInteger k = [self _findPos:rightNode maskedLayers:inMask];

        NSMutableArray<DEMutableNode *> *leftArrayFrom =
          leftNode.inMaskedLayers ? leftParent.maskedLayers : leftParent.sublayers;
        NSMutableArray<DEMutableNode *> *leftArrayTo =
          inMask ? rightParentInLeft.maskedLayers : rightParentInLeft.sublayers;
        NSUInteger previousK = [leftArrayFrom indexOfObject:leftNode];
        const auto edit = [DELayerHierarchyEdit moveWithNode:leftNode.identifier
                                                  fromParent:leftParent.identifier
                                                   fromIndex:previousK
                                            fromMaskedLayers:leftNode.inMaskedLayers
                                                    toParent:rightParentInLeft.identifier
                                                     toIndex:k
                                              toMaskedLayers:inMask];
        [self->_editScript addObject:edit];

        [leftArrayFrom removeObjectAtIndex:previousK];
        [leftArrayTo insertObject:leftNode atIndex:k];
        leftNode.parent = rightParentInLeft;
        leftNode.inMaskedLayers = inMask;
      }
    }

    self->_leftInOrder.insert(leftNode.identifier);
    self->_rightInOrder.insert(rightNode.identifier);

    // Optimization: If the left and right are the exact same
    // instance, we know these subtrees are equal so we can skip
    // all the children
    if (leftNode.original == rightNode) {
      return DELayerHierarchyTraversalSkipChildren;
    }

    if (leftNode.sublayers.count > 0) {
      [self _alignChildrenLeft:leftNode right:rightNode inMaskedLayers:NO];
    }
    if (leftNode.maskedLayers.count > 0) {
      [self _alignChildrenLeft:leftNode right:rightNode inMaskedLayers:YES];
    }
    return DELayerHierarchyTraversalProceed;
  }];

  __block folly::F14FastMap<DEIdentifier, NSUInteger> deletedSublayersByParent;
  __block folly::F14FastMap<DEIdentifier, NSUInteger> deletedMaskedLayersByParent;
  [_left postOrderForEach:^(
           DEMutableNode *_Nonnull leftNode, DEMutableNode *_Nullable leftParent, NSUInteger index, BOOL inMask) {
    // Delete nodes in left that haven't been matched.
    if (self->_ongoingMatchSet.find(leftNode.identifier) == self->_ongoingMatchSet.end()) {
      // We keep track of how many nodes we have deleted from this parent
      // before this one, so that we can adjust the fromIndex accordingly
      // We do this to avoid applying the delete operations to the left tree
      // Since we would be mutating the array that we are iterating in this
      // traversal.
      NSUInteger deletedFromThisParent = 0;
      if (leftParent) {
        if (inMask) {
          const auto i = deletedMaskedLayersByParent.find(leftParent.identifier);
          if (i != deletedMaskedLayersByParent.end()) {
            deletedFromThisParent = i->second;
          }
          deletedMaskedLayersByParent[leftParent.identifier] = deletedFromThisParent + 1;
        } else {
          const auto i = deletedSublayersByParent.find(leftParent.identifier);
          if (i != deletedSublayersByParent.end()) {
            deletedFromThisParent = i->second;
          }
          deletedSublayersByParent[leftParent.identifier] = deletedFromThisParent + 1;
        }
      }
      NSInteger k = index - deletedFromThisParent;

      const auto edit = [DELayerHierarchyEdit deleteWithNode:leftNode.identifier
                                                  fromParent:leftParent.identifier
                                                   fromIndex:k
                                            fromMaskedLayers:inMask];
      [self->_editScript addObject:edit];
    }
  }];

  return _editScript;
}

/// This recursively converts the left tree to a mutable version
/// It index the nodes by id as it goes
- (DEMutableNode *)_convertToMutable:(DELayer *)node
                              parent:(nullable DEMutableNode *)parent
                      inMaskedLayers:(BOOL)inMaskedLayers
{
  const auto m = [DEMutableNode new];
  m.identifier = node.identifier;
  m.parent = parent;
  m.inMaskedLayers = inMaskedLayers;
  m.original = node;
  NSMutableArray<DEMutableNode *> *sublayers = [NSMutableArray arrayWithCapacity:node.sublayers.count];
  for (DELayer *s in node.sublayers) {
    [sublayers addObject:[self _convertToMutable:s parent:m inMaskedLayers:NO]];
  }
  NSMutableArray<DEMutableNode *> *maskedLayers = [NSMutableArray arrayWithCapacity:node.maskedLayers.count];
  for (DELayer *s in node.maskedLayers) {
    [maskedLayers addObject:[self _convertToMutable:s parent:m inMaskedLayers:YES]];
  }
  m.sublayers = sublayers;
  m.maskedLayers = maskedLayers;

  _leftNodesById[m.identifier] = m;

  return m;
}

/// This finds pairs of nodes that exists in both trees. Matches occur if the node ids are the same in left and right.
/// It also indexes the right tree as it goes.
- (void)_match:(DEMutableNode *)left to:(DELayer *)right
{
  [right bfsForEach:^(DELayer *_Nonnull node, DELayer *_Nullable parent, NSUInteger index, BOOL inMask) {
    self->_rightTreeIndex[node.identifier] = std::make_tuple(parent, index, inMask, node);

    const auto leftNodeI = self->_leftNodesById.find(node.identifier);
    if (leftNodeI != self->_leftNodesById.end()) {
      const auto leftNode = leftNodeI->second;
      self->_initialMatchSet.insert(leftNode.identifier);
    }

    return DELayerHierarchyTraversalProceed;
  }];
}

- (BOOL)_matchContainsLeft:(DEMutableNode *)leftNode
                     right:(DELayer *)rightNode
                inMatchSet:(const folly::F14FastSet<DEIdentifier> &)matchSet
{
  if (leftNode.identifier != rightNode.identifier) {
    return NO;
  }

  const auto rightI = matchSet.find(leftNode.identifier);
  return rightI != matchSet.end();
}

- (nullable DEMutableNode *)_inLeft:(DELayer *)rightNode
{
  if (_ongoingMatchSet.find(rightNode.identifier) == _ongoingMatchSet.end()) {
    return nil;
  }

  const auto li = _leftNodesById.find(rightNode.identifier);
  if (li != _leftNodesById.end()) {
    return li->second;
  }

  return nil;
}

- (nullable DELayer *)_inRight:(DEMutableNode *)leftNode
{
  if (_ongoingMatchSet.find(leftNode.identifier) == _ongoingMatchSet.end()) {
    return nil;
  }

  const auto li = _rightTreeIndex.find(leftNode.identifier);
  if (li != _rightTreeIndex.end()) {
    return std::get<3>(li->second);
  }

  return nil;
}

- (void)_registerNewMatchFrom:(DEMutableNode *)leftNode to:(DELayer *)rightNode
{
  _leftNodesById[leftNode.identifier] = leftNode;
  _ongoingMatchSet.insert(leftNode.identifier);
}

/// Returns the parent of node in the right tree. It uses the right tree index.
- (nullable DELayer *)_inRightParentOf:(DELayer *)rightNode
{
  const auto li = _rightTreeIndex.find(rightNode.identifier);
  if (li != _rightTreeIndex.end()) {
    return std::get<0>(li->second);
  }

  return nil;
}

/// Returns the position of node in the right tree. It uses the right tree index.
- (NSInteger)_inRightPositionOf:(DELayer *)rightNode
{
  const auto li = _rightTreeIndex.find(rightNode.identifier);
  if (li != _rightTreeIndex.end()) {
    return std::get<1>(li->second);
  }

  return -1;
}

- (void)_alignChildrenLeft:(DEMutableNode *)leftNode right:(DELayer *)rightNode inMaskedLayers:(BOOL)maskedLayers
{
  NSMutableArray<DEMutableNode *> *leftArray = maskedLayers ? leftNode.maskedLayers : leftNode.sublayers;
  NSArray<DELayer *> *rightArray = maskedLayers ? rightNode.maskedLayers : rightNode.sublayers;
  if (leftArray.count == 0 || rightArray.count == 0) {
    return;
  }

  for (DEMutableNode *s in leftArray) {
    _leftInOrder.erase(s.identifier);
  }
  for (DELayer *s in rightArray) {
    _rightInOrder.erase(s.identifier);
  }

  NSArray<DEMutableNode *> *sOne = [self _createLeftChildrenSequence:leftArray counterpartParent:rightNode];
  NSArray<DELayer *> *sTwo = [self _createRightChildrenSequence:rightArray counterpartParent:leftNode];

  folly::F14FastSet<DEIdentifier> lcs = [self _longestCommonSubsequenceOfLeft:sOne right:sTwo];

  for (DEIdentifier p : lcs) {
    _leftInOrder.insert(p);
    _rightInOrder.insert(p);
  }
  for (DEMutableNode *a in sOne) {
    if (_leftInOrder.find(a.identifier) == _leftInOrder.end()) {
      for (DELayer *b in sTwo) {
        if (_rightInOrder.find(b.identifier) == _rightInOrder.end() &&
            [self _matchContainsLeft:a right:b inMatchSet:_initialMatchSet]) {
          NSInteger k = [self _findPos:b maskedLayers:maskedLayers];
          NSInteger previousk = [leftArray indexOfObject:a];
          if (previousk < k) {
            k--;
          }
          const auto edit = [DELayerHierarchyEdit moveWithNode:a.identifier
                                                    fromParent:leftNode.identifier
                                                     fromIndex:previousk
                                              fromMaskedLayers:maskedLayers
                                                      toParent:leftNode.identifier
                                                       toIndex:k
                                                toMaskedLayers:maskedLayers];
          [self->_editScript addObject:edit];

          // Apply the change
          [leftArray removeObjectAtIndex:previousk];
          [leftArray insertObject:a atIndex:k];

          // Mark a and b as "in order"
          _leftInOrder.insert(a.identifier);
          _rightInOrder.insert(b.identifier);
        }
      }
    }
  }
}

/// Finds the position to place x
- (NSUInteger)_findPos:(DELayer *)rightNode maskedLayers:(BOOL)maskedLayers
{
  DELayer *y = [self _inRightParentOf:rightNode];
  NSArray<DELayer *> *siblings = maskedLayers ? y.maskedLayers : y.sublayers;

  // If x is the leftmost child that is in order, return 0
  for (DELayer *c in siblings) {
    if (_rightInOrder.find(c.identifier) != _rightInOrder.end()) {
      if (c == rightNode) {
        return 0;
      } else {
        break;
      }
    }
  }

  // Find v: the rightmost sibling of x that is to the left of x and
  // is marked as in order
  NSInteger xpos = [self _inRightPositionOf:rightNode];
  DELayer *v = nil;
  for (NSInteger i = xpos - 1; i >= 0; i--) {
    DELayer *c = siblings[i];
    if (_rightInOrder.find(c.identifier) != _rightInOrder.end()) {
      v = c;
      break;
    }
  }

  if (v == nil) {
    return 0;
  }

  // Find u: the partner of v in the left tree
  DEMutableNode *u = [self _inLeft:v];

  DEMutableNode *p = u.parent;
  NSArray<DEMutableNode *> *pArray = u.inMaskedLayers ? p.maskedLayers : p.sublayers;
  return [pArray indexOfObject:u] + 1;
}

- (NSArray<DEMutableNode *> *)_createLeftChildrenSequence:(NSArray<DEMutableNode *> *)array
                                        counterpartParent:(DELayer *)x
{
  NSMutableArray<DEMutableNode *> *result = [NSMutableArray array];
  for (DEMutableNode *n in array) {
    DELayer *v = [self _inRight:n];
    if (v != nil) {
      DELayer *parentOfV = [self _inRightParentOf:v];
      if (parentOfV == x) {
        [result addObject:n];
      }
    }
  }
  return result;
}

- (NSArray<DELayer *> *)_createRightChildrenSequence:(NSArray<DELayer *> *)array counterpartParent:(DEMutableNode *)x
{
  NSMutableArray<DELayer *> *result = [NSMutableArray array];
  for (DELayer *n in array) {
    DEMutableNode *v = [self _inLeft:n];
    DEMutableNode *parentOfV = v.parent;
    if ((v != nil) && (parentOfV == x)) {
      [result addObject:n];
    }
  }
  return result;
}

typedef NS_ENUM(NSUInteger, DEDirection) { DEDirectionUnknown, DEDirectionDiag, DEDirectionUp, DEDirectionLeft };

- (folly::F14FastSet<DEIdentifier>)_longestCommonSubsequenceOfLeft:(NSArray<DEMutableNode *> *)left
                                                             right:(NSArray<DELayer *> *)right
{
  NSUInteger m = left.count;
  NSUInteger n = right.count;

  std::vector<std::vector<NSUInteger>> c(m + 1, std::vector<NSUInteger>(n + 1));
  std::vector<std::vector<DEDirection>> b(m + 1, std::vector<DEDirection>(n + 1));

  for (NSInteger i = 0; i <= m; i++) {
    c[i][0] = 0;
    b[i][0] = DEDirectionUnknown;
  }
  for (NSInteger i = 0; i <= n; i++) {
    c[0][i] = 0;
    b[0][i] = DEDirectionUnknown;
  }

  for (NSInteger i = 1; i <= m; i++) {
    for (NSInteger j = 1; j <= n; j++) {
      if ([self _matchContainsLeft:left[i - 1] right:right[j - 1] inMatchSet:_ongoingMatchSet]) {
        c[i][j] = c[i - 1][j - 1] + 1;
        b[i][j] = DEDirectionDiag;
      } else if (c[i - 1][j] >= c[i][j - 1]) {
        c[i][j] = c[i - 1][j];
        b[i][j] = DEDirectionUp;
      } else {
        c[i][j] = c[i][j - 1];
        b[i][j] = DEDirectionLeft;
      }
    }
  }

  folly::F14FastSet<DEIdentifier> result;
  _extractLCS(b, left, right, m, n, result);
  return result;
}

static void _extractLCS(const std::vector<std::vector<DEDirection>> &b,
                        NSArray<DEMutableNode *> *l,
                        NSArray<DELayer *> *r,
                        NSInteger i,
                        NSInteger j,
                        folly::F14FastSet<DEIdentifier> &lcs)
{
  if ((i != 0) && (j != 0)) {
    if (b[i][j] == DEDirectionDiag) {
      DEMutableNode *leftNode = l[i - 1];
      lcs.insert(leftNode.identifier);
      _extractLCS(b, l, r, i - 1, j - 1, lcs);
    } else if (b[i][j] == DEDirectionUp) {
      _extractLCS(b, l, r, i - 1, j, lcs);
    } else {
      _extractLCS(b, l, r, i, j - 1, lcs);
    }
  }
}

@end

@implementation DELayerHierarchyDiff

+ (NSArray<DELayerHierarchyEdit *> *)editScriptFrom:(DELayer *)old to:(DELayer *)updated
{
  auto differ = [[DELayerHierarchyDiffer alloc] initWithLeft:old to:updated];
  return [differ calculate];
}

@end

NS_ASSUME_NONNULL_END
