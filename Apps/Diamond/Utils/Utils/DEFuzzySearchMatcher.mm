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

#import "DEFuzzySearchMatcher.h"

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const NSInteger kMaxQueryLength = 25;

typedef NS_ENUM(NSInteger, DEFuzzySearchOperation) {
  DEFuzzySearchOperationDeletion,
  DEFuzzySearchOperationInsertion,
  DEFuzzySearchOperationSubstitution,
  DEFuzzySearchOperationTransposition,
};

@interface DEFuzzySearchOperationInfo : NSObject
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly) DEFuzzySearchOperation operation;
@property (nonatomic, readonly) NSInteger cost;
@property (nonatomic, readonly) NSInteger length;
@property (nonatomic, readonly) NSInteger additionalValue;

- (instancetype)initWithOperation:(DEFuzzySearchOperation)operation
                             cost:(NSInteger)cost
                           length:(NSInteger)length
                  additionalValue:(NSInteger)additionalValue NS_DESIGNATED_INITIALIZER;

+ (instancetype)deletionOperation;
+ (instancetype)insertionOperation;
+ (instancetype)substitutionOperationWithCost:(NSInteger)cost;
+ (instancetype)transpositionOperationWithCost:(NSInteger)cost;

@end

@interface DEFuzzySearchState : NSObject
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly) NSInteger cost;
@property (nonatomic, readonly) NSInteger length;
@property (nonatomic, readonly, strong) NSArray<DEFuzzySearchOperationInfo *> *operations;

- (instancetype)initWithOperations:(NSArray<DEFuzzySearchOperationInfo *> *)operations;
- (instancetype)initWithCost:(NSInteger)cost
                      length:(NSInteger)length
                  operations:(NSArray<DEFuzzySearchOperationInfo *> *)operations NS_DESIGNATED_INITIALIZER;

- (DEFuzzySearchState *)addOperation:(DEFuzzySearchOperationInfo *)operation;
- (NSComparisonResult)compare:(DEFuzzySearchState *)other;

@end

@implementation DEFuzzySearchResult

- (instancetype)initWithCost:(NSInteger)cost startIndex:(NSInteger)startIndex length:(NSInteger)length
{
  self = [super init];
  if (self) {
    _cost = cost;
    _startIndex = startIndex;
    _length = length;
  }
  return self;
}

- (NSComparisonResult)compare:(DEFuzzySearchResult *)other
{
  if (self.cost < other.cost) {
    return NSOrderedAscending;
  } else if (self.cost > other.cost) {
    return NSOrderedDescending;
  } else {
    // Same cost, prefer longer match
    if (self.length > other.length) {
      return NSOrderedAscending;
    } else if (self.length < other.length) {
      return NSOrderedDescending;
    } else {
      return NSOrderedSame;
    }
  }
}

@end

@implementation DEFuzzySearchOperationInfo

- (instancetype)initWithOperation:(DEFuzzySearchOperation)operation
                             cost:(NSInteger)cost
                           length:(NSInteger)length
                  additionalValue:(NSInteger)additionalValue
{
  self = [super init];
  if (self) {
    _operation = operation;
    _cost = cost;
    _length = length;
    _additionalValue = additionalValue;
  }
  return self;
}

+ (instancetype)deletionOperation
{
  return [[self alloc] initWithOperation:DEFuzzySearchOperationDeletion cost:1 length:1 additionalValue:0];
}

+ (instancetype)insertionOperation
{
  return [[self alloc] initWithOperation:DEFuzzySearchOperationInsertion cost:1 length:0 additionalValue:0];
}

+ (instancetype)substitutionOperationWithCost:(NSInteger)cost
{
  return [[self alloc] initWithOperation:DEFuzzySearchOperationSubstitution cost:cost length:1 additionalValue:cost];
}

+ (instancetype)transpositionOperationWithCost:(NSInteger)cost
{
  return [[self alloc] initWithOperation:DEFuzzySearchOperationTransposition
                                    cost:1 + cost
                                  length:2
                         additionalValue:cost];
}

@end

@implementation DEFuzzySearchState

