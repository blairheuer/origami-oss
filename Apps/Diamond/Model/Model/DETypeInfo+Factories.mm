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

#import "DETypeInfo+Factories.h"

#import <Foundation/Foundation.h>

@implementation DETypeInfo (Factories)

+ (instancetype)typeInfoWithType:(DEValueType)type
{
  return [self typeInfoWithType:type
                        subtype:(DEValueSubtype) { }
                   minimumValue:nil
                   maximumValue:nil
              autoSentinelValue:nil
               dependencyVector:std::vector<uint8_t>()];
}

+ (instancetype)typeInfoWithType:(DEValueType)type subtype:(DEValueSubtype)subtype
{
  return [self typeInfoWithType:type
                        subtype:subtype
                   minimumValue:nil
                   maximumValue:nil
              autoSentinelValue:nil
               dependencyVector:std::vector<uint8_t>()];
}

+ (instancetype)typeInfoWithType:(DEValueType)type
                         subtype:(DEValueSubtype)subtype
                    minimumValue:(DEValue *)minimumValue
                    maximumValue:(DEValue *)maximumValue
{
  return [self typeInfoWithType:type
                        subtype:subtype
                   minimumValue:minimumValue
                   maximumValue:maximumValue
              autoSentinelValue:nil
               dependencyVector:std::vector<uint8_t>()];
}

+ (instancetype)typeInfoWithType:(DEValueType)type
                         subtype:(DEValueSubtype)subtype
                    minimumValue:(DEValue *)minimumValue
                    maximumValue:(DEValue *)maximumValue
               autoSentinelValue:(DEValue *)autoSentinelValue
                dependencyVector:(const std::vector<uint8_t> &)dependencyVec
{
  return [[self alloc] initWithType:type
                            subtype:subtype
                       maximumValue:maximumValue
                       minimumValue:minimumValue
                  autoSentinelValue:autoSentinelValue
                   dependencyVector:dependencyVec];
}

@end
