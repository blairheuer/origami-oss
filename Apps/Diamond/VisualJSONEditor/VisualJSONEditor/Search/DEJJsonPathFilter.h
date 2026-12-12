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

@class DEJNode;

NS_ASSUME_NONNULL_BEGIN

/// Result of a JSON Path query containing the matched node and its path string.
@interface DEJJsonPathResult : NSObject

/// The matched node.
@property (nonatomic, readonly, strong) DEJNode *node;

/// The JSON Path string to this node (e.g., "$.store.book[0].title").
@property (nonatomic, readonly, copy) NSString *path;

- (instancetype)initWithNode:(DEJNode *)node path:(NSString *)path;

@end

/// Objective-C JSON Path filter that operates directly on DEJNode trees.
/// Supports common JSON Path expressions for filtering and querying JSON structures.
///
/// Supported syntax:
/// - `$` - root node
/// - `.key` or `['key']` - child access by key
/// - `..` - recursive descent (find in all descendants)
/// - `*` - wildcard (all children)
/// - `[n]` - array index (0-based, negative indices from end)
/// - `[start:end]` - array slice
/// - `[?(@.key)]` - filter by existence
/// - `[?(@.key == value)]` - filter by comparison
@interface DEJJsonPathFilter : NSObject

/// Parse and validate a JSON Path expression.
/// @param path The JSON Path expression to validate
/// @return YES if the path is valid, NO otherwise
+ (BOOL)isValidPath:(NSString *)path;

/// Get the error message for an invalid path.
/// @param path The JSON Path expression to check
/// @return Error message if invalid, nil if valid
+ (nullable NSString *)errorForPath:(NSString *)path;

/// Query a node tree with a JSON Path expression.
/// @param path The JSON Path expression
/// @param rootNode The root node to query
/// @return Array of DEJJsonPathResult objects for matching nodes
+ (NSArray<DEJJsonPathResult *> *)queryWithPath:(NSString *)path rootNode:(DEJNode *)rootNode;

/// Query and return just the matching nodes (without path information).
/// @param path The JSON Path expression
/// @param rootNode The root node to query
/// @return Array of matching DEJNode objects
+ (NSArray<DEJNode *> *)nodesMatchingPath:(NSString *)path rootNode:(DEJNode *)rootNode;

/// Check if a specific node matches a JSON Path expression.
/// @param node The node to check
/// @param path The JSON Path expression
/// @param rootNode The root node for context
/// @return YES if the node is in the result set, NO otherwise
+ (BOOL)node:(DEJNode *)node matchesPath:(NSString *)path rootNode:(DEJNode *)rootNode;

@end

NS_ASSUME_NONNULL_END
