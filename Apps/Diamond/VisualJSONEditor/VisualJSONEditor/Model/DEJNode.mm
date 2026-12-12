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

#import "DEJNode.h"

#import <algorithm>

#import <Utils/DESafeAccess.h>

@interface DEJNode ()
@property (nonatomic, readwrite) DEJNodeType type;
@property (nonatomic, readwrite, strong) NSMutableArray<DEJNode *> *mutableChildren;
@property (nonatomic, readwrite, weak) DEJNode *parent;
@end

@implementation DEJNode

#pragma mark - Initialization

- (instancetype)initWithType:(DEJNodeType)type
{
  if (self = [super init]) {
    _type = type;
    _mutableChildren = [NSMutableArray array];
  }
  return self;
}

#pragma mark - Factory Methods

+ (instancetype)nodeFromJSONObject:(id)jsonObject key:(NSString *)key
{
  if (jsonObject == nil || [jsonObject isEqual:[NSNull null]]) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeNull];
    node.key = key;
    return node;
  }

  NSDictionary<NSString *, id> *dict = DESafeDictionary(jsonObject);

  if (dict) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeObject];
    node.key = key;

    // Sort keys for consistent ordering
    NSArray<NSString *> *sortedKeys = [[dict allKeys] sortedArrayUsingSelector:@selector(compare:)];
    for (NSString *childKey in sortedKeys) {
      id childValue = dict[childKey];
      DEJNode *child = [DEJNode nodeFromJSONObject:childValue key:childKey];
      [node addChild:child];
    }
    return node;
  }

  NSArray<id> *array = DESafeArray(jsonObject);
  if (array) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeArray];
    node.key = key;

    for (id item in array) {
      DEJNode *child = [DEJNode nodeFromJSONObject:item key:nil];
      [node addChild:child];
    }
    return node;
  }

  if (DESafeCastToClass(jsonObject, NSString)) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeString];
    node.key = key;
    node.value = jsonObject;
    return node;
  }

  NSNumber *number = DESafeNumber(jsonObject);
  if (number != nil) {
    // Check if this is a boolean (CFBooleanRef)
    if (strcmp([number objCType], @encode(BOOL)) == 0 || [jsonObject isKindOfClass:[@YES class]]) {
      DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeBoolean];
      node.key = key;
      node.value = number;
      return node;
    }

    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeNumber];
    node.key = key;
    node.value = number;
    return node;
  }

  // Fallback to string representation
  DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeString];
  node.key = key;
  node.value = [jsonObject description];
  return node;
}

+ (instancetype)nodeFromObject:(id)object key:(NSString *)key
{
  if (object == nil || [object isEqual:[NSNull null]]) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeNull];
    node.key = key;
    return node;
  }

  NSDictionary<NSString *, id> *dict = DESafeDictionary(object);
  if (dict) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeObject];
    node.key = key;
    NSArray<NSString *> *sortedKeys = [[dict allKeys] sortedArrayUsingSelector:@selector(compare:)];
    for (NSString *childKey in sortedKeys) {
      id childValue = dict[childKey];
      DEJNode *child = [DEJNode nodeFromObject:childValue key:childKey];
      [node addChild:child];
    }
    return node;
  }

  NSArray<id> *array = DESafeArray(object);
  if (array) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeArray];
    node.key = key;
    for (id item in array) {
      DEJNode *child = [DEJNode nodeFromObject:item key:nil];
      [node addChild:child];
    }
    return node;
  }

  if (DESafeCastToClass(object, NSString)) {
    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeString];
    node.key = key;
    node.value = object;
    return node;
  }

  NSNumber *number = DESafeNumber(object);
  if (number != nil) {
    if (strcmp([number objCType], @encode(BOOL)) == 0 || [object isKindOfClass:[@YES class]]) {
      DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeBoolean];
      node.key = key;
      node.value = number;
      return node;
    }

    DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeNumber];
    node.key = key;
    node.value = number;
    return node;
  }

  // Unrecognized type — preserve as opaque
  DEJNode *node = [[DEJNode alloc] initWithType:DEJNodeTypeOpaque];
  node.key = key;
  node.value = object;
  return node;
}

