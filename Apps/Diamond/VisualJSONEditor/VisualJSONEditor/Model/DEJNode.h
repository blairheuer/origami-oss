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

#import "DEJNodeType.h"

NS_ASSUME_NONNULL_BEGIN

@class DEJNode;

/**
 * Represents a node in the JSON tree structure.
 *
 * Each node has a type, an optional key (for object children), a value, and children.
 * The tree structure mirrors the JSON document structure.
 */
@interface DEJNode : NSObject

#pragma mark - Properties

/// The type of this node (Object, Array, String, Number, Boolean, Null).
@property (nonatomic, readonly) DEJNodeType type;

/// The key of this node (nil for root and array children).
@property (nullable, nonatomic, copy) NSString *key;

/// The value of this node. For containers, this is nil.
/// For strings, this is an NSString. For numbers, NSNumber. For booleans, NSNumber (boolValue).
@property (nullable, nonatomic, strong) id value;

/// The children of this node (for Object and Array types).
@property (nonatomic, readonly) NSArray<DEJNode *> *children;

/// The parent of this node (weak reference to avoid retain cycles).
@property (nullable, nonatomic, readonly, weak) DEJNode *parent;

/// The index of this node in its parent's children array. Returns NSNotFound if no parent.
@property (nonatomic, readonly) NSUInteger indexInParent;

#pragma mark - Factory Methods

/**
 * Creates a node tree from a JSON object.
 *
 * @param jsonObject The JSON object (from NSJSONSerialization).
 * @param key The key for this node (nil for root).
 * @return A new node representing the JSON object.
 */
+ (instancetype)nodeFromJSONObject:(id)jsonObject key:(nullable NSString *)key;

/**
 * Creates a node tree from an arbitrary object graph (not necessarily JSON-safe).
 *
 * Like nodeFromJSONObject:key:, but creates DEJNodeTypeOpaque nodes for unrecognized
 * types instead of converting them to description strings. This preserves the original
 * object for round-trip fidelity (e.g., DResourceReference values).
 *
 * @param object The root object of the graph.
 * @param key The key for this node (nil for root).
 * @return A new node representing the object graph.
 */
+ (instancetype)nodeFromObject:(id)object key:(nullable NSString *)key;

/**
 * Creates a new node with the specified type and default value.
 *
 * @param type The type of the node.
 * @return A new node with default values for the type.
 */
+ (instancetype)nodeWithType:(DEJNodeType)type;

#pragma mark - Serialization

/**
 * Converts this node (and its children) back to a JSON-compatible object.
 *
 * @return An NSDictionary, NSArray, NSString, NSNumber, or NSNull.
 */
- (id)jsonObject;

#pragma mark - Child Management

/**
 * Adds a child node at the end of the children array.
 *
 * @param child The child node to add.
 */
- (void)addChild:(DEJNode *)child;

/**
 * Removes a child node from the children array.
 *
 * @param child The child node to remove.
 */
- (void)removeChild:(DEJNode *)child;

/**
 * Inserts a child node at the specified index.
 *
 * @param child The child node to insert.
 * @param index The index at which to insert the child.
 */
- (void)insertChild:(DEJNode *)child atIndex:(NSUInteger)index;

/**
 * Removes the child at the specified index.
 *
 * @param index The index of the child to remove.
 */
- (void)removeChildAtIndex:(NSUInteger)index;

/**
 * Returns the index of the given child node.
 *
 * @param child The child node to find.
 * @return The index of the child, or NSNotFound if not a child.
 */
- (NSUInteger)indexOfChild:(DEJNode *)child;

/**
 * Moves a node to a new parent at the specified index.
 *
 * This is used for drag and drop operations. The node is removed from its
 * current parent (if any) and inserted into the new parent at the given index.
 * When moving within the same parent, the index is adjusted to account for
 * the node being removed first.
 *
 * @param node The node to move.
 * @param index The index at which to insert the node in this node's children.
 */
- (void)moveNode:(DEJNode *)node toIndex:(NSUInteger)index;

#pragma mark - Display

/**
 * Returns a display-friendly string for this node's value.
 *
 * For containers, returns item count (e.g., "3 items").
 * For scalars, returns the value as a string.
 */
- (NSString *)displayValue;

/**
 * Returns YES if this node can be expanded (is a container with children).
 */
- (BOOL)isExpandable;

/**
 * Returns the number of children.
 */
- (NSUInteger)childCount;

#pragma mark - Deep Copy

/**
 * Creates a deep copy of this node and all its children.
 * The copy has no parent.
 *
 * @return A new node tree that is a deep copy of this node.
 */
- (instancetype)deepCopy;

#pragma mark - Type Conversion

/**
 * Converts this node to a different type.
 *
 * Conversion rules:
 * - To String: Current value converted via description, containers become "[]" or "{}"
 * - To Number: Attempts to parse string as number, booleans become 0/1, others become 0
 * - To Boolean: Numbers != 0 become true, non-empty strings become true, others false
 * - To Null: Value is cleared
 * - To Array: Scalar becomes single-element array, object children are preserved
 * - To Object: Scalar becomes {"value": x}, array children get keys "0", "1", etc.
 *
 * @param newType The target type to convert to.
 */
- (void)convertToType:(DEJNodeType)newType;

/**
 * Returns YES if this node's key is editable.
 *
 * Keys are editable for object children. Array children show index and are not editable.
 * Root nodes are not editable.
 */
@property (nonatomic, readonly) BOOL isKeyEditable;

/**
 * Returns YES if this node's value is editable.
 *
 * Values are editable for scalar types (String, Number, Boolean).
 * Container types (Object, Array) and Null are not directly editable.
 */
@property (nonatomic, readonly) BOOL isValueEditable;

@end

NS_ASSUME_NONNULL_END