- (instancetype)initWithOperations:(NSArray<DEFuzzySearchOperationInfo *> *)operations
{
  NSInteger cost = 0;
  NSInteger length = 0;
  for (DEFuzzySearchOperationInfo *operation in operations) {
    cost += operation.cost;
    length += operation.length;
  }
  return [self initWithCost:cost length:length operations:operations];
}

- (instancetype)initWithCost:(NSInteger)cost
                      length:(NSInteger)length
                  operations:(NSArray<DEFuzzySearchOperationInfo *> *)operations
{
  self = [super init];
  if (self) {
    _cost = cost;
    _length = length;
    _operations = [operations copy];
  }
  return self;
}

- (DEFuzzySearchState *)addOperation:(DEFuzzySearchOperationInfo *)operation
{
  NSArray<DEFuzzySearchOperationInfo *> *newOperations = [self.operations arrayByAddingObject:operation];
  return [[DEFuzzySearchState alloc] initWithCost:self.cost + operation.cost
                                           length:self.length + operation.length
                                       operations:newOperations];
}

- (NSComparisonResult)compare:(DEFuzzySearchState *)other
{
  if (self.cost < other.cost) {
    return NSOrderedAscending;
  } else if (self.cost > other.cost) {
    return NSOrderedDescending;
  } else {
    // Same cost, prefer longer match
    if (self.length > other.length) {
      return NSOrderedAscending;
    } else if (self.length < other.length) {
      return NSOrderedDescending;
    } else {
      return NSOrderedSame;
    }
  }
}

@end

@implementation DEFuzzySearchMatcher {
  NSInteger _maxCost;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _maxCost = -1; // Use automatic calculation based on query length
  }
  return self;
}

- (void)setMaxCost:(NSInteger)maxCost
{
  _maxCost = maxCost;
}

- (BOOL)fuzzyMatchString:(NSString *)targetString withQuery:(NSString *)query
{
  DEFuzzySearchResult *result = [self matchString:targetString withQuery:query ignorePrefixCost:YES];

  NSInteger maxCost = _maxCost;
  if (maxCost < 0) {
    // Auto-calculate based on query length - allow 1 error per 3 characters
    maxCost = MAX(1, query.length / 3);
  }

  return result.cost <= maxCost;
}

