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

#import <Foundation/Foundation.h>

#import <Model/DComponentReferenceMainUUID.h>
#import <Model/DComponentReferenceSourceUUID.h>
#import <Model/DComponentReferenceVersionUUID.h>
#import <Utils/DDefines.h>

@class DComponentReference;

NS_ASSUME_NONNULL_BEGIN

@interface DComponentReferenceBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)componentReferenceFromExistingComponentReference:(DComponentReference *)existingComponentReference;
- (instancetype)initWithMainUUID:(DComponentReferenceMainUUID *)mainUUID
                      sourceUUID:(DComponentReferenceSourceUUID *)sourceUUID
                     versionUUID:(DComponentReferenceVersionUUID *)versionUUID;
- (DComponentReference *)build;
- (instancetype)withMainUUID:(DComponentReferenceMainUUID *)mainUUID;
- (instancetype)withSourceUUID:(DComponentReferenceSourceUUID *)sourceUUID;
- (instancetype)withVersionUUID:(DComponentReferenceVersionUUID *)versionUUID;
- (instancetype)withLegacyPrototype:(nullable NSString *)legacyPrototype;

@end

NS_ASSUME_NONNULL_END
