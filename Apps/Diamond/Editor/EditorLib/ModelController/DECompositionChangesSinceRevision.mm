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

#import "DECompositionChangesSinceRevision.h"

#import <DEReportObjC/DEReportObjC.h>

typedef NS_ENUM(NSUInteger, DECompositionChangesSinceRevisionSubtype) {
  DECompositionChangesSinceRevisionSubtypeUpToDate,
  DECompositionChangesSinceRevisionSubtypeChanges,
  DECompositionChangesSinceRevisionSubtypeResyncRequired,
};

NS_ASSUME_NONNULL_BEGIN

@interface DECompositionChangesSinceRevision ()
- (instancetype)initWithSubtype:(DECompositionChangesSinceRevisionSubtype)subtype;
@end

@implementation DECompositionChangesSinceRevision {
  DECompositionChangesSinceRevisionSubtype _subtype;
  uint64_t _revision;
  uint64_t _changes_fromRevision;
  DECompositionDiff *_changes_compositionDiff;
  NSArray<DEPortValueChange *> *_changes_portValueChanges;
}

+ (instancetype)upToDateAtRevision:(uint64_t)revision
{
  DECompositionChangesSinceRevision *object =
    [[self alloc] initWithSubtype:DECompositionChangesSinceRevisionSubtypeUpToDate];
  object->_revision = revision;
  return object;
}

+ (instancetype)changesFromRevision:(uint64_t)fromRevision
                         toRevision:(uint64_t)toRevision
                    compositionDiff:(DECompositionDiff *)compositionDiff
                   portValueChanges:(NSArray<DEPortValueChange *> *)portValueChanges
{
  DEReportMustFixIfNil(compositionDiff, @"Expected `compositionDiff` to be non-nil");
  DECompositionChangesSinceRevision *object =
    [[self alloc] initWithSubtype:DECompositionChangesSinceRevisionSubtypeChanges];
  object->_revision = toRevision;
  object->_changes_fromRevision = fromRevision;
  object->_changes_compositionDiff = compositionDiff;
  object->_changes_portValueChanges = [portValueChanges copy];
  return object;
}

+ (instancetype)resyncRequiredAtRevision:(uint64_t)revision
{
  DECompositionChangesSinceRevision *object =
    [[self alloc] initWithSubtype:DECompositionChangesSinceRevisionSubtypeResyncRequired];
  object->_revision = revision;
  return object;
}

- (instancetype)initWithSubtype:(DECompositionChangesSinceRevisionSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
  }
  return self;
}

- (NSString *)description
{
  switch (_subtype) {
    case DECompositionChangesSinceRevisionSubtypeUpToDate:
      return [NSString stringWithFormat:@"%@ - upToDate \n\t revision: %llu; \n", [super description], _revision];
    case DECompositionChangesSinceRevisionSubtypeChanges:
      return [NSString stringWithFormat:@"%@ - changes \n\t revisions: %llu -> %llu; \n\t portValueChanges: %@; \n",
                                        [super description],
                                        _changes_fromRevision,
                                        _revision,
                                        _changes_portValueChanges];
    case DECompositionChangesSinceRevisionSubtypeResyncRequired:
      return [NSString stringWithFormat:@"%@ - resyncRequired \n\t revision: %llu; \n", [super description], _revision];
    default:
      DEReportMustFix(@"Unknown DECompositionChangesSinceRevision subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchUpToDate:(nullable NS_NOESCAPE DECompositionChangesSinceRevisionUpToDateMatchHandler)upToDateMatchHandler
              changes:(nullable NS_NOESCAPE DECompositionChangesSinceRevisionChangesMatchHandler)changesMatchHandler
       resyncRequired:
         (nullable NS_NOESCAPE DECompositionChangesSinceRevisionResyncRequiredMatchHandler)resyncRequiredMatchHandler
{
  switch (_subtype) {
    case DECompositionChangesSinceRevisionSubtypeUpToDate:
      if (upToDateMatchHandler) {
        upToDateMatchHandler(_revision);
      }
      return;
    case DECompositionChangesSinceRevisionSubtypeChanges:
      if (changesMatchHandler) {
        changesMatchHandler(_changes_fromRevision, _revision, _changes_compositionDiff, _changes_portValueChanges);
      }
      return;
    case DECompositionChangesSinceRevisionSubtypeResyncRequired:
      if (resyncRequiredMatchHandler) {
        resyncRequiredMatchHandler(_revision);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DECompositionChangesSinceRevision subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