- (DEFuzzySearchResult *)matchString:(NSString *)targetString
                           withQuery:(NSString *)query
                    ignorePrefixCost:(BOOL)ignorePrefixCost
{
  if (!targetString || !query) {
    return [[DEFuzzySearchResult alloc] initWithCost:INT_MAX startIndex:0 length:0];
  }

  const char *dataBytes = [targetString UTF8String];
  const char *queryBytes = [query UTF8String];

  if (!dataBytes || !queryBytes) {
    return [[DEFuzzySearchResult alloc] initWithCost:INT_MAX startIndex:0 length:0];
  }

  NSInteger dataLength = strlen(dataBytes);
  NSInteger queryLength = strlen(queryBytes);
  NSInteger maxLength = MAX(dataLength, queryLength);

  DEFuzzySearchResult *currentBest = [[DEFuzzySearchResult alloc] initWithCost:maxLength startIndex:0 length:0];

  if (queryLength == 0 || queryLength > kMaxQueryLength) {
    return currentBest;
  }

  NSInteger columns = queryLength + 1;
  NSInteger matrixSize = 3 * columns;
  NSMutableArray<DEFuzzySearchState *> *matrix = [NSMutableArray arrayWithCapacity:matrixSize];

  // Initialize matrix with empty states
  for (NSInteger i = 0; i < matrixSize; i++) {
    [matrix addObject:[[DEFuzzySearchState alloc] initWithOperations:@[]]];
  }

  // Offsets of corresponding rows
  NSInteger prePreviousRow = 0 * columns;
  NSInteger previousRow = 1 * columns;
  NSInteger currentRow = 2 * columns;

  // Initialize first two rows
  NSMutableArray<DEFuzzySearchOperationInfo *> *operations = [NSMutableArray array];
  for (NSInteger i = 0; i < columns; i++) {
    // Target query can be reached from empty source data by inserting every character
    matrix[prePreviousRow + i] = [[DEFuzzySearchState alloc] initWithOperations:[operations copy]];
    matrix[previousRow + i] = [[DEFuzzySearchState alloc] initWithOperations:[operations copy]];
    [operations addObject:[DEFuzzySearchOperationInfo insertionOperation]];
  }

  // Iterate over target data
  for (NSInteger i = 0; i < dataLength; i++) {
    // To ignore prefix mismatches, cost should be 0, otherwise it should be maximum of possible cost
    if (ignorePrefixCost) {
      // No deletion cost of extra characters
      matrix[currentRow + 0] = [[DEFuzzySearchState alloc] initWithOperations:@[]];
    } else {
      // Delete whole prefix as an initial cost
      NSMutableArray<DEFuzzySearchOperationInfo *> *deleteOperations = [NSMutableArray array];
      for (NSInteger j = 0; j <= i; j++) {
        [deleteOperations addObject:[DEFuzzySearchOperationInfo deletionOperation]];
      }
      matrix[currentRow + 0] = [[DEFuzzySearchState alloc] initWithOperations:deleteOperations];
    }

    // Iterate over query
    for (NSInteger j = 0; j < columns - 1; j++) {
      DEFuzzySearchState *deletionCostState =
        [matrix[previousRow + j + 1] addOperation:[DEFuzzySearchOperationInfo deletionOperation]];
      DEFuzzySearchState *insertionCostState =
        [matrix[currentRow + j] addOperation:[DEFuzzySearchOperationInfo insertionOperation]];

      NSInteger substitutionCost = (dataBytes[i] == queryBytes[j]) ? 0 : 1;
      DEFuzzySearchOperationInfo *substitutionOp =
        [DEFuzzySearchOperationInfo substitutionOperationWithCost:substitutionCost];
      DEFuzzySearchState *substitutionCostState = [matrix[previousRow + j] addOperation:substitutionOp];

      DEFuzzySearchState *bestCostState = [self minState:deletionCostState
                                                  other1:insertionCostState
                                                  other2:substitutionCostState];

      if (i > 0 && j > 0) {
        // Check for transposition
        NSInteger transpositionCost = 0;
        if (dataBytes[i] == queryBytes[j - 1]) {
          transpositionCost += 0;
        } else {
          transpositionCost += 1;
        }
        if (dataBytes[i - 1] == queryBytes[j]) {
          transpositionCost += 0;
        } else {
          transpositionCost += 1;
        }

        DEFuzzySearchOperationInfo *transpositionOp =
          [DEFuzzySearchOperationInfo transpositionOperationWithCost:transpositionCost];
        DEFuzzySearchState *transpositionCostState = [matrix[prePreviousRow + j - 1] addOperation:transpositionOp];
        bestCostState = [self minState:bestCostState other1:transpositionCostState other2:nil];
      }

      matrix[currentRow + j + 1] = bestCostState;
    }

    DEFuzzySearchState *currentState = matrix[currentRow + columns - 1];
    DEFuzzySearchResult *current = [[DEFuzzySearchResult alloc] initWithCost:currentState.cost
                                                                  startIndex:i - currentState.length + 1
                                                                      length:currentState.length];

    // To ignore suffixes choose the best match
    if ([current compare:currentBest] == NSOrderedAscending) {
      currentBest = current;
    }

    NSInteger tmp = prePreviousRow;
    prePreviousRow = previousRow;
    previousRow = currentRow;
    currentRow = tmp;
  }

  return currentBest;
}

- (DEFuzzySearchState *)minState:(DEFuzzySearchState *)state1
                          other1:(nullable DEFuzzySearchState *)state2
                          other2:(nullable DEFuzzySearchState *)state3
{
  DEFuzzySearchState *result = state1;

  if (state2 && [state2 compare:result] == NSOrderedAscending) {
    result = state2;
  }

  if (state3 && [state3 compare:result] == NSOrderedAscending) {
    result = state3;
  }

  return result;
}

@end

NS_ASSUME_NONNULL_END
