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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Result of a fuzzy search operation.
 *
 * This class represents the result of matching a query against target data,
 * including cost metrics and position information.
 */
@interface DEFuzzySearchResult : NSObject
/**
 * Cost of the match.
 * Higher value means query is further away from direct match of target data.
 */
@property (nonatomic, readonly) NSInteger cost;

/**
 * Index where matched result starts in the original data.
 */
@property (nonatomic, readonly) NSInteger startIndex;

/**
 * Length of the match in the original data.
 */
@property (nonatomic, readonly) NSInteger length;

- (instancetype)initWithCost:(NSInteger)cost startIndex:(NSInteger)startIndex length:(NSInteger)length;

D_INIT_AND_NEW_UNAVAILABLE

@end

/**
 * A reusable fuzzy search utility class.
 *
 * This implements a modified Damerau–Levenshtein distance algorithm with optimizations
 * for ignoring prefix costs and handling character transpositions.
 */
@interface DEFuzzySearchMatcher : NSObject

/**
 * Calculates fuzzy match cost and position information.
 *
 * @param targetString Existing data in which query is being searched
 * @param query String which is being searched in the targetString
 * @param ignorePrefixCost If YES, prefix mismatch is ignored (costs 0)
 * @return Result containing cost and matched region information
 */
- (DEFuzzySearchResult *)matchString:(NSString *)targetString
                           withQuery:(NSString *)query
                    ignorePrefixCost:(BOOL)ignorePrefixCost;

/**
 * Simplified fuzzy matching that returns a boolean result.
 * Uses ignorePrefixCost=YES and considers matches with cost <= maxCost as successful.
 *
 * @param targetString The string to search within
 * @param query The search query to match
 * @return YES if the query fuzzy matches the target string within acceptable cost
 */
- (BOOL)fuzzyMatchString:(NSString *)targetString withQuery:(NSString *)query;

/**
 * Configures the maximum cost threshold for boolean fuzzy matching.
 * Default is calculated based on query length. Lower values are more strict.
 *
 * @param maxCost Maximum cost threshold for considering a match successful
 */
- (void)setMaxCost:(NSInteger)maxCost;

@end

NS_ASSUME_NONNULL_END
