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

#import "DECompactIdentifierResolution.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECompactIdentifierEntry.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DECompactIdentifierResolutionSubtype) {
  DECompactIdentifierResolutionSubtypeResolved,
  DECompactIdentifierResolutionSubtypeAmbiguous,
  DECompactIdentifierResolutionSubtypeNotFound,
  DECompactIdentifierResolutionSubtypeMalformed,
};

NS_ASSUME_NONNULL_BEGIN

@interface DECompactIdentifierResolution ()
- (instancetype)initWithSubtype:(DECompactIdentifierResolutionSubtype)subtype;
@end

@implementation DECompactIdentifierResolution {
  DECompactIdentifierResolutionSubtype _subtype;
  DECompactIdentifierEntry *_resolved_entry;
  NSArray<DECompactIdentifierEntry *> *_ambiguous_candidates;
}

+ (instancetype)resolvedWithEntry:(DECompactIdentifierEntry *)entry
{
  DEReportMustFixIfNil(entry, @"Expected `entry` to be non-nil");
  DECompactIdentifierResolution *object = [[self alloc] initWithSubtype:DECompactIdentifierResolutionSubtypeResolved];
  object->_resolved_entry = entry;
  return object;
}

+ (instancetype)ambiguousWithCandidates:(NSArray<DECompactIdentifierEntry *> *)candidates
{
  DEReportMustFixIfNil(candidates, @"Expected `candidates` to be non-nil");
  DECompactIdentifierResolution *object = [[self alloc] initWithSubtype:DECompactIdentifierResolutionSubtypeAmbiguous];
  object->_ambiguous_candidates = [candidates copy];
  return object;
}

+ (instancetype)notFound
{
  return [[self alloc] initWithSubtype:DECompactIdentifierResolutionSubtypeNotFound];
}

+ (instancetype)malformed
{
  return [[self alloc] initWithSubtype:DECompactIdentifierResolutionSubtypeMalformed];
}

- (instancetype)initWithSubtype:(DECompactIdentifierResolutionSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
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
  if (![object isKindOfClass:[DECompactIdentifierResolution class]]) {
    return NO;
  }
  DECompactIdentifierResolution *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DECompactIdentifierResolutionSubtypeResolved:
      return DEModelObjectsEqual(_resolved_entry, other->_resolved_entry);
    case DECompactIdentifierResolutionSubtypeAmbiguous:
      return DEModelObjectsEqual(_ambiguous_candidates, other->_ambiguous_candidates);
    case DECompactIdentifierResolutionSubtypeNotFound:
    case DECompactIdentifierResolutionSubtypeMalformed:
      return YES;
    default:
      DEReportMustFix(@"Unknown DECompactIdentifierResolution subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DECompactIdentifierResolutionSubtypeResolved:
      return DEModelHashCombine(hash, _resolved_entry.hash);
    case DECompactIdentifierResolutionSubtypeAmbiguous:
      return DEModelHashCombine(hash, _ambiguous_candidates.hash);
    case DECompactIdentifierResolutionSubtypeNotFound:
    case DECompactIdentifierResolutionSubtypeMalformed:
      return hash;
    default:
      DEReportMustFix(@"Unknown DECompactIdentifierResolution subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DECompactIdentifierResolutionSubtypeResolved:
      return [NSString stringWithFormat:@"%@ - resolved \n\t entry: %@; \n", [super description], _resolved_entry];
    case DECompactIdentifierResolutionSubtypeAmbiguous:
      return [NSString
        stringWithFormat:@"%@ - ambiguous \n\t candidates: %@; \n", [super description], _ambiguous_candidates];
    case DECompactIdentifierResolutionSubtypeNotFound:
      return [NSString stringWithFormat:@"%@ - notFound \n", [super description]];
    case DECompactIdentifierResolutionSubtypeMalformed:
      return [NSString stringWithFormat:@"%@ - malformed \n", [super description]];
    default:
      DEReportMustFix(@"Unknown DECompactIdentifierResolution subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchResolved:(nullable NS_NOESCAPE DECompactIdentifierResolutionResolvedMatchHandler)resolvedMatchHandler
            ambiguous:(nullable NS_NOESCAPE DECompactIdentifierResolutionAmbiguousMatchHandler)ambiguousMatchHandler
             notFound:(nullable NS_NOESCAPE DECompactIdentifierResolutionNotFoundMatchHandler)notFoundMatchHandler
            malformed:(nullable NS_NOESCAPE DECompactIdentifierResolutionMalformedMatchHandler)malformedMatchHandler
{
  switch (_subtype) {
    case DECompactIdentifierResolutionSubtypeResolved:
      if (resolvedMatchHandler) {
        resolvedMatchHandler(_resolved_entry);
      }
      return;
    case DECompactIdentifierResolutionSubtypeAmbiguous:
      if (ambiguousMatchHandler) {
        ambiguousMatchHandler(_ambiguous_candidates);
      }
      return;
    case DECompactIdentifierResolutionSubtypeNotFound:
      if (notFoundMatchHandler) {
        notFoundMatchHandler();
      }
      return;
    case DECompactIdentifierResolutionSubtypeMalformed:
      if (malformedMatchHandler) {
        malformedMatchHandler();
      }
      return;
    default:
      DEReportMustFix(@"Unknown DECompactIdentifierResolution subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

- (nullable DECompactIdentifierEntry *)resolvedEntry
{
  return _subtype == DECompactIdentifierResolutionSubtypeResolved ? _resolved_entry : nil;
}

@end

NS_ASSUME_NONNULL_END
