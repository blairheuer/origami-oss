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

#import "DETypeInfo+Mutations.h"

#import <Foundation/Foundation.h>

#import "DETypeInfo+Factories.h"

@implementation DETypeInfo (Mutations)

- (instancetype)byChangingMinimumValue:(DEValue *)minimumValue
{
  return [self byChangingMinimumValue:minimumValue maximumValue:self.maximumValue];
}

- (instancetype)byChangingMaximumValue:(DEValue *)maximumValue
{
  return [self byChangingMinimumValue:self.minimumValue maximumValue:maximumValue];
}

- (instancetype)byChangingMinimumValue:(DEValue *)minimumValue maximumValue:(DEValue *)maximumValue
{
  return [self.class typeInfoWithType:self.type
                              subtype:self.subtype
                         minimumValue:minimumValue
                         maximumValue:maximumValue
                    autoSentinelValue:self.autoSentinelValue
                     dependencyVector:self.dependencyVector];
}

- (instancetype)byChangingType:(DEValueType)type
{
  return [self.class typeInfoWithType:type
                              subtype:self.subtype
                         minimumValue:self.minimumValue
                         maximumValue:self.maximumValue
                    autoSentinelValue:self.autoSentinelValue
                     dependencyVector:self.dependencyVector];
}

@end
