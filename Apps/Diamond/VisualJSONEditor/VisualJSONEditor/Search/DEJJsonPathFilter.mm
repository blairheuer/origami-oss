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

#import "DEJJsonPathFilter.h"

#import "DEJNode.h"

#pragma mark - Token Types

typedef NS_ENUM(NSInteger, DEJJsonPathTokenType) {
  DEJJsonPathTokenTypeRoot,
  DEJJsonPathTokenTypeDot,
  DEJJsonPathTokenTypeDoubleDot,
  DEJJsonPathTokenTypeWildcard,
  DEJJsonPathTokenTypeBracketOpen,
  DEJJsonPathTokenTypeBracketClose,
  DEJJsonPathTokenTypeColon,
  DEJJsonPathTokenTypeComma,
  DEJJsonPathTokenTypeQuestion,
  DEJJsonPathTokenTypeParenOpen,
  DEJJsonPathTokenTypeParenClose,
  DEJJsonPathTokenTypeAt,
  DEJJsonPathTokenTypeIdentifier,
  DEJJsonPathTokenTypeNumber,
  DEJJsonPathTokenTypeString,
  DEJJsonPathTokenTypeOperator,
  DEJJsonPathTokenTypeEnd,
  DEJJsonPathTokenTypeError,
};

#pragma mark - Token

@interface DEJJsonPathToken : NSObject
@property (nonatomic, assign) DEJJsonPathTokenType type;
@property (nonatomic, copy) NSString *value;
@property (nonatomic, assign) NSUInteger position;
+ (instancetype)tokenWithType:(DEJJsonPathTokenType)type value:(NSString *)value position:(NSUInteger)position;
@end

@implementation DEJJsonPathToken
+ (instancetype)tokenWithType:(DEJJsonPathTokenType)type value:(NSString *)value position:(NSUInteger)position
{
  DEJJsonPathToken *token = [[DEJJsonPathToken alloc] init];
  token.type = type;
  token.value = value ?: @"";
  token.position = position;
  return token;
}

@end

#pragma mark - Tokenizer

@interface DEJJsonPathTokenizer : NSObject
- (instancetype)initWithInput:(NSString *)input;
- (DEJJsonPathToken *)nextToken;
- (DEJJsonPathToken *)peekToken;
@end

@implementation DEJJsonPathTokenizer {
  NSString *_input;
  NSUInteger _pos;
  DEJJsonPathToken *_peeked;
}

- (instancetype)initWithInput:(NSString *)input
{
  if (self = [super init]) {
    _input = input ?: @"";
    _pos = 0;
  }
  return self;
}

- (unichar)current
{
  return _pos >= _input.length ? 0 : [_input characterAtIndex:_pos];
}

- (unichar)peek
{
  return _pos + 1 >= _input.length ? 0 : [_input characterAtIndex:_pos + 1];
}

- (void)advance
{
  if (_pos < _input.length) {
    _pos++;
  }
}

- (void)skipWhitespace
{
  while (_pos < _input.length && [[NSCharacterSet whitespaceCharacterSet] characterIsMember:[self current]]) {
    [self advance];
  }
}

- (DEJJsonPathToken *)peekToken
{
  if (!_peeked) {
    _peeked = [self nextToken];
  }
  return _peeked;
}

- (DEJJsonPathToken *)nextToken
{
  if (_peeked) {
    DEJJsonPathToken *token = _peeked;
    _peeked = nil;
    return token;
  }

  [self skipWhitespace];
  if (_pos >= _input.length) {
    return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeEnd value:nil position:_pos];
  }

  NSUInteger start = _pos;
  unichar c = [self current];

  switch (c) {
    case '$':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeRoot value:@"$" position:start];
    case '@':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeAt value:@"@" position:start];
    case '.':
      [self advance];
      if ([self current] == '.') {
        [self advance];
        return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeDoubleDot value:@".." position:start];
      }
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeDot value:@"." position:start];
    case '*':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeWildcard value:@"*" position:start];
    case '[':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeBracketOpen value:@"[" position:start];
    case ']':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeBracketClose value:@"]" position:start];
    case ':':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeColon value:@":" position:start];
    case ',':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeComma value:@"," position:start];
    case '?':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeQuestion value:@"?" position:start];
    case '(':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeParenOpen value:@"(" position:start];
    case ')':
      [self advance];
      return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeParenClose value:@")" position:start];
    case '=':
    case '<':
    case '>':
    case '!':
      return [self readOperator];
    case '"':
    case '\'':
      return [self readStringWithQuote:c];
    default:
      break;
  }

  if (isdigit(c) || (c == '-' && isdigit([self peek]))) {
    return [self readNumber];
  }
  if (isalpha(c) || c == '_') {
    return [self readIdentifier];
  }

  return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeError
                                   value:[NSString stringWithFormat:@"Unexpected character: %c", c]
                                position:start];
}