+ (instancetype)nodeWithType:(DEJNodeType)type
{
  DEJNode *node = [[DEJNode alloc] initWithType:type];

  // Set default values based on type
  switch (type) {
    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
      // Containers have no value, just children
      break;
    case DEJNodeTypeString:
      node.value = @"";
      break;
    case DEJNodeTypeNumber:
      node.value = @0;
      break;
    case DEJNodeTypeBoolean:
      node.value = @NO;
      break;
    case DEJNodeTypeNull:
      node.value = nil;
      break;
    case DEJNodeTypeOpaque:
      break;
    default:
      break;
  }

  return node;
}

#pragma mark - Properties

- (NSArray<DEJNode *> *)children
{
  return [self.mutableChildren copy];
}

- (NSUInteger)indexInParent
{
  if (self.parent == nil) {
    return NSNotFound;
  }
  return [self.parent.mutableChildren indexOfObjectIdenticalTo:self];
}

#pragma mark - Serialization

- (id)jsonObject
{
  switch (self.type) {
    case DEJNodeTypeObject: {
      NSMutableDictionary<NSString *, id> *dict =
        [NSMutableDictionary dictionaryWithCapacity:self.mutableChildren.count];
      for (DEJNode *child in self.mutableChildren) {
        NSString *key = child.key ?: @"";
        dict[key] = [child jsonObject];
      }
      return dict;
    }

    case DEJNodeTypeArray: {
      NSMutableArray<id> *array = [NSMutableArray arrayWithCapacity:self.mutableChildren.count];
      for (DEJNode *child in self.mutableChildren) {
        [array addObject:[child jsonObject]];
      }
      return array;
    }

    case DEJNodeTypeString:
      return self.value ?: @"";

    case DEJNodeTypeNumber:
      return self.value ?: @0;

    case DEJNodeTypeBoolean:
      return self.value ?: @NO;

    case DEJNodeTypeNull:
      return [NSNull null];

    case DEJNodeTypeOpaque:
      return self.value ?: [NSNull null];

    default:
      return [NSNull null];
  }
}

#pragma mark - Child Management

- (void)addChild:(DEJNode *)child
{
  if (child == nil) {
    return;
  }

  // Remove from previous parent if any
  if (child.parent != nil) {
    [child.parent removeChild:child];
  }

  [self.mutableChildren addObject:child];
  child.parent = self;
}

- (void)removeChild:(DEJNode *)child
{
  if (child == nil) {
    return;
  }

  [self.mutableChildren removeObjectIdenticalTo:child];
  child.parent = nil;
}

- (void)insertChild:(DEJNode *)child atIndex:(NSUInteger)index
{
  if (child == nil) {
    return;
  }

  // Remove from previous parent if any
  if (child.parent != nil) {
    [child.parent removeChild:child];
  }

  // Clamp index to valid range
  NSUInteger insertIndex = std::min(index, self.mutableChildren.count);
  [self.mutableChildren insertObject:child atIndex:insertIndex];
  child.parent = self;
}

- (void)removeChildAtIndex:(NSUInteger)index
{
  if (index >= self.mutableChildren.count) {
    return;
  }

  DEJNode *child = self.mutableChildren[index];
  child.parent = nil;
  [self.mutableChildren removeObjectAtIndex:index];
}

- (NSUInteger)indexOfChild:(DEJNode *)child
{
  if (child == nil) {
    return NSNotFound;
  }
  return [self.mutableChildren indexOfObjectIdenticalTo:child];
}

- (void)moveNode:(DEJNode *)node toIndex:(NSUInteger)index
{
  if (node == nil) {
    return;
  }

  DEJNode *oldParent = node.parent;
  NSUInteger oldIndex = NSNotFound;

  // Remember old position for index adjustment
  if (oldParent == self) {
    oldIndex = [self.mutableChildren indexOfObjectIdenticalTo:node];
  }

  // Remove from old parent
  if (oldParent != nil) {
    [oldParent.mutableChildren removeObjectIdenticalTo:node];
    node.parent = nil;
  }

  // Adjust index if moving within the same parent
  NSUInteger insertIndex = index;
  if (oldParent == self && oldIndex != NSNotFound && oldIndex < index) {
    // Account for the removed item shifting indices down
    insertIndex = index - 1;
  }

  // Clamp to valid range
  insertIndex = std::min(insertIndex, self.mutableChildren.count);

  // Insert at new position
  [self.mutableChildren insertObject:node atIndex:insertIndex];
  node.parent = self;
}

#pragma mark - Display

