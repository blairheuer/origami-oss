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

#import "DESafeAccess.h"

#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

id _Nullable DESafeCastToClassUnsafeInternal(id _Nullable value, Class expectedClass)
{
  return [value isKindOfClass:expectedClass] ? value : nil;
}

id _Nullable DESafeCastToProtocolUnsafeInternal(id _Nullable value, Protocol *expectedProtocol)
{
  return [value conformsToProtocol:expectedProtocol] ? value : nil;
}

NSString *_Nullable DESafeString(id _Nullable value)
{
  if ([value isKindOfClass:[NSString class]]) {
    return value;
  } else {
    return [value respondsToSelector:@selector(stringValue)] ? [value stringValue] : nil;
  }
}

BOOL DESafeBool(id _Nullable value)
{
  return [value respondsToSelector:@selector(boolValue)] ? [value boolValue] : NO;
}

NSNumber *_Nullable DESafeNumber(id _Nullable value)
{
  return DESafeCastToClass(value, NSNumber);
}

NSNumber *_Nullable DESafeNumberFromNumberOrString(id _Nullable value, BOOL allowsFloats)
{
  NSNumber *result = DESafeNumber(value);
  if (result != nil) {
    return result;
  }
  NSString *const valueAsString = DESafeString(value);
  if (valueAsString == nil) {
    return nil;
  }
  // For thread safety, we create multiple formatters.
  // If we set allowsFloats based on this input then one thread could
  // change behavior in another thread due to the nature of the static formatter.
  static NSNumberFormatter *floatFormatter = nil;
  static NSNumberFormatter *wholeFormatter = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    floatFormatter = [NSNumberFormatter new];
    floatFormatter.allowsFloats = YES;
    wholeFormatter = [NSNumberFormatter new];
  });
  if (allowsFloats) {
    return [floatFormatter numberFromString:value];
  }
  return [wholeFormatter numberFromString:value];
}

NSDictionary *_Nullable DESafeDictionary(id _Nullable value)
{
  return DESafeCastToClass(value, NSDictionary);
}

NSDictionary *_Nullable DESafeDictionaryForKeyPath(id _Nullable value, NSString *keyPath)
{
  NSArray<NSString *> *const components = [keyPath componentsSeparatedByString:@"."];
  NSDictionary *currentResult = value;
  for (NSString *component in components) {
    currentResult = DESafeDictionary(currentResult[component]);
    if (!currentResult) {
      // Invalid key path
      return nil;
    }
  }
  return currentResult;
}

NSArray *_Nullable DESafeArray(id _Nullable value)
{
  return DESafeCastToClass(value, NSArray);
}

NSString *_Nullable DESafelyExtractKeyWithString(id _Nullable value, NSString *key)
{
  NSDictionary *safe_dictionary = DESafeDictionary(value);
  if (safe_dictionary == nil) {
    return nil;
  }
  return DESafeString(safe_dictionary[key]);
}

BOOL DESafelyExtractKeyWithBool(id _Nullable value, NSString *key)
{
  NSDictionary *safe_dictionary = DESafeDictionary(value);
  if (safe_dictionary == nil) {
    return NO;
  }
  return DESafeBool(safe_dictionary[key]);
}

NSArray<NSString *> *_Nullable DESafelyExtractKeyWithArrayOfStrings(id _Nullable value, NSString *key)
{
  NSDictionary *safe_dictionary = DESafeDictionary(value);
  if (safe_dictionary == nil) {
    return nil;
  }
  return [DESafeArray(safe_dictionary[key]) map:^id(id obj) {
    return DESafeString(obj);
  }];
}

DPair<NSNumber *, NSNumber *> *_Nullable DESafelyExtractVec2FromDictionary(id _Nullable dictionary)
{
  NSDictionary<id<NSCopying>, id> *safeDict = DESafeDictionary(dictionary);
  if (!safeDict) {
    return nil;
  }

  NSNumber *y = nil;
  NSNumber *x = DESafeNumber(safeDict[@"X"]);

  // Use lowercase as a fallback.
  if (x == nil) {
    x = DESafeNumber(safeDict[@"x"]);
    y = DESafeNumber(safeDict[@"y"]);
  } else {
    y = DESafeNumber(safeDict[@"Y"]);
  }

  if (x == nil || y == nil) {
    return nil;
  }

  return [DPair newWithFirst:x second:y];
}

NS_ASSUME_NONNULL_END