- (DEJJsonPathToken *)readIdentifier
{
  NSUInteger start = _pos;
  while (_pos < _input.length && (isalnum([self current]) || [self current] == '_')) {
    [self advance];
  }
  return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeIdentifier
                                   value:[_input substringWithRange:NSMakeRange(start, _pos - start)]
                                position:start];
}

- (DEJJsonPathToken *)readNumber
{
  NSUInteger start = _pos;
  if ([self current] == '-') {
    [self advance];
  }
  while (_pos < _input.length && isdigit([self current])) {
    [self advance];
  }
  return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeNumber
                                   value:[_input substringWithRange:NSMakeRange(start, _pos - start)]
                                position:start];
}

- (DEJJsonPathToken *)readStringWithQuote:(unichar)quote
{
  NSUInteger start = _pos;
  [self advance];
  NSMutableString *value = [NSMutableString string];
  while (_pos < _input.length && [self current] != quote) {
    if ([self current] == '\\' && [self peek] != 0) {
      [self advance];
      unichar escaped = [self current];
      if (escaped == 'n') {
        [value appendString:@"\n"];
      } else if (escaped == 't') {
        [value appendString:@"\t"];
      } else if (escaped == 'r') {
        [value appendString:@"\r"];
      } else {
        [value appendFormat:@"%c", escaped];
      }
      [self advance];
    } else {
      [value appendFormat:@"%c", [self current]];
      [self advance];
    }
  }
  if ([self current] != quote) {
    return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeError value:@"Unterminated string" position:start];
  }
  [self advance];
  return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeString value:value position:start];
}

- (DEJJsonPathToken *)readOperator
{
  NSUInteger start = _pos;
  unichar c = [self current];
  unichar n = [self peek];
  if ((c == '=' && n == '=') || (c == '!' && n == '=') || (c == '<' && n == '=') || (c == '>' && n == '=')) {
    [self advance];
    [self advance];
    return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeOperator
                                     value:[_input substringWithRange:NSMakeRange(start, 2)]
                                  position:start];
  }
  if (c == '<' || c == '>') {
    [self advance];
    return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeOperator
                                     value:[_input substringWithRange:NSMakeRange(start, 1)]
                                  position:start];
  }
  return [DEJJsonPathToken tokenWithType:DEJJsonPathTokenTypeError value:@"Invalid operator" position:start];
}

@end

#pragma mark - Segment Types

typedef NS_ENUM(NSInteger, DEJJsonPathSegmentType) {
  DEJJsonPathSegmentTypeRoot,
  DEJJsonPathSegmentTypeChild,
  DEJJsonPathSegmentTypeRecursiveDescent,
  DEJJsonPathSegmentTypeWildcard,
  DEJJsonPathSegmentTypeIndex,
  DEJJsonPathSegmentTypeSlice,
  DEJJsonPathSegmentTypeFilter,
  DEJJsonPathSegmentTypeUnion,
};

@interface DEJJsonPathSegment : NSObject
@property (nonatomic, assign) DEJJsonPathSegmentType type;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, assign) NSInteger index;
@property (nonatomic, assign) NSInteger sliceStart;
@property (nonatomic, assign) NSInteger sliceEnd;
@property (nonatomic, assign) NSInteger sliceStep;
@property (nonatomic, strong) NSArray *unionMembers;
@property (nonatomic, copy) NSString *filterExpression;
@end

@implementation DEJJsonPathSegment
- (instancetype)init
{
  if (self = [super init]) {
    _sliceEnd = -1;
    _sliceStep = 1;
  }
  return self;
}

@end

#pragma mark - Parsed Expression

