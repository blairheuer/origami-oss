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

#import "DELayerIconDescriptor.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerIconDescriptor

- (instancetype)initWithType:(DELayerIconType)type name:(NSString *)name
{
  self = [super init];
  if (self) {
    _type = type;
    _name = [name copy];
  }
  return self;
}

+ (instancetype)bundleImage:(NSString *)name
{
  return [[self alloc] initWithType:DELayerIconTypeBundleImage name:name];
}

+ (instancetype)sfSymbol:(NSString *)name
{
  return [[self alloc] initWithType:DELayerIconTypeSFSymbol name:name];
}

#pragma mark - NSCopying

- (id)copyWithZone:(nullable NSZone *)zone
{
  // Immutable object, return self
  return self;
}

#pragma mark - Equality

- (BOOL)isEqual:(nullable id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DELayerIconDescriptor class]]) {
    return NO;
  }
  DELayerIconDescriptor *other = object;
  return _type == other->_type && [_name isEqualToString:other->_name];
}

- (NSUInteger)hash
{
  return _type ^ [_name hash];
}

#pragma mark - NSObject

- (NSString *)description
{
  NSString *typeString = (_type == DELayerIconTypeSFSymbol) ? @"sfSymbol" : @"bundleImage";
  return [NSString stringWithFormat:@"<%@: %@(%@)>", NSStringFromClass([self class]), typeString, _name];
}

@end

NS_ASSUME_NONNULL_END
