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

#import "DEJSearchController.h"

#import "DEJNode.h"

@interface DEJSearchController ()
@property (nonatomic, copy) NSString *searchQuery;
@property (nonatomic, copy) NSArray<DEJNode *> *matchingNodes;
@property (nonatomic) NSInteger currentMatchIndex;
@end

@implementation DEJSearchController

- (instancetype)init
{
  if (self = [super init]) {
    _searchQuery = @"";
    _matchingNodes = @[];
    _currentMatchIndex = -1;
  }
  return self;
}

#pragma mark - Properties

- (DEJNode *)currentMatch
{
  if (_currentMatchIndex >= 0 && static_cast<NSUInteger>(_currentMatchIndex) < _matchingNodes.count) {
    return _matchingNodes[_currentMatchIndex];
  }
  return nil;
}

- (NSUInteger)matchCount
{
  return _matchingNodes.count;
}

- (BOOL)hasActiveSearch
{
  return _searchQuery.length > 0;
}

#pragma mark - Search

- (void)search:(NSString *)query
{
  NSString *trimmedQuery = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

  if ([trimmedQuery isEqualToString:_searchQuery]) {
    return;
  }

  _searchQuery = [trimmedQuery copy];

  if (_searchQuery.length == 0) {
    [self clearSearch];
    return;
  }

  // Perform depth-first search
  NSMutableArray<DEJNode *> *results = [NSMutableArray array];
  if (_rootNode != nil) {
    [self searchNode:_rootNode query:_searchQuery results:results];
  }

  _matchingNodes = [results copy];
  _currentMatchIndex = _matchingNodes.count > 0 ? 0 : -1;

  [_delegate searchControllerDidUpdateResults];

  if (self.currentMatch != nil) {
    [_delegate searchControllerDidChangeCurrentMatch:self.currentMatch];
  }
}

- (void)clearSearch
{
  _searchQuery = @"";
  _matchingNodes = @[];
  _currentMatchIndex = -1;

  [_delegate searchControllerDidUpdateResults];
  [_delegate searchControllerDidChangeCurrentMatch:nil];
}

#pragma mark - Navigation

- (void)nextMatch
{
  if (_matchingNodes.count == 0) {
    return;
  }

  _currentMatchIndex = (_currentMatchIndex + 1) % static_cast<NSInteger>(_matchingNodes.count);
  [_delegate searchControllerDidChangeCurrentMatch:self.currentMatch];
}

- (void)previousMatch
{
  if (_matchingNodes.count == 0) {
    return;
  }

  _currentMatchIndex = _currentMatchIndex - 1;
  if (_currentMatchIndex < 0) {
    _currentMatchIndex = static_cast<NSInteger>(_matchingNodes.count) - 1;
  }
  [_delegate searchControllerDidChangeCurrentMatch:self.currentMatch];
}

#pragma mark - Match Checking

- (BOOL)nodeMatchesSearch:(DEJNode *)node
{
  if (!self.hasActiveSearch) {
    return NO;
  }

  return [_matchingNodes containsObject:node];
}

- (BOOL)isCurrentMatch:(DEJNode *)node
{
  return node != nil && node == self.currentMatch;
}

#pragma mark - Private

- (void)searchNode:(DEJNode *)node query:(NSString *)query results:(NSMutableArray<DEJNode *> *)results
{
  // Check if this node matches
  if ([self nodeMatchesQuery:node query:query]) {
    [results addObject:node];
  }

  // Recursively search children (depth-first)
  for (DEJNode *child in node.children) {
    [self searchNode:child query:query results:results];
  }
}

- (BOOL)nodeMatchesQuery:(DEJNode *)node query:(NSString *)query
{
  // Case-insensitive search in key
  if (node.key != nil) {
    NSRange keyRange = [node.key rangeOfString:query options:NSCaseInsensitiveSearch];
    if (keyRange.location != NSNotFound) {
      return YES;
    }
  }

  // Case-insensitive search in value (for string and number types)
  NSString *valueString = nil;
  switch (node.type) {
    case DEJNodeTypeString:
      valueString = node.value;
      break;
    case DEJNodeTypeNumber:
      valueString = [node.value description];
      break;
    case DEJNodeTypeBoolean:
      valueString = [node.value boolValue] ? @"true" : @"false";
      break;
    case DEJNodeTypeNull:
      valueString = @"null";
      break;
    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
      // Containers don't have searchable values, only keys
      break;
    case DEJNodeTypeOpaque:
      break;
    default:
      break;
  }

  if (valueString != nil) {
    NSRange valueRange = [valueString rangeOfString:query options:NSCaseInsensitiveSearch];
    if (valueRange.location != NSNotFound) {
      return YES;
    }
  }

  return NO;
}

@end