@interface DEJJsonPathExpression : NSObject
@property (nonatomic, strong) NSMutableArray<DEJJsonPathSegment *> *segments;
@property (nonatomic, copy) NSString *originalPath;
@property (nonatomic, assign) BOOL isValid;
@property (nonatomic, copy) NSString *errorMessage;
@end

@implementation DEJJsonPathExpression
- (instancetype)init
{
  if (self = [super init]) {
    _segments = [NSMutableArray array];
  }
  return self;
}

@end

#pragma mark - Result Implementation

@implementation DEJJsonPathResult

- (instancetype)initWithNode:(DEJNode *)node path:(NSString *)path
{
  if (self = [super init]) {
    _node = node;
    _path = [path copy];
  }
  return self;
}

@end

#pragma mark - Filter Implementation

@interface DEJJsonPathFilter ()
+ (DEJJsonPathExpression *)parseExpression:(NSString *)path;
+ (void)evaluateExpression:(DEJJsonPathExpression *)expr
               fromSegment:(NSUInteger)segmentIndex
               currentNode:(DEJNode *)node
               currentPath:(NSString *)path
                  rootNode:(DEJNode *)rootNode
                   results:(NSMutableArray<DEJJsonPathResult *> *)results;
+ (DEJNode *)childOfNode:(DEJNode *)node withKey:(NSString *)key;
+ (NSString *)appendKey:(NSString *)key toPath:(NSString *)path;
@end

@implementation DEJJsonPathFilter

#pragma mark - Parsing

