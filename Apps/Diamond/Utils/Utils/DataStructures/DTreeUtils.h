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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DTreeProtocol <NSObject>

@property (nullable, nonatomic, readonly, copy) NSArray<id> *children;

@property (nullable, nonatomic, readonly, weak) id parent;

@property (nullable, nonatomic, readonly, strong) id key;

- (instancetype)treeWithChildren:(NSArray<id> *)newChildren;

@end

typedef NS_ENUM(NSUInteger, DTreeTraversal) {
  DTreeTraversalDFS,
};

@interface DTreeUtils : NSObject

+ (NSArray<__kindof id<DTreeProtocol>> *)arrayFromTree:(id<DTreeProtocol>)t traversal:(DTreeTraversal)traversal;
+ (void)enumerateNode:(id<DTreeProtocol>)t
            traversal:(DTreeTraversal)traversal
           usingBlock:(void (^_Nonnull)(id<DTreeProtocol> node))block;

/// Takes a root node and returns a list of repeated nodes that are in the same hierarchy.
/// It uses "key" on the Tree protocol to determine if two nodes are equal.
+ (NSSet<NSIndexPath *> *)pathsOfCircularDependencies:(id<DTreeProtocol>)t;

/// Returns an ordered list of nodes by using the "coordinates" set by indexPath
/// If nothing is found it returns an empty array.
/// This method is also safe (does not throw an exception)
/// if one of the indices is out of range, this method returns empty (even when everything else was found, this would not return an incomplete set)
+ (NSArray<id> *)nodesInTree:(id<DTreeProtocol>)root byIndexPath:(NSIndexPath *)indexPath;

/// Updates a particular node in a tree given its location (indexPath)
/// and updates that node using the updatingBlock.
///
/// This method assumes the immutability on the objects, so it generates a new tree with the updated patch
/// So this method walks up the parent list to update the node until the root is completed.
+ (nullable id<DTreeProtocol>)updateTree:(id<DTreeProtocol>)root
                         nodeAtIndexPath:(NSIndexPath *)indexPath
                       withUpdatingBlock:(id (^)(id<DTreeProtocol> oldNode))updatingBlock;

@end
NS_ASSUME_NONNULL_END
