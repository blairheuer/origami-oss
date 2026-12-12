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

#import "DEVariableValueItem.h"

#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>

static NSString *const kTitleKey = @"TITLE";
static NSString *const kValueKey = @"VALUE";
static NSString *const kHasDynamicValueKey = @"HAS_DYNAMIC_VALUE";
static NSString *const kIdentifierKey = @"IDENTIFIER";
static NSString *const kPatchIdentifierKey = @"PATCH_IDENTIFIER";

NS_ASSUME_NONNULL_BEGIN

@implementation DEVariableValueItem

- (instancetype)initWithTitle:(nullable NSString *)title
                        value:(nullable DEValue *)value
              hasDynamicValue:(BOOL)hasDynamicValue
                   identifier:(DEIdentifier)identifier
              patchIdentifier:(DEIdentifier)patchIdentifier
{
  self = [super init];
  if (self) {
    _title = [title copy];
    _value = [value copy];
    _hasDynamicValue = hasDynamicValue;
    _identifier = identifier;
    _patchIdentifier = patchIdentifier;
  }
  return self;
}

- (nullable instancetype)initWithCoder:(NSCoder *)coder
{
  return [self initWithTitle:[coder decodeObjectForKey:kTitleKey]
                       value:[coder decodeObjectForKey:kValueKey]
             hasDynamicValue:[coder decodeBoolForKey:kHasDynamicValueKey]
                  identifier:static_cast<DEIdentifier>([coder decodeInt64ForKey:kIdentifierKey])
             patchIdentifier:static_cast<DEIdentifier>([coder decodeInt64ForKey:kPatchIdentifierKey])];
}

- (void)encodeWithCoder:(NSCoder *)coder
{
  [coder encodeObject:_title forKey:kTitleKey];
  [coder encodeObject:_value forKey:kValueKey];
  [coder encodeBool:_hasDynamicValue forKey:kHasDynamicValueKey];
  [coder encodeInt64:static_cast<int64_t>(_identifier) forKey:kIdentifierKey];
  [coder encodeInt64:static_cast<int64_t>(_patchIdentifier) forKey:kPatchIdentifierKey];
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEVariableValueItem class]]) {
    return NO;
  }
  DEVariableValueItem *other = object;
  return DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_value, other->_value) &&
    _hasDynamicValue == other->_hasDynamicValue && _identifier == other->_identifier &&
    _patchIdentifier == other->_patchIdentifier;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _title.hash);
  hash = DEModelHashCombine(hash, _value.hash);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_hasDynamicValue));
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_identifier));
  return DEModelHashCombine(hash, DEModelHashUInt64(_patchIdentifier));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t title: %@; \n\t value: %@; \n\t hasDynamicValue: %d; \n\t identifier: %llu; \n\t patchIdentifier: %llu; \n",
      [super description],
      _title,
      _value,
      _hasDynamicValue,
      _identifier,
      _patchIdentifier];
}

@end

NS_ASSUME_NONNULL_END
