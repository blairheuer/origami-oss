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

NS_ASSUME_NONNULL_BEGIN

/** See ComponentReference class in xplat/diamond/foundation for details. */
D_FINAL_CLASS
@interface DComponentReference : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DComponentReferenceMainUUID *mainUUID;
@property (nonatomic, readonly, copy) DComponentReferenceSourceUUID *sourceUUID;
@property (nonatomic, readonly, copy) DComponentReferenceVersionUUID *versionUUID;
@property (nullable, nonatomic, readonly, copy) NSString *legacyPrototype;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMainUUID:(DComponentReferenceMainUUID *)mainUUID
                      sourceUUID:(DComponentReferenceSourceUUID *)sourceUUID
                     versionUUID:(DComponentReferenceVersionUUID *)versionUUID
                 legacyPrototype:(nullable NSString *)legacyPrototype NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
