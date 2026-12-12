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

#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DELayer;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPortBindingsState;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, DEHierarchyNodeState) {
  // The node is doesn't meet the tracking requirements but also doesn't invalidate the rest of its parent hirearchy.
  DEHierarchyNodeStateNonImportant,

  // The node is invalid and can invalidate its parent hierarchy.
  DEHierarchyNodeStateInvalid,

  // The node meets the criteria for being a tracked node.
  DEHierarchyNodeStateTracking,

  // The node must be skipped entirely with all its children.
  DEHierarchyNodeStateSkip,
};

typedef DEHierarchyNodeState (^DEHierarchyNodeStateChecker)(DEPatchInstance *instance,
                                                            DELayer *layer,
                                                            DELayer *parent,
                                                            DEPatchContainer *container,
                                                            DEPortBindingsState *bindingsState,
                                                            DIdentifierDictionary<DEValue *> *values);

/// This class collects all layer nodes that meet the 'valid' criteria along with all its children (recursively)
D_FINAL_CLASS
@interface DENodeHierarchyIsolator : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithContainer:(DEPatchContainer *)container
                    bindingsState:(DEPortBindingsState *)bindingsState
                           values:(DIdentifierDictionary<DEValue *> *)values NS_DESIGNATED_INITIALIZER;

/// Needs to pass a block that is called on each node on the tree
/// The block is used to determine if the node meets the criteria along with its children.
- (NSSet<NSNumber *> *)isolatedHierarchyNodes:(DEHierarchyNodeStateChecker)validateLayerBlock;

@end

NS_ASSUME_NONNULL_END
