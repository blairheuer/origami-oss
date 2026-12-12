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

#import "DComponentReference+Mutations.h"

#import <Model/DComponentReference+Utils.h>
#import <Model/DComponentReferenceBuilder.h>
#import <diamond/foundation/ComponentReference.h>
#import <diamond/foundation/ComponentReferenceUtils.h>

@implementation DComponentReference (Mutations)

- (instancetype)withMainUUID:(DComponentReferenceMainUUID *)mainUUID
{
  return
    [[[DComponentReferenceBuilder componentReferenceFromExistingComponentReference:self] withMainUUID:mainUUID] build];
}

- (instancetype)withSourceUUID:(DComponentReferenceSourceUUID *)sourceUUID
{
  return [[[DComponentReferenceBuilder componentReferenceFromExistingComponentReference:self] withSourceUUID:sourceUUID]
    build];
}

- (instancetype)withVersionUUID:(DComponentReferenceVersionUUID *)versionUUID
{
  return [[[DComponentReferenceBuilder componentReferenceFromExistingComponentReference:self]
    withVersionUUID:versionUUID] build];
}

- (instancetype)withLegacyPrototype:(nullable NSString *)legacyPrototype
{
  return [[[DComponentReferenceBuilder componentReferenceFromExistingComponentReference:self]
    withLegacyPrototype:legacyPrototype] build];
}

- (instancetype)componentReferenceForInstanceOfMain
{
  return
    [self.class fromComponentReference:diamond::engine::componentReferenceForInstanceOfMain(self.toComponentReference)];
}

@end