+ (DEJJsonPathExpression *)parseExpression:(NSString *)path
{
  DEJJsonPathExpression *expr = [[DEJJsonPathExpression alloc] init];
  expr.originalPath = path;

  if (path.length == 0) {
    expr.errorMessage = @"Empty path";
    return expr;
  }

  DEJJsonPathTokenizer *tokenizer = [[DEJJsonPathTokenizer alloc] initWithInput:path];
  DEJJsonPathToken *token = [tokenizer nextToken];

  // $ is optional - if present, consume it; otherwise path starts with . or [
  if (token.type == DEJJsonPathTokenTypeRoot) {
    // Consume the optional root token
    token = [tokenizer nextToken];
  } else if (token.type != DEJJsonPathTokenTypeDot && token.type != DEJJsonPathTokenTypeDoubleDot &&
             token.type != DEJJsonPathTokenTypeBracketOpen) {
    expr.errorMessage = @"Path must start with '$', '.', or '['";
    return expr;
  }

  // Add implicit root segment
  DEJJsonPathSegment *rootSegment = [[DEJJsonPathSegment alloc] init];
  rootSegment.type = DEJJsonPathSegmentTypeRoot;
  [expr.segments addObject:rootSegment];

  // Process remaining tokens
  while (YES) {
    if (token.type == DEJJsonPathTokenTypeEnd) {
      break;
    }
    if (token.type == DEJJsonPathTokenTypeError) {
      expr.errorMessage = token.value;
      return expr;
    }

    DEJJsonPathSegment *segment = [[DEJJsonPathSegment alloc] init];

    if (token.type == DEJJsonPathTokenTypeDot) {
      DEJJsonPathToken *next = [tokenizer nextToken];
      if (next.type == DEJJsonPathTokenTypeWildcard) {
        segment.type = DEJJsonPathSegmentTypeWildcard;
      } else if (next.type == DEJJsonPathTokenTypeIdentifier) {
        segment.type = DEJJsonPathSegmentTypeChild;
        segment.key = next.value;
      } else if (next.type == DEJJsonPathTokenTypeNumber) {
        // Origami extension: .0, .1, etc. for array index access
        NSInteger indexValue = [next.value integerValue];
        if (indexValue >= 0) {
          segment.type = DEJJsonPathSegmentTypeIndex;
          segment.index = indexValue;
        } else {
          expr.errorMessage = @"Negative indices must use bracket notation [-1]";
          return expr;
        }
      } else {
        expr.errorMessage = @"Expected identifier, number, or '*' after '.'";
        return expr;
      }
    } else if (token.type == DEJJsonPathTokenTypeDoubleDot) {
      segment.type = DEJJsonPathSegmentTypeRecursiveDescent;
      DEJJsonPathToken *next = [tokenizer peekToken];
      if (next.type == DEJJsonPathTokenTypeWildcard) {
        [tokenizer nextToken];
      } else if (next.type == DEJJsonPathTokenTypeIdentifier) {
        [tokenizer nextToken];
        segment.key = next.value;
      }
    } else if (token.type == DEJJsonPathTokenTypeBracketOpen) {
      DEJJsonPathToken *inner = [tokenizer nextToken];

      if (inner.type == DEJJsonPathTokenTypeWildcard) {
        segment.type = DEJJsonPathSegmentTypeWildcard;
        if ([tokenizer nextToken].type != DEJJsonPathTokenTypeBracketClose) {
          expr.errorMessage = @"Expected ']' after '[*'";
          return expr;
        }
      } else if (inner.type == DEJJsonPathTokenTypeQuestion) {
        segment.type = DEJJsonPathSegmentTypeFilter;
        if ([tokenizer nextToken].type != DEJJsonPathTokenTypeParenOpen) {
          expr.errorMessage = @"Expected '(' after '[?'";
          return expr;
        }
        NSMutableString *filterExpr = [NSMutableString string];
        NSInteger parenDepth = 1;
        while (parenDepth > 0) {
          DEJJsonPathToken *ft = [tokenizer nextToken];
          if (ft.type == DEJJsonPathTokenTypeEnd) {
            expr.errorMessage = @"Unterminated filter expression";
            return expr;
          }
          if (ft.type == DEJJsonPathTokenTypeParenOpen) {
            parenDepth++;
            [filterExpr appendString:@"("];
          } else if (ft.type == DEJJsonPathTokenTypeParenClose) {
            parenDepth--;
            if (parenDepth > 0) {
              [filterExpr appendString:@")"];
            }
          } else {
            [filterExpr appendString:ft.value];
          }
        }
        segment.filterExpression = filterExpr;
        if ([tokenizer nextToken].type != DEJJsonPathTokenTypeBracketClose) {
          expr.errorMessage = @"Expected ']' after filter expression";
          return expr;
        }
      } else if (inner.type == DEJJsonPathTokenTypeNumber) {
        NSInteger firstNum = [inner.value integerValue];
        DEJJsonPathToken *next = [tokenizer nextToken];
        if (next.type == DEJJsonPathTokenTypeBracketClose) {
          segment.type = DEJJsonPathSegmentTypeIndex;
          segment.index = firstNum;
        } else if (next.type == DEJJsonPathTokenTypeColon) {
          segment.type = DEJJsonPathSegmentTypeSlice;
          segment.sliceStart = firstNum;
          DEJJsonPathToken *endToken = [tokenizer nextToken];
          if (endToken.type == DEJJsonPathTokenTypeNumber) {
            segment.sliceEnd = [endToken.value integerValue];
            if ([tokenizer nextToken].type != DEJJsonPathTokenTypeBracketClose) {
              expr.errorMessage = @"Expected ']' after slice";
              return expr;
            }
          } else if (endToken.type == DEJJsonPathTokenTypeBracketClose) {
            segment.sliceEnd = -1;
          } else {
            expr.errorMessage = @"Expected number or ']' after ':'";
            return expr;
          }
        } else if (next.type == DEJJsonPathTokenTypeComma) {
          segment.type = DEJJsonPathSegmentTypeUnion;
          NSMutableArray *members = [NSMutableArray arrayWithObject:@(firstNum)];
          while (YES) {
            DEJJsonPathToken *member = [tokenizer nextToken];
            if (member.type == DEJJsonPathTokenTypeNumber) {
              [members addObject:@([member.value integerValue])];
            } else if (member.type == DEJJsonPathTokenTypeString) {
              [members addObject:member.value];
            } else {
              expr.errorMessage = @"Expected number or string in union";
              return expr;
            }
            DEJJsonPathToken *sep = [tokenizer nextToken];
            if (sep.type == DEJJsonPathTokenTypeBracketClose) {
              break;
            }
            if (sep.type != DEJJsonPathTokenTypeComma) {
              expr.errorMessage = @"Expected ',' or ']' in union";
              return expr;
            }
          }
          segment.unionMembers = members;
        } else {
          expr.errorMessage = @"Unexpected token after index";
          return expr;
        }
      } else if (inner.type == DEJJsonPathTokenTypeString || inner.type == DEJJsonPathTokenTypeIdentifier) {
        NSString *key = inner.value;
        DEJJsonPathToken *next = [tokenizer nextToken];
        if (next.type == DEJJsonPathTokenTypeBracketClose) {
          segment.type = DEJJsonPathSegmentTypeChild;
          segment.key = key;
        } else if (next.type == DEJJsonPathTokenTypeComma) {
          segment.type = DEJJsonPathSegmentTypeUnion;
          NSMutableArray *members = [NSMutableArray arrayWithObject:key];
          while (YES) {
            DEJJsonPathToken *member = [tokenizer nextToken];
            if (member.type == DEJJsonPathTokenTypeString || member.type == DEJJsonPathTokenTypeIdentifier) {
              [members addObject:member.value];
            } else if (member.type == DEJJsonPathTokenTypeNumber) {
              [members addObject:@([member.value integerValue])];
            } else {
              expr.errorMessage = @"Expected string or number in union";
              return expr;
            }
            DEJJsonPathToken *sep = [tokenizer nextToken];
            if (sep.type == DEJJsonPathTokenTypeBracketClose) {
              break;
            }
            if (sep.type != DEJJsonPathTokenTypeComma) {
              expr.errorMessage = @"Expected ',' or ']' in union";
              return expr;
            }
          }
          segment.unionMembers = members;
        } else {
          expr.errorMessage = @"Expected ']' or ',' after key";
          return expr;
        }
      } else if (inner.type == DEJJsonPathTokenTypeColon) {
        segment.type = DEJJsonPathSegmentTypeSlice;
        segment.sliceStart = 0;
        DEJJsonPathToken *endToken = [tokenizer nextToken];
        if (endToken.type == DEJJsonPathTokenTypeNumber) {
          segment.sliceEnd = [endToken.value integerValue];
        } else {
          expr.errorMessage = @"Expected number after ':'";
          return expr;
        }
        if ([tokenizer nextToken].type != DEJJsonPathTokenTypeBracketClose) {
          expr.errorMessage = @"Expected ']' after slice";
          return expr;
        }
      } else {
        expr.errorMessage = @"Unexpected token in brackets";
        return expr;
      }
    } else {
      expr.errorMessage = [NSString stringWithFormat:@"Unexpected token: %@", token.value];
      return expr;
    }

    [expr.segments addObject:segment];
    token = [tokenizer nextToken];
  }

  expr.isValid = YES;
  return expr;
}

