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

#import "DEJNodeSnapshot.h"

#import "DEJNode.h"

@interface DEJNodeSnapshot ()
@property (nonatomic, readwrite) DEJNodeType type;
@property (nullable, nonatomic, readwrite, copy) NSString *key;
@property (nullable, nonatomic, readwrite, strong) id value;
@property (nonatomic, readwrite, strong) NSArray<DEJNodeSnapshot *> *childSnapshots;
@property (nullable, nonatomic, readwrite, weak) DEJNode *originalNode;
@property (nullable, nonatomic, readwrite, weak) DEJNode *parentNode;
@property (nonatomic, readwrite) NSUInteger indexInParent;
@end

@implementation DEJNodeSnapshot

#pragma mark - Factory Methods

+ (instancetype)snapshotWithNode:(DEJNode *)node
{
  DEJNodeSnapshot *snapshot = [[DEJNodeSnapshot alloc] init];
  snapshot.type = node.type;
  snapshot.key = node.key;
  snapshot.value = node.value;
  snapshot.childSnapshots = @[];
  snapshot.originalNode = node;
  snapshot.parentNode = node.parent;
  snapshot.indexInParent = node.indexInParent;
  return snapshot;
}

+ (instancetype)deepSnapshotWithNode:(DEJNode *)node
{
  DEJNodeSnapshot *snapshot = [[DEJNodeSnapshot alloc] init];
  snapshot.type = node.type;
  snapshot.key = node.key;
  snapshot.value = node.value;
  snapshot.originalNode = node;
  snapshot.parentNode = node.parent;
  snapshot.indexInParent = node.indexInParent;

  // Recursively snapshot children
  NSMutableArray<DEJNodeSnapshot *> *childSnapshots = [NSMutableArray array];
  for (DEJNode *child in node.children) {
    [childSnapshots addObject:[DEJNodeSnapshot deepSnapshotWithNode:child]];
  }
  snapshot.childSnapshots = [childSnapshots copy];

  return snapshot;
}

#pragma mark - Restoration

- (void)restoreToNode:(DEJNode *)node
{
  // Restore scalar properties only
  [node convertToType:self.type];
  node.key = self.key;
  node.value = self.value;
}

- (void)restoreTreeToNode:(DEJNode *)node
{
  // Restore scalar properties
  [node convertToType:self.type];
  node.key = self.key;
  node.value = self.value;

  // Remove all existing children
  while (node.childCount > 0) {
    [node removeChildAtIndex:0];
  }

  // Rebuild children from snapshots
  for (DEJNodeSnapshot *childSnapshot in self.childSnapshots) {
    DEJNode *child = [DEJNode nodeWithType:childSnapshot.type];
    [childSnapshot restoreTreeToNode:child];
    [node addChild:child];
  }
}

@end
