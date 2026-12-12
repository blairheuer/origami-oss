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

#import <Model/DComponentReference.h>

NS_ASSUME_NONNULL_BEGIN

@interface DComponentReference (Mutations)

/// Returns a new component reference with the updated main UUID.
- (instancetype)withMainUUID:(DComponentReferenceMainUUID *)mainUUID;

/// Returns a new component reference with the updated source UUID.
- (instancetype)withSourceUUID:(DComponentReferenceSourceUUID *)sourceUUID;

/// Returns a new component reference with the updated version UUID.
- (instancetype)withVersionUUID:(DComponentReferenceVersionUUID *)versionUUID;

/// Returns a new component reference with the updated legacy prototype, which can be nil.
- (instancetype)withLegacyPrototype:(nullable NSString *)legacyPrototype;

/// Returns a new component reference for instances of the given component reference main.
- (instancetype)componentReferenceForInstanceOfMain;

@end
NS_ASSUME_NONNULL_END