#pragma mark - Public API

+ (BOOL)isValidPath:(NSString *)path
{
  return [self parseExpression:path].isValid;
}

+ (NSString *)errorForPath:(NSString *)path
{
  DEJJsonPathExpression *expr = [self parseExpression:path];
  return expr.isValid ? nil : expr.errorMessage;
}

+ (NSArray<DEJJsonPathResult *> *)queryWithPath:(NSString *)path rootNode:(DEJNode *)rootNode
{
  DEJJsonPathExpression *expr = [self parseExpression:path];
  if (!expr.isValid || rootNode == nil) {
    return @[];
  }
  NSMutableArray<DEJJsonPathResult *> *results = [NSMutableArray array];
  [self evaluateExpression:expr fromSegment:0 currentNode:rootNode currentPath:@"$" rootNode:rootNode results:results];
  return results;
}

+ (NSArray<DEJNode *> *)nodesMatchingPath:(NSString *)path rootNode:(DEJNode *)rootNode
{
  NSArray<DEJJsonPathResult *> *results = [self queryWithPath:path rootNode:rootNode];
  NSMutableArray<DEJNode *> *nodes = [NSMutableArray arrayWithCapacity:results.count];
  for (DEJJsonPathResult *result in results) {
    [nodes addObject:result.node];
  }
  return nodes;
}

+ (BOOL)node:(DEJNode *)node matchesPath:(NSString *)path rootNode:(DEJNode *)rootNode
{
  return [[self nodesMatchingPath:path rootNode:rootNode] containsObject:node];
}

#pragma mark - Evaluation

