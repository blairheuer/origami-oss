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

#include <vector>

#import <Foundation/Foundation.h>

#import <Model/DEValueType.h>
#import <Utils/DDefines.h>

@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@interface DETypeInfo : NSObject <NSCopying>

@property (nonatomic, readonly) DEValueType type;
@property (nonatomic, readonly) DEValueSubtype subtype;
@property (nonatomic, readonly) std::vector<uint8_t> dependencyVector;
@property (nullable, nonatomic, readonly, copy) DEValue *maximumValue;
@property (nullable, nonatomic, readonly, copy) DEValue *minimumValue;
@property (nullable, nonatomic, readonly, copy) DEValue *autoSentinelValue;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithType:(DEValueType)type
                     subtype:(DEValueSubtype)subtype
                maximumValue:(nullable DEValue *)maximumValue
                minimumValue:(nullable DEValue *)minimumValue
           autoSentinelValue:(nullable DEValue *)autoSentinelValue
            dependencyVector:(const std::vector<uint8_t> &)dependencyVec NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
