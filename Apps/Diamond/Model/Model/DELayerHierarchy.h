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

#import <Model/DEIdentifier.h>
#import <Model/DEIdentifierMap.h>
#import <Utils/DDefines.h>

@class DELayer;

NS_ASSUME_NONNULL_BEGIN

/**
 A DELayerHierarchy is an immutable value type that represents a tree
 of layers and masks.
 */
D_FINAL_CLASS
@interface DELayerHierarchy : NSObject <NSCopying, DECopyingByRemappingIdentifiers>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRoot:(DELayer *)root NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithRoot:(DELayer *)root;

- (instancetype)initWithTopLayers:(NSArray<DELayer *> *)topLayers;

+ (instancetype)empty;

/// Deprecated: use methods in this class to find,
/// mutate, etc the Layer Hierarchy, as it's will be more performant.
/// The root of the Layer Hierarchy tree.
@property (nonatomic, readonly, copy) DELayer *root;

/**
 Finds and returns a given layer by its ID. It returns nil if not found

 @param identifier the ID of the layer to find
 @returns the layer with the given ID or nil
 */
- (nullable DELayer *)find:(DEIdentifier)identifier;

/**
 Finds recursievly the parent of the layer identifier.
 Taking self as the starting point.
 If the layer id is not found this method returns nil.
 Note: The return value might not be a layer, the parent could be the root layer hierarchy or a component.
 Note: A layer that is masked has the same parent as the mask. For example, layer A contains B which masks C. The parent of both B and C is A.
 */
- (nullable DELayer *)findParentOfLayerWithIdentifier:(DEIdentifier)identifier;

- (nullable DELayer *)findMaskOfLayerWithIdentifier:(DEIdentifier)identifier;

/// Returns an array of all the parents identifiers of a given layer.
- (NSArray<NSNumber *> *)allParentsIdsOfLayer:(DEIdentifier)identifier;

/// Enumerates all children of this layer. Note that if a layer L has a child A which masks C, then we are also the parent of C. The callback would be visitor(C, L, A, stop)
- (void)enumerateChildren:
  (void (^)(DELayer *child, DELayer *parent, DELayer *_Nullable maskedBy, NSUInteger level, BOOL *stop))visitor;

/**
 Moves a layer outside its mask and into the parent, as a regular, unmasked, layer

 @param maskedLayerID the id of the masked layer getting unmasked
 @return a new Layer Hierarchy with the change applied or nil if the layer does not exist
 */
- (nullable instancetype)layerHierarchyByRemovingLayerFromMask:(DEIdentifier)maskedLayerID;

/**
 Returns an updated Layer Hierarchy by replacing the subtree of layers rooted at the
 given ID, with the given layer.

 @param identifier the ID of the layer to replace
 @param layer the layer to put in place of the given ID
 @return an updated Layer Hierarchy or self if the ID is not found
 */
- (instancetype)layerHierarchyByReplacingLayerWithId:(DEIdentifier)identifier withLayer:(DELayer *)layer;

- (instancetype)layerHierarchyByReplacingLayerWithId:(DEIdentifier)identifier withLayers:(NSArray<DELayer *> *)layers;

- (nullable instancetype)layerHierarchyByUnmaskingLayer:(DEIdentifier)maskLayerID;

- (nullable instancetype)layerHierarchyByUnmaskingLayers:(NSArray<NSNumber *> *)maskedLayers;

- (instancetype)layerHierarchyByKeepingLayersPassingTest:(BOOL (^)(DELayer *model))test;

/// Test passes -> preserve some subitems. Test fails -> preserve none
- (instancetype)layerHierarchyByRemovingLayersPassingTest:(BOOL (^)(DELayer *l))shouldRemove;

/**
 Moves a descendant of the receiver to a new parent, also a descendabt of the receiver at a particular index.

 @param sublayerID The layer identifier to be moved.
 @param newParentID The identifier of the receiving parent
 @param index The order of the newParent sublayers to insert the new sublayer
 @return An updated layer hierarchy or nil if it failed to move (i.e. the identifier could not be found)
 */
- (nullable instancetype)layerHierarchyByTransferringSublayer:(DEIdentifier)sublayerID
                                                           to:(DEIdentifier)newParentID
                                                      atIndex:(NSUInteger)index;

/// Given a layer identifier this will return YES if ANY of the ancestors are part of the identifiers set
- (BOOL)areAnyAncestorsOfLayer:(DEIdentifier)layer inIdentifierSet:(NSSet<NSNumber *> *)identifiers;

/// Finds the Lowest Common Ancestor (LCA) of the given array of layer identifiers on the current layer hierarchy.
- (nullable DELayer *)findLowestCommonAncestorOfLayersWithIds:(NSArray<NSNumber *> *)identifiers;

/// Finds the highest layer in this hierarchy that in contain in the given list. Nil if none of the layers are found.
- (nullable DELayer *)findHighestLayerIn:(NSArray<NSNumber *> *)layerIds;

// This will find a layer to select that is close to one of the layers which was deleted
- (nullable DELayer *)findNewSelectionAfterDeletingLayers:(NSSet<NSNumber *> *)layersToDelete;

// This will find the layer to select that is the closest previous layer in the results list
- (nullable DELayer *)findPrevResultAfterSelectingLayers:(NSSet<NSNumber *> *)selectedLayers
                                       usingTheseResults:(NSSet<NSNumber *> *)results;

- (NSSet<NSNumber *> *)identifierSet;

/// Returns an Array of the top-level layers in the current hierarchy.
- (NSArray<NSNumber *> *)legacy_topLayerIDs;

- (NSArray<DELayer *> *)topLayers;

/// Returns whether the given layer is a mask or not. Returns NO if the given id is not found.
- (BOOL)isLayerMask:(DEIdentifier)layerId;

/// Returns whether the given layer is masked or not. Return NO if the given id is not found.
- (BOOL)isLayerMasked:(DEIdentifier)layerId;

/// Returns the layer ids in order of the layer hierarchy visibly from top to bottom.
- (NSArray<NSNumber *> *)layerIDsInOrder:(NSArray<NSNumber *> *)layerIDs;

/**
 Recursively reverses the whole hierarchy such that layers on the bottom are put to the top (and vice-versa).

 This is useful for converting between file representations and CALayer hierarchies.
 */
- (instancetype)reversed;

/// Returns a description of the tree
- (NSString *)recursiveDescription;

@end

NS_ASSUME_NONNULL_END