- (NSString *)displayValue
{
  switch (self.type) {
    case DEJNodeTypeObject: {
      NSUInteger count = self.mutableChildren.count;
      if (count == 1) {
        return @"1 key";
      }
      return [NSString stringWithFormat:@"%lu keys", (unsigned long)count];
    }

    case DEJNodeTypeArray: {
      NSUInteger count = self.mutableChildren.count;
      if (count == 1) {
        return @"1 item";
      }
      return [NSString stringWithFormat:@"%lu items", (unsigned long)count];
    }

    case DEJNodeTypeString:
      return self.value ?: @"";

    case DEJNodeTypeNumber:
      return [self.value description] ?: @"0";

    case DEJNodeTypeBoolean:
      return [self.value boolValue] ? @"true" : @"false";

    case DEJNodeTypeNull:
      return @"null";

    case DEJNodeTypeOpaque:
      return @"";

    default:
      return @"";
  }
}

- (BOOL)isExpandable
{
  return DEJNodeTypeIsContainer(self.type) && self.mutableChildren.count > 0;
}

- (NSUInteger)childCount
{
  return self.mutableChildren.count;
}

#pragma mark - Deep Copy

- (instancetype)deepCopy
{
  DEJNode *copy = [[DEJNode alloc] initWithType:self.type];
  copy.key = self.key;
  copy.value = self.value; // Immutable types, shallow copy is fine

  for (DEJNode *child in self.mutableChildren) {
    DEJNode *childCopy = [child deepCopy];
    [copy addChild:childCopy];
  }

  return copy;
}

#pragma mark - Description

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@: %p key=%@ type=%@ value=%@ children=%lu>",
                                    NSStringFromClass([self class]),
                                    self,
                                    self.key,
                                    DEJNodeTypeDisplayString(self.type),
                                    self.displayValue,
                                    (unsigned long)self.mutableChildren.count];
}

#pragma mark - Type Conversion

- (void)convertToType:(DEJNodeType)newType
{
  if (self.type == newType || self.type == DEJNodeTypeOpaque) {
    return;
  }

  DEJNodeType oldType = self.type;
  id oldValue = self.value;
  NSArray<DEJNode *> *oldChildren = [self.mutableChildren copy];

  // Clear children for non-container types
  if (!DEJNodeTypeIsContainer(newType)) {
    for (DEJNode *child in oldChildren) {
      child.parent = nil;
    }
    [self.mutableChildren removeAllObjects];
  }

  self.type = newType;

  switch (newType) {
    case DEJNodeTypeString:
      self.value = [self _convertToString:oldValue fromType:oldType withChildren:oldChildren];
      break;

    case DEJNodeTypeNumber:
      self.value = [self _convertToNumber:oldValue fromType:oldType];
      break;

    case DEJNodeTypeBoolean:
      self.value = [self _convertToBoolean:oldValue fromType:oldType];
      break;

    case DEJNodeTypeNull:
      self.value = nil;
      break;

    case DEJNodeTypeObject:
      self.value = nil;
      [self _convertToObject:oldValue fromType:oldType withChildren:oldChildren];
      break;

    case DEJNodeTypeArray:
      self.value = nil;
      [self _convertToArray:oldValue fromType:oldType withChildren:oldChildren];
      break;

    case DEJNodeTypeOpaque:
      break;
    default:
      break;
  }
}

- (NSString *)_convertToString:(id)oldValue fromType:(DEJNodeType)oldType withChildren:(NSArray<DEJNode *> *)oldChildren
{
  switch (oldType) {
    case DEJNodeTypeString:
      return oldValue ?: @"";

    case DEJNodeTypeNumber:
      return [oldValue description] ?: @"0";

    case DEJNodeTypeBoolean:
      return [oldValue boolValue] ? @"true" : @"false";

    case DEJNodeTypeNull:
      return @"null";

    case DEJNodeTypeObject:
      return @"{}";

    case DEJNodeTypeArray:
      return @"[]";

    case DEJNodeTypeOpaque:
      return @"";
    default:
      return @"";
  }
}

