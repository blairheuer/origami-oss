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

#import <Model/DELayer.h>

@class DEPatchContainer;

NS_ASSUME_NONNULL_BEGIN

@interface DELayer (Utilities)

/// The empty layer that is the root of layer hierarchies.
+ (instancetype)root;

+ (instancetype)modelWithIdentifier:(DEIdentifier)identifier
                          sublayers:(NSArray<DELayer *> *)sublayers
                       maskedLayers:(NSArray<DELayer *> *)maskedLayers;

// Returns a union of sublayers + maskedLayers
@property (nonatomic, readonly) NSArray<DELayer *> *allLayers;

- (NSString *)recursiveDescription;

- (NSSet<NSNumber *> *)identifiersInModel;

- (instancetype)filteredModelWithTest:(BOOL (^)(DELayer *model))test;

- (instancetype)replaceLayerWithIdentifier:(DEIdentifier)subHierarchy withLayer:(DELayer *)hierarchy;

- (instancetype)replaceLayerWithIdentifier:(DEIdentifier)subHierarchy withLayers:(NSArray<DELayer *> *)layers;

// Will walk the hierarchy until we find the first matching identifier and return that, or nil
- (instancetype)findTopmostHierarchyForLayers:(NSArray<NSNumber *> *)identifiers;

/**
 Will rearrange the order of sublayers.
 For example, if the sublayers are [1, 2, 3, 4, 5], you can can ask layer 4 to be put before layer 2, resulting in [1, 4, 2, 3, 5]
*/
- (instancetype)rearrangeSublayersToPutLayer:(nullable DELayer *)firstLayer beforeLayer:(nullable DELayer *)secondLayer;

/**
 Will rearrange the order of sublayers.
 For example, if the sublayers are [1, 2, 3, 4, 5], you can can ask layer 4 to be put after layer 2, resulting in [1, 2, 4, 3, 5]
 */
- (instancetype)rearrangeSublayersToPutLayer:(nullable DELayer *)firstLayer afterLayer:(nullable DELayer *)secondLayer;

// Takes in the root hierarchy and promotes all children of specified groups to their parents,
// recursively. ONLY pass in the root layer hierarchy from the currentContainer, since we must make
// sure that what we are passing in is not one of the layers that needs to be ungrouped. Pass in the current container as well in case we need to look at the layer hierarchy of a component.
- (instancetype)rootHierarchyWithGroupsUngrouped:(NSArray<NSNumber *> *)groupIdentifiers
                                currentContainer:(DEPatchContainer *)currentContainer;

// returns true if this is the root layer hierarchy
- (BOOL)isTopLevelHierarchy;

/// Helper function to find the reference layer to insert relative to based on the selected patch ids.
- (DEIdentifier)insertionReferenceLayerID:(const NSSet<NSNumber *> *)selectedLayerIDs;

@end

NS_ASSUME_NONNULL_END
