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

#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEComposition;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DECompositionUpgradeResult : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DEComposition *composition;
@property (nonatomic, readonly, copy) DIdentifierDictionary<DEValue *> *portValuesToAdd;
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *portValuesToRemove;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithComposition:(DEComposition *)composition
                    portValuesToAdd:(DIdentifierDictionary<DEValue *> *)portValuesToAdd
                 portValuesToRemove:(NSSet<NSNumber *> *)portValuesToRemove NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
