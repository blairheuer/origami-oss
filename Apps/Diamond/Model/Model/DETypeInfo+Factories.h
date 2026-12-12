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

#import <Model/DETypeInfo.h>

@interface DETypeInfo (Factories)

+ (instancetype)typeInfoWithType:(DEValueType)type;

+ (instancetype)typeInfoWithType:(DEValueType)type subtype:(DEValueSubtype)subtype;

+ (instancetype)typeInfoWithType:(DEValueType)type
                         subtype:(DEValueSubtype)subtype
                    minimumValue:(DEValue *)minimumValue
                    maximumValue:(DEValue *)maximumValue;

+ (instancetype)typeInfoWithType:(DEValueType)type
                         subtype:(DEValueSubtype)subtype
                    minimumValue:(DEValue *)minimumValue
                    maximumValue:(DEValue *)maximumValue
               autoSentinelValue:(DEValue *)autoSentinelValue
                dependencyVector:(const std::vector<uint8_t> &)dependencyVec;

@end
