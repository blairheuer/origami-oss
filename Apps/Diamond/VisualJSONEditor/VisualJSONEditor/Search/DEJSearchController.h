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

@protocol DEJSearchControllerDelegate <NSObject>

/// Called when search results change (new search or navigation).
- (void)searchControllerDidUpdateResults;

/// Called when the current match changes (navigation between results).
- (void)searchControllerDidChangeCurrentMatch:(nullable DEJNode *)node;

@end

/**
 * Manages search state for the Visual JSON Editor.
 *
 * Performs depth-first search matching keys and values (case-insensitive).
 * Maintains a list of matching nodes and supports next/previous navigation.
 */
@interface DEJSearchController : NSObject

/// The root node to search within.
@property (nullable, nonatomic, weak) DEJNode *rootNode;

/// Delegate for search result updates.
@property (nullable, nonatomic, weak) id<DEJSearchControllerDelegate> delegate;

/// The current search query (empty string means no active search).
@property (nonatomic, readonly, copy) NSString *searchQuery;

/// All nodes matching the current search query.
@property (nonatomic, readonly, copy) NSArray<DEJNode *> *matchingNodes;

/// Index of the currently highlighted match (-1 if no matches or no search).
@property (nonatomic, readonly) NSInteger currentMatchIndex;

/// The currently highlighted matching node, or nil if none.
@property (nullable, nonatomic, readonly) DEJNode *currentMatch;

/// Total number of matches for the current search.
@property (nonatomic, readonly) NSUInteger matchCount;

/// Whether a search is currently active.
@property (nonatomic, readonly) BOOL hasActiveSearch;

/// Updates the search query and performs a new search.
/// @param query The search string (empty to clear search).
- (void)search:(NSString *)query;

/// Clears the current search.
- (void)clearSearch;

/// Navigates to the next match (wraps around).
- (void)nextMatch;

/// Navigates to the previous match (wraps around).
- (void)previousMatch;

/// Checks if a given node matches the current search query.
/// @param node The node to check.
/// @return YES if the node matches (or no search is active), NO otherwise.
- (BOOL)nodeMatchesSearch:(DEJNode *)node;

/// Checks if a given node is the current match.
/// @param node The node to check.
/// @return YES if the node is the current highlighted match.
- (BOOL)isCurrentMatch:(DEJNode *)node;

@end

NS_ASSUME_NONNULL_END
