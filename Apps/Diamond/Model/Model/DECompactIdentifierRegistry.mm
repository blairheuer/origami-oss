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

#import "DECompactIdentifierRegistry.h"

#import <algorithm>
#import <vector>

#import <Model/DECompactIdentifierEntry.h>
#import <Model/DECompactIdentifierResolution.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <folly/container/F14Map.h>

NS_ASSUME_NONNULL_BEGIN

static constexpr NSUInteger kMinimumLength = 5;
static constexpr NSUInteger kMaximumLength = 16;

const NSUInteger kDECompactIdentifierMinimumLength = kMinimumLength;
NSString *const kDECompactIdentifierResourcePrefix = @"r";

// Identifiers are bucketed by their first kMinimumLength hex digits. Identifiers in different buckets already
// differ within the minimum length, so only identifiers sharing a bucket can make each other's prefix longer.
static constexpr unsigned kBucketShift = static_cast<unsigned>(64 - 4 * kMinimumLength);

static constexpr uint32_t kNoEntryIndex = UINT32_MAX;

namespace {
struct DECompactIdentifierRegistryEntry {
  DEIdentifier identifier;
  DEIdentifier owner;
  DECompactIdentifierKind kind;
  /// Next entry in the same bucket, or kNoEntryIndex.
  uint32_t next;
};
} // namespace

static uint32_t _DEBucketKey(DEIdentifier identifier)
{
  return static_cast<uint32_t>(identifier >> kBucketShift);
}

static NSUInteger _DECommonHexPrefixLength(DEIdentifier a, DEIdentifier b)
{
  return a == b ? kMaximumLength : static_cast<NSUInteger>(__builtin_clzll(a ^ b)) / 4;
}

static int _DEHexDigitValue(unichar c)
{
  if (c >= '0' && c <= '9') {
    return c - '0';
  }
  if (c >= 'a' && c <= 'f') {
    return c - 'a' + 10;
  }
  if (c >= 'A' && c <= 'F') {
    return c - 'A' + 10;
  }
  return -1;
}

static NSString *_DEHexPrefix(DEIdentifier identifier, NSUInteger length)
{
  static const char digits[] = "0123456789abcdef";
  char buffer[kMaximumLength];
  for (NSUInteger i = 0; i < length; i++) {
    buffer[i] = digits[(identifier >> (60 - 4 * i)) & 0xF];
  }
  return [[NSString alloc] initWithBytes:buffer length:length encoding:NSASCIIStringEncoding];
}

@interface DECompactIdentifierRegistry ()
- (instancetype)initEmpty NS_DESIGNATED_INITIALIZER;
@end

@implementation DECompactIdentifierRegistry {
  std::vector<DECompactIdentifierRegistryEntry> _entries;
  folly::F14FastMap<uint32_t, uint32_t> _bucketHeads;
  NSString *_prefix;
}

+ (instancetype)newWithContainer:(DEPatchContainer *)container
{
  DECompactIdentifierRegistry *registry = [[self alloc] initEmpty];
  const DEIdentifier containerIdentifier = container.identifier;
  [registry _addIdentifier:containerIdentifier kind:DECompactIdentifierKindContainer owner:containerIdentifier];
  [registry _addPorts:container.inputs owner:containerIdentifier];
  [registry _addPorts:container.outputs owner:containerIdentifier];
  for (DEPatchInstance *patch in container.patchGraph.patches) {
    const DEIdentifier patchIdentifier = patch.identifier;
    [registry _addIdentifier:patchIdentifier kind:DECompactIdentifierKindPatch owner:containerIdentifier];
    [registry _addPorts:patch.inputs owner:patchIdentifier];
    [registry _addPorts:patch.outputs owner:patchIdentifier];
  }
  return registry;
}

+ (instancetype)newWithResourceIdentifiers:(NSArray<NSNumber *> *)resourceIdentifiers
{
  DECompactIdentifierRegistry *registry = [[self alloc] initEmpty];
  registry->_prefix = kDECompactIdentifierResourcePrefix;
  for (NSNumber *resourceIdentifier in resourceIdentifiers) {
    const DEIdentifier identifier = resourceIdentifier.deIdentifierValue;
    [registry _addIdentifier:identifier kind:DECompactIdentifierKindResource owner:identifier];
  }
  return registry;
}

+ (instancetype)newWithEntries:(NSArray<DECompactIdentifierEntry *> *)entries
{
  DECompactIdentifierRegistry *registry = [[self alloc] initEmpty];
  for (DECompactIdentifierEntry *entry in entries) {
    [registry _addIdentifier:entry.identifier kind:entry.kind owner:entry.ownerIdentifier];
  }
  return registry;
}

- (instancetype)initEmpty
{
  self = [super init];
  if (self) {
    _prefix = @"";
  }
  return self;
}

#pragma mark - Building

- (void)_addPorts:(NSArray<DEPortModel *> *)ports owner:(DEIdentifier)owner
{
  for (DEPortModel *port in ports) {
    [self _addIdentifier:port.identifier kind:DECompactIdentifierKindPort owner:owner];
  }
}

