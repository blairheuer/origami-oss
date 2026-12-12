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

#import "DComponentReferenceBuilder.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DComponentReferenceBuilder {
  DComponentReferenceMainUUID *_mainUUID;
  DComponentReferenceSourceUUID *_sourceUUID;
  DComponentReferenceVersionUUID *_versionUUID;
  NSString *_Nullable _legacyPrototype;
}

+ (instancetype)componentReferenceFromExistingComponentReference:(DComponentReference *)existingComponentReference
{
  DEReportMustFixIfNil(existingComponentReference, @"Expected `existingComponentReference` to be non-nil");
  DComponentReferenceBuilder *builder =
    [[DComponentReferenceBuilder alloc] initWithMainUUID:existingComponentReference.mainUUID
                                              sourceUUID:existingComponentReference.sourceUUID
                                             versionUUID:existingComponentReference.versionUUID];
  builder->_legacyPrototype = [existingComponentReference.legacyPrototype copy];
  return builder;
}

- (instancetype)initWithMainUUID:(DComponentReferenceMainUUID *)mainUUID
                      sourceUUID:(DComponentReferenceSourceUUID *)sourceUUID
                     versionUUID:(DComponentReferenceVersionUUID *)versionUUID
{
  DEReportMustFixIfNil(mainUUID, @"Expected `mainUUID` to be non-nil");
  DEReportMustFixIfNil(sourceUUID, @"Expected `sourceUUID` to be non-nil");
  DEReportMustFixIfNil(versionUUID, @"Expected `versionUUID` to be non-nil");
  self = [super init];
  if (self) {
    _mainUUID = [mainUUID copy];
    _sourceUUID = [sourceUUID copy];
    _versionUUID = [versionUUID copy];
  }
  return self;
}

- (DComponentReference *)build
{
  return [[DComponentReference alloc] initWithMainUUID:_mainUUID
                                            sourceUUID:_sourceUUID
                                           versionUUID:_versionUUID
                                       legacyPrototype:_legacyPrototype];
}

- (instancetype)withMainUUID:(DComponentReferenceMainUUID *)mainUUID
{
  DEReportMustFixIfNil(mainUUID, @"Expected `mainUUID` to be non-nil");
  _mainUUID = [mainUUID copy];
  return self;
}

- (instancetype)withSourceUUID:(DComponentReferenceSourceUUID *)sourceUUID
{
  DEReportMustFixIfNil(sourceUUID, @"Expected `sourceUUID` to be non-nil");
  _sourceUUID = [sourceUUID copy];
  return self;
}

- (instancetype)withVersionUUID:(DComponentReferenceVersionUUID *)versionUUID
{
  DEReportMustFixIfNil(versionUUID, @"Expected `versionUUID` to be non-nil");
  _versionUUID = [versionUUID copy];
  return self;
}

- (instancetype)withLegacyPrototype:(nullable NSString *)legacyPrototype
{
  _legacyPrototype = [legacyPrototype copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