+ (void)evaluateExpression:(DEJJsonPathExpression *)expr
               fromSegment:(NSUInteger)segmentIndex
               currentNode:(DEJNode *)node
               currentPath:(NSString *)path
                  rootNode:(DEJNode *)rootNode
                   results:(NSMutableArray<DEJJsonPathResult *> *)results
{
  if (segmentIndex >= expr.segments.count) {
    [results addObject:[[DEJJsonPathResult alloc] initWithNode:node path:path]];
    return;
  }

  DEJJsonPathSegment *segment = expr.segments[segmentIndex];

  switch (segment.type) {
    case DEJJsonPathSegmentTypeRoot:
      [self evaluateExpression:expr
                   fromSegment:segmentIndex + 1
                   currentNode:rootNode
                   currentPath:@"$"
                      rootNode:rootNode
                       results:results];
      break;

    case DEJJsonPathSegmentTypeChild: {
      DEJNode *child = [self childOfNode:node withKey:segment.key];
      if (child) {
        [self evaluateExpression:expr
                     fromSegment:segmentIndex + 1
                     currentNode:child
                     currentPath:[self appendKey:segment.key toPath:path]
                        rootNode:rootNode
                         results:results];
      }
      break;
    }

    case DEJJsonPathSegmentTypeWildcard: {
      NSArray<DEJNode *> *children = node.children;
      for (NSUInteger i = 0; i < children.count; i++) {
        DEJNode *child = children[i];
        NSString *childPath = node.type == DEJNodeTypeArray ? [path stringByAppendingFormat:@"[%lu]", (unsigned long)i]
                                                            : [self appendKey:child.key toPath:path];
        [self evaluateExpression:expr
                     fromSegment:segmentIndex + 1
                     currentNode:child
                     currentPath:childPath
                        rootNode:rootNode
                         results:results];
      }
      break;
    }

    case DEJJsonPathSegmentTypeIndex: {
      if (node.type == DEJNodeTypeArray) {
        NSInteger idx = segment.index;
        NSInteger count = static_cast<NSInteger>(node.childCount);
        if (idx < 0) {
          idx = count + idx;
        }
        if (idx >= 0 && idx < count) {
          DEJNode *child = node.children[static_cast<NSUInteger>(idx)];
          [self evaluateExpression:expr
                       fromSegment:segmentIndex + 1
                       currentNode:child
                       currentPath:[path stringByAppendingFormat:@"[%ld]", (long)segment.index]
                          rootNode:rootNode
                           results:results];
        }
      }
      break;
    }

    case DEJJsonPathSegmentTypeSlice: {
      if (node.type == DEJNodeTypeArray) {
        NSInteger count = static_cast<NSInteger>(node.childCount);
        NSInteger start = segment.sliceStart < 0 ? count + segment.sliceStart : segment.sliceStart;
        NSInteger end = segment.sliceEnd < 0 ? count + segment.sliceEnd : segment.sliceEnd;
        if (segment.sliceEnd == -1 || end > count) {
          end = count;
        }
        if (start < 0) {
          start = 0;
        }
        for (NSInteger i = start; i < end; i += segment.sliceStep) {
          DEJNode *child = node.children[static_cast<NSUInteger>(i)];
          [self evaluateExpression:expr
                       fromSegment:segmentIndex + 1
                       currentNode:child
                       currentPath:[path stringByAppendingFormat:@"[%ld]", (long)i]
                          rootNode:rootNode
                           results:results];
        }
      }
      break;
    }

    case DEJJsonPathSegmentTypeRecursiveDescent: {
      NSArray<DEJJsonPathSegment *> *remainingSegments =
        [expr.segments subarrayWithRange:NSMakeRange(segmentIndex + 1, expr.segments.count - segmentIndex - 1)];
      [self evaluateRecursiveDescentWithKey:segment.key
                                currentNode:node
                                currentPath:path
                                   rootNode:rootNode
                          remainingSegments:remainingSegments
                                    results:results];
      break;
    }

    case DEJJsonPathSegmentTypeFilter: {
      if (node.type == DEJNodeTypeArray) {
        NSArray<DEJNode *> *children = node.children;
        for (NSUInteger i = 0; i < children.count; i++) {
          DEJNode *child = children[i];
          if ([self evaluateFilter:segment.filterExpression onNode:child rootNode:rootNode]) {
            [self evaluateExpression:expr
                         fromSegment:segmentIndex + 1
                         currentNode:child
                         currentPath:[path stringByAppendingFormat:@"[%lu]", (unsigned long)i]
                            rootNode:rootNode
                             results:results];
          }
        }
      }
      break;
    }

    case DEJJsonPathSegmentTypeUnion: {
      for (id member in segment.unionMembers) {
        if ([member isKindOfClass:[NSString class]]) {
          DEJNode *child = [self childOfNode:node withKey:member];
          if (child) {
            [self evaluateExpression:expr
                         fromSegment:segmentIndex + 1
                         currentNode:child
                         currentPath:[self appendKey:member toPath:path]
                            rootNode:rootNode
                             results:results];
          }
        } else if ([member isKindOfClass:[NSNumber class]]) {
          NSInteger idx = [member integerValue];
          if (node.type == DEJNodeTypeArray) {
            NSInteger count = static_cast<NSInteger>(node.childCount);
            if (idx < 0) {
              idx = count + idx;
            }
            if (idx >= 0 && idx < count) {
              DEJNode *child = node.children[static_cast<NSUInteger>(idx)];
              [self evaluateExpression:expr
                           fromSegment:segmentIndex + 1
                           currentNode:child
                           currentPath:[path stringByAppendingFormat:@"[%ld]", (long)[member integerValue]]
                              rootNode:rootNode
                               results:results];
            }
          }
        }
      }
      break;
    }

    default:
      break;
  }
}