- (void)_addIdentifier:(DEIdentifier)identifier kind:(DECompactIdentifierKind)kind owner:(DEIdentifier)owner
{
  if (identifier == DEIdentifierInvalid || [self _indexOfIdentifier:identifier] != kNoEntryIndex) {
    return;
  }
  const auto index = static_cast<uint32_t>(_entries.size());
  const auto emplaced = _bucketHeads.try_emplace(_DEBucketKey(identifier), index);
  const uint32_t next = emplaced.second ? kNoEntryIndex : emplaced.first->second;
  _entries.push_back(DECompactIdentifierRegistryEntry {identifier, owner, kind, next});
  emplaced.first->second = index;
}

#pragma mark - Lookup

- (uint32_t)_bucketHeadForIdentifier:(DEIdentifier)identifier
{
  const auto bucket = _bucketHeads.find(_DEBucketKey(identifier));
  return bucket == _bucketHeads.end() ? kNoEntryIndex : bucket->second;
}

- (uint32_t)_indexOfIdentifier:(DEIdentifier)identifier
{
  for (uint32_t i = [self _bucketHeadForIdentifier:identifier]; i != kNoEntryIndex; i = _entries[i].next) {
    if (_entries[i].identifier == identifier) {
      return i;
    }
  }
  return kNoEntryIndex;
}

- (NSUInteger)_compactLengthOfEntryAtIndex:(uint32_t)index
{
  const DEIdentifier identifier = _entries[index].identifier;
  NSUInteger length = kMinimumLength;
  for (uint32_t i = [self _bucketHeadForIdentifier:identifier]; i != kNoEntryIndex; i = _entries[i].next) {
    if (i != index) {
      length = std::max(length, _DECommonHexPrefixLength(identifier, _entries[i].identifier) + 1);
    }
  }
  return std::min(length, kMaximumLength);
}

- (NSString *)_compactStringOfEntryAtIndex:(uint32_t)index
{
  return [_prefix
    stringByAppendingString:_DEHexPrefix(_entries[index].identifier, [self _compactLengthOfEntryAtIndex:index])];
}

- (DECompactIdentifierEntry *)_entryObjectAtIndex:(uint32_t)index
{
  const auto &entry = _entries[index];
  return [[DECompactIdentifierEntry alloc] initWithIdentifier:entry.identifier
                                                         kind:entry.kind
                                              ownerIdentifier:entry.owner];
}

#pragma mark - Public

- (NSUInteger)count
{
  return _entries.size();
}

- (nullable NSString *)compactStringForIdentifier:(DEIdentifier)identifier
{
  const uint32_t index = [self _indexOfIdentifier:identifier];
  return index == kNoEntryIndex ? nil : [self _compactStringOfEntryAtIndex:index];
}

- (nullable DECompactIdentifierEntry *)entryForIdentifier:(DEIdentifier)identifier
{
  const uint32_t index = [self _indexOfIdentifier:identifier];
  return index == kNoEntryIndex ? nil : [self _entryObjectAtIndex:index];
}

- (DECompactIdentifierResolution *)resolveCompactString:(NSString *)compactString
{
  NSString *trimmed = [compactString stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  if (_prefix.length > 0) {
    if ([trimmed rangeOfString:_prefix options:NSAnchoredSearch | NSCaseInsensitiveSearch].location == NSNotFound) {
      return [DECompactIdentifierResolution malformed];
    }
    trimmed = [trimmed substringFromIndex:_prefix.length];
  }
  const NSUInteger length = trimmed.length;
  if (length < kMinimumLength || length > kMaximumLength) {
    return [DECompactIdentifierResolution malformed];
  }

  uint64_t prefix = 0;
  for (NSUInteger i = 0; i < length; i++) {
    const int digit = _DEHexDigitValue([trimmed characterAtIndex:i]);
    if (digit < 0) {
      return [DECompactIdentifierResolution malformed];
    }
    prefix = (prefix << 4) | static_cast<uint64_t>(digit);
  }

  const unsigned shift = static_cast<unsigned>(64 - 4 * length);
  std::vector<uint32_t> matches;
  for (uint32_t i = [self _bucketHeadForIdentifier:prefix << shift]; i != kNoEntryIndex; i = _entries[i].next) {
    if ((_entries[i].identifier >> shift) == prefix) {
      matches.push_back(i);
    }
  }

  if (matches.empty()) {
    return [DECompactIdentifierResolution notFound];
  }
  if (matches.size() == 1) {
    return [DECompactIdentifierResolution resolvedWithEntry:[self _entryObjectAtIndex:matches.front()]];
  }
  // Buckets are chained newest first, so sort to keep the candidates deterministic.
  const auto &entries = _entries;
  std::sort(matches.begin(), matches.end(), [&entries](uint32_t a, uint32_t b) {
    return entries[a].identifier < entries[b].identifier;
  });
  NSMutableArray<DECompactIdentifierEntry *> *candidates = [NSMutableArray arrayWithCapacity:matches.size()];
  for (const uint32_t index : matches) {
    [candidates addObject:[self _entryObjectAtIndex:index]];
  }
  return [DECompactIdentifierResolution ambiguousWithCandidates:candidates];
}

- (void)enumerateEntries:(void (^NS_NOESCAPE)(DECompactIdentifierEntry *entry, NSString *compactString))block
{
  for (uint32_t i = 0; i < _entries.size(); i++) {
    block([self _entryObjectAtIndex:i], [self _compactStringOfEntryAtIndex:i]);
  }
}

@end

NS_ASSUME_NONNULL_END