- (NSNumber *)_convertToNumber:(id)oldValue fromType:(DEJNodeType)oldType
{
  switch (oldType) {
    case DEJNodeTypeString: {
      NSString *str = (NSString *)oldValue;
      if (str.length == 0) {
        return @0;
      }
      NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
      formatter.numberStyle = NSNumberFormatterDecimalStyle;
      NSNumber *parsed = [formatter numberFromString:str];
      return parsed ?: @0;
    }

    case DEJNodeTypeNumber:
      return oldValue ?: @0;

    case DEJNodeTypeBoolean:
      return @([oldValue boolValue] ? 1 : 0);

    case DEJNodeTypeNull:
    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
    case DEJNodeTypeOpaque:
      return @0;
    default:
      return @0;
  }
}

- (NSNumber *)_convertToBoolean:(id)oldValue fromType:(DEJNodeType)oldType
{
  switch (oldType) {
    case DEJNodeTypeString: {
      NSString *str = DESafeCastToClass(oldValue, NSString);
      // Non-empty string (excluding "false", "0", "no") is true
      if (str.length == 0) {
        return @NO;
      }
      NSString *lower = [str lowercaseString];
      if ([lower isEqualToString:@"false"] || [lower isEqualToString:@"0"] || [lower isEqualToString:@"no"]) {
        return @NO;
      }
      return @YES;
    }

    case DEJNodeTypeNumber:
      return @([oldValue doubleValue] != 0);

    case DEJNodeTypeBoolean:
      return oldValue ?: @NO;

    case DEJNodeTypeNull:
      return @NO;

    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
      return @YES; // Non-empty containers are truthy

    case DEJNodeTypeOpaque:
      return @NO;
    default:
      return @NO;
  }
}

- (void)_convertToObject:(id)oldValue fromType:(DEJNodeType)oldType withChildren:(NSArray<DEJNode *> *)oldChildren
{
  switch (oldType) {
    case DEJNodeTypeObject:
      // Restore children
      for (DEJNode *child in oldChildren) {
        [self addChild:child];
      }
      break;

    case DEJNodeTypeArray:
      // Convert array children to object with index keys
      for (NSUInteger i = 0; i < oldChildren.count; i++) {
        DEJNode *child = oldChildren[i];
        child.key = [NSString stringWithFormat:@"%lu", (unsigned long)i];
        [self addChild:child];
      }
      break;

    case DEJNodeTypeString:
    case DEJNodeTypeNumber:
    case DEJNodeTypeBoolean: {
      // Wrap scalar in object with "value" key
      DEJNode *valueNode = [[DEJNode alloc] initWithType:oldType];
      valueNode.key = @"value";
      valueNode.value = oldValue;
      [self addChild:valueNode];
      break;
    }

    case DEJNodeTypeNull:
      // Empty object
      break;

    case DEJNodeTypeOpaque:
      break;
    default:
      break;
  }
}

- (void)_convertToArray:(id)oldValue fromType:(DEJNodeType)oldType withChildren:(NSArray<DEJNode *> *)oldChildren
{
  switch (oldType) {
    case DEJNodeTypeArray:
      // Restore children (clear keys since arrays don't have keys)
      for (DEJNode *child in oldChildren) {
        child.key = nil;
        [self addChild:child];
      }
      break;

    case DEJNodeTypeObject:
      // Convert object children to array (they lose their keys)
      for (DEJNode *child in oldChildren) {
        child.key = nil;
        [self addChild:child];
      }
      break;

    case DEJNodeTypeString:
    case DEJNodeTypeNumber:
    case DEJNodeTypeBoolean: {
      // Wrap scalar in single-element array
      DEJNode *valueNode = [[DEJNode alloc] initWithType:oldType];
      valueNode.key = nil;
      valueNode.value = oldValue;
      [self addChild:valueNode];
      break;
    }

    case DEJNodeTypeNull:
      // Empty array
      break;

    case DEJNodeTypeOpaque:
      break;
    default:
      break;
  }
}

#pragma mark - Editability

- (BOOL)isKeyEditable
{
  // Root nodes (no parent) are not editable
  if (self.parent == nil) {
    return NO;
  }

  // Array children show index, not editable
  if (self.parent.type == DEJNodeTypeArray) {
    return NO;
  }

  // Object children have editable keys
  return YES;
}

- (BOOL)isValueEditable
{
  switch (self.type) {
    case DEJNodeTypeString:
    case DEJNodeTypeNumber:
    case DEJNodeTypeBoolean:
      return YES;

    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
    case DEJNodeTypeNull:
    case DEJNodeTypeOpaque:
      return NO;

    default:
      return NO;
  }
}

@end