+ (void)evaluateRecursiveDescentWithKey:(NSString *)key
                            currentNode:(DEJNode *)node
                            currentPath:(NSString *)path
                               rootNode:(DEJNode *)rootNode
                      remainingSegments:(NSArray<DEJJsonPathSegment *> *)remainingSegments
                                results:(NSMutableArray<DEJJsonPathResult *> *)results
{
  if (key.length > 0) {
    DEJNode *child = [self childOfNode:node withKey:key];
    if (child) {
      NSString *childPath = [self appendKey:key toPath:path];
      if (remainingSegments.count == 0) {
        [results addObject:[[DEJJsonPathResult alloc] initWithNode:child path:childPath]];
      } else {
        DEJJsonPathExpression *tempExpr = [[DEJJsonPathExpression alloc] init];
        [tempExpr.segments addObjectsFromArray:remainingSegments];
        [self evaluateExpression:tempExpr
                     fromSegment:0
                     currentNode:child
                     currentPath:childPath
                        rootNode:rootNode
                         results:results];
      }
    }
  } else if (remainingSegments.count == 0) {
    [results addObject:[[DEJJsonPathResult alloc] initWithNode:node path:path]];
  }

  NSArray<DEJNode *> *children = node.children;
  for (NSUInteger i = 0; i < children.count; i++) {
    DEJNode *child = children[i];
    NSString *childPath = node.type == DEJNodeTypeArray ? [path stringByAppendingFormat:@"[%lu]", (unsigned long)i]
                                                        : [self appendKey:child.key toPath:path];
    [self evaluateRecursiveDescentWithKey:key
                              currentNode:child
                              currentPath:childPath
                                 rootNode:rootNode
                        remainingSegments:remainingSegments
                                  results:results];
  }
}

#pragma mark - Filter Evaluation

