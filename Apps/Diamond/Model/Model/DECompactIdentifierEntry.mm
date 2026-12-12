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

#import "DECompactIdentifierEntry.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *_DECompactIdentifierKindName(DECompactIdentifierKind kind)
{
  switch (kind) {
    case DECompactIdentifierKindContainer:
      return @"container";
    case DECompactIdentifierKindPatch:
      return @"patch";
    case DECompactIdentifierKindPort:
      return @"port";
    case DECompactIdentifierKindResource:
      return @"resource";
    default:
      return @"unknown";
  }
}

@implementation DECompactIdentifierEntry

+ (instancetype)containerWithIdentifier:(DEIdentifier)identifier
{
  return [[self alloc] initWithIdentifier:identifier kind:DECompactIdentifierKindContainer ownerIdentifier:identifier];
}

+ (instancetype)patchWithIdentifier:(DEIdentifier)identifier container:(DEIdentifier)containerIdentifier
{
  return [[self alloc] initWithIdentifier:identifier
                                     kind:DECompactIdentifierKindPatch
                          ownerIdentifier:containerIdentifier];
}

+ (instancetype)portWithIdentifier:(DEIdentifier)identifier owner:(DEIdentifier)ownerIdentifier
{
  return [[self alloc] initWithIdentifier:identifier kind:DECompactIdentifierKindPort ownerIdentifier:ownerIdentifier];
}

+ (instancetype)resourceWithIdentifier:(DEIdentifier)identifier
{
  return [[self alloc] initWithIdentifier:identifier kind:DECompactIdentifierKindResource ownerIdentifier:identifier];
}

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                              kind:(DECompactIdentifierKind)kind
                   ownerIdentifier:(DEIdentifier)ownerIdentifier
{
  self = [super init];
  if (self) {
    _identifier = identifier;
    _kind = kind;
    _ownerIdentifier = ownerIdentifier;
  }
  return self;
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
  if (![object isKindOfClass:[DECompactIdentifierEntry class]]) {
    return NO;
  }
  DECompactIdentifierEntry *other = object;
  return _identifier == other->_identifier && _kind == other->_kind && _ownerIdentifier == other->_ownerIdentifier;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashUInt64(_identifier);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_kind));
  return DEModelHashCombine(hash, DEModelHashUInt64(_ownerIdentifier));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - %@ %016llx owned by %016llx",
                                    [super description],
                                    _DECompactIdentifierKindName(_kind),
                                    static_cast<unsigned long long>(_identifier),
                                    static_cast<unsigned long long>(_ownerIdentifier)];
}

@end

NS_ASSUME_NONNULL_END
