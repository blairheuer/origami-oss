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

#import "DESemaphoreWriterPatchSelection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DESemaphoreWriterPatchSelectionSubtype) {
  DESemaphoreWriterPatchSelectionSubtypePatchInstance,
  DESemaphoreWriterPatchSelectionSubtypePatchContainer,
};

NS_ASSUME_NONNULL_BEGIN

@interface DESemaphoreWriterPatchSelection ()
- (instancetype)initWithSubtype:(DESemaphoreWriterPatchSelectionSubtype)subtype;
@end

@implementation DESemaphoreWriterPatchSelection {
  DESemaphoreWriterPatchSelectionSubtype _subtype;
  DEPatchInstance *_patchInstance_patchInstance;
  DEPatchContainer *_patchContainer_patchContainer;
}

+ (instancetype)patchContainerWithPatchContainer:(DEPatchContainer *)patchContainer
{
  DEReportMustFixIfNil(patchContainer, @"Expected `patchContainer` to be non-nil");
  DESemaphoreWriterPatchSelection *object =
    [[self alloc] initWithSubtype:DESemaphoreWriterPatchSelectionSubtypePatchContainer];
  object->_patchContainer_patchContainer = patchContainer;
  return object;
}

+ (instancetype)patchInstanceWithPatchInstance:(DEPatchInstance *)patchInstance
{
  DEReportMustFixIfNil(patchInstance, @"Expected `patchInstance` to be non-nil");
  DESemaphoreWriterPatchSelection *object =
    [[self alloc] initWithSubtype:DESemaphoreWriterPatchSelectionSubtypePatchInstance];
  object->_patchInstance_patchInstance = patchInstance;
  return object;
}

- (instancetype)initWithSubtype:(DESemaphoreWriterPatchSelectionSubtype)subtype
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
  if (![object isKindOfClass:[DESemaphoreWriterPatchSelection class]]) {
    return NO;
  }
  DESemaphoreWriterPatchSelection *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DESemaphoreWriterPatchSelectionSubtypePatchInstance:
      return DEModelObjectsEqual(_patchInstance_patchInstance, other->_patchInstance_patchInstance);
    case DESemaphoreWriterPatchSelectionSubtypePatchContainer:
      return DEModelObjectsEqual(_patchContainer_patchContainer, other->_patchContainer_patchContainer);
    default:
      DEReportMustFix(@"Unknown DESemaphoreWriterPatchSelection subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DESemaphoreWriterPatchSelectionSubtypePatchInstance:
      return DEModelHashCombine(hash, _patchInstance_patchInstance.hash);
    case DESemaphoreWriterPatchSelectionSubtypePatchContainer:
      return DEModelHashCombine(hash, _patchContainer_patchContainer.hash);
    default:
      DEReportMustFix(@"Unknown DESemaphoreWriterPatchSelection subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DESemaphoreWriterPatchSelectionSubtypePatchInstance:
      return [NSString stringWithFormat:@"%@ - patchInstance \n\t patchInstance: %@; \n",
                                        [super description],
                                        _patchInstance_patchInstance];
    case DESemaphoreWriterPatchSelectionSubtypePatchContainer:
      return [NSString stringWithFormat:@"%@ - patchContainer \n\t patchContainer: %@; \n",
                                        [super description],
                                        _patchContainer_patchContainer];
    default:
      DEReportMustFix(@"Unknown DESemaphoreWriterPatchSelection subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchPatchInstance:
          (nullable NS_NOESCAPE DESemaphoreWriterPatchSelectionPatchInstanceMatchHandler)patchInstanceMatchHandler
            patchContainer:
              (nullable NS_NOESCAPE DESemaphoreWriterPatchSelectionPatchContainerMatchHandler)patchContainerMatchHandler
{
  switch (_subtype) {
    case DESemaphoreWriterPatchSelectionSubtypePatchInstance:
      if (patchInstanceMatchHandler) {
        patchInstanceMatchHandler(_patchInstance_patchInstance);
      }
      return;
    case DESemaphoreWriterPatchSelectionSubtypePatchContainer:
      if (patchContainerMatchHandler) {
        patchContainerMatchHandler(_patchContainer_patchContainer);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DESemaphoreWriterPatchSelection subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