+ (BOOL)evaluateFilter:(NSString *)filterExpr onNode:(DEJNode *)node rootNode:(DEJNode *)rootNode
{
  NSString *trimmed = [filterExpr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
  NSArray *operators = @[ @"==", @"!=", @">=", @"<=", @">", @"<" ];
  for (NSString *op in operators) {
    NSRange range = [trimmed rangeOfString:op];
    if (range.location != NSNotFound) {
      NSString *left = [[trimmed substringToIndex:range.location]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
      NSString *right = [[trimmed substringFromIndex:range.location + range.length]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
      id leftValue = [self evaluateValueExpression:left onNode:node];
      id rightValue = [self parseValueLiteral:right];
      if (leftValue == nil) {
        return NO;
      }
      return [self compareValue:leftValue withValue:rightValue usingOperator:op];
    }
  }
  if ([trimmed hasPrefix:@"@."]) {
    NSString *key = [trimmed substringFromIndex:2];
    return [self childOfNode:node withKey:key] != nil;
  }
  return NO;
}

+ (id)evaluateValueExpression:(NSString *)expr onNode:(DEJNode *)node
{
  if ([expr hasPrefix:@"@."]) {
    DEJNode *child = [self childOfNode:node withKey:[expr substringFromIndex:2]];
    return child ? child.value : nil;
  }
  return nil;
}

+ (id)parseValueLiteral:(NSString *)literal
{
  if (literal.length >= 2 &&
      (([literal hasPrefix:@"\""] && [literal hasSuffix:@"\""]) ||
       ([literal hasPrefix:@"'"] && [literal hasSuffix:@"'"]))) {
    return [literal substringWithRange:NSMakeRange(1, literal.length - 2)];
  }
  if ([literal isEqualToString:@"true"]) {
    return @YES;
  }
  if ([literal isEqualToString:@"false"]) {
    return @NO;
  }
  if ([literal isEqualToString:@"null"]) {
    return [NSNull null];
  }
  NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
  formatter.numberStyle = NSNumberFormatterDecimalStyle;
  NSNumber *number = [formatter numberFromString:literal];
  return number ?: literal;
}

+ (BOOL)compareValue:(id)left withValue:(id)right usingOperator:(NSString *)op
{
  if (left == nil || right == nil) {
    return [op isEqualToString:@"=="] ? (left == right) : ([op isEqualToString:@"!="] ? (left != right) : NO);
  }
  if ([left isKindOfClass:[NSNull class]] || [right isKindOfClass:[NSNull class]]) {
    BOOL bothNull = [left isKindOfClass:[NSNull class]] && [right isKindOfClass:[NSNull class]];
    return [op isEqualToString:@"=="] ? bothNull : ([op isEqualToString:@"!="] ? !bothNull : NO);
  }
  if ([left isKindOfClass:[NSString class]] && [right isKindOfClass:[NSString class]]) {
    NSComparisonResult cmp = [left compare:right];
    if ([op isEqualToString:@"=="]) {
      return cmp == NSOrderedSame;
    }
    if ([op isEqualToString:@"!="]) {
      return cmp != NSOrderedSame;
    }
    if ([op isEqualToString:@"<"]) {
      return cmp == NSOrderedAscending;
    }
    if ([op isEqualToString:@">"]) {
      return cmp == NSOrderedDescending;
    }
    if ([op isEqualToString:@"<="]) {
      return cmp != NSOrderedDescending;
    }
    if ([op isEqualToString:@">="]) {
      return cmp != NSOrderedAscending;
    }
  }
  if ([left isKindOfClass:[NSNumber class]] && [right isKindOfClass:[NSNumber class]]) {
    double l = [left doubleValue], r = [right doubleValue];
    if ([op isEqualToString:@"=="]) {
      return l == r;
    }
    if ([op isEqualToString:@"!="]) {
      return l != r;
    }
    if ([op isEqualToString:@"<"]) {
      return l < r;
    }
    if ([op isEqualToString:@">"]) {
      return l > r;
    }
    if ([op isEqualToString:@"<="]) {
      return l <= r;
    }
    if ([op isEqualToString:@">="]) {
      return l >= r;
    }
  }
  if ([left isKindOfClass:[NSNumber class]] && [right isKindOfClass:[NSString class]]) {
    NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    NSNumber *rightNum = [formatter numberFromString:right];
    if (rightNum) {
      return [self compareValue:left withValue:rightNum usingOperator:op];
    }
  }
  return [op isEqualToString:@"=="] ? [left isEqual:right] : ([op isEqualToString:@"!="] ? ![left isEqual:right] : NO);
}

#pragma mark - Helpers

+ (DEJNode *)childOfNode:(DEJNode *)node withKey:(NSString *)key
{
  if (node.type == DEJNodeTypeObject) {
    for (DEJNode *child in node.children) {
      if ([child.key isEqualToString:key]) {
        return child;
      }
    }
  }
  return nil;
}

+ (NSString *)appendKey:(NSString *)key toPath:(NSString *)path
{
  BOOL needsBracket = key.length == 0;
  if (!needsBracket) {
    for (NSUInteger i = 0; i < key.length; i++) {
      unichar c = [key characterAtIndex:i];
      if (!isalnum(c) && c != '_') {
        needsBracket = YES;
        break;
      }
    }
  }
  return needsBracket ? [path stringByAppendingFormat:@"['%@']", key] : [path stringByAppendingFormat:@".%@", key];
}

@end
