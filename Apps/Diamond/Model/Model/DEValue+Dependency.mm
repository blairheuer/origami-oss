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

#import "DEValue+Dependency.h"

#import <Model/DETypeInfo.h>
#import <Model/DEValueType.h>
#import <Utils/DDefines.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEValue (Dependency)

- (BOOL)isComponentDependent:(NSUInteger)component onType:(DETypeInfo *)typeInfo
{
  auto dependencyVec = typeInfo.dependencyVector;

  if (dependencyVec.size() == DEValueTypeNumberOfComponents(self.type)) {
    DEValue *componentValue = [self valueForComponentIndex:component asType:typeInfo.type];

    BOOL componentHasDependency = dependencyVec[component] != component;
    BOOL componentHasSentinelValue =
      diamond::math::FloatsEqual(typeInfo.autoSentinelValue.floatValue, componentValue.floatValue);
    return (componentHasDependency && componentHasSentinelValue);
  }

  // If the dependency vector is not set or is set with a different cardinality than the components, return always NO
  return NO;
}

static DEValue *_resolveSingleValueFromDependencyVector(DEValue *value,
                                                        DETypeInfo *typeInfo,
                                                        NSUInteger component,
                                                        NSUInteger componentCount,
                                                        const std::vector<uint8_t> &dependencyVector)
{
  DEValue *val = [value valueForComponentIndex:component asType:typeInfo.type];
  if (dependencyVector.size() == componentCount && dependencyVector[component] != component &&
      diamond::math::FloatsEqual(typeInfo.autoSentinelValue.floatValue, val.floatValue)) {
    return _resolveSingleValueFromDependencyVector(
      value, typeInfo, dependencyVector[component], componentCount, dependencyVector);
  }
  return val;
}

- (DEValue *)resolveDependencyForComponent:(NSUInteger)component onType:(DETypeInfo *)typeInfo
{
  return _resolveSingleValueFromDependencyVector(
    self, typeInfo, component, DEValueTypeNumberOfComponents(self.type), typeInfo.dependencyVector);
}

- (DEValue *)valueByResolvingDependenciesOnType:(DETypeInfo *)typeInfo
{
  using namespace diamond::engine;
  D_NON_EXHAUSTIVE_SWITCH_BEGIN
  switch (typeInfo.type) {
    case DEValueType::VEC2:
      return
        [DEValue valueWithFloatVec2:DEFloatVec2 {[self resolveDependencyForComponent:0 onType:typeInfo].floatValue,
                                                 [self resolveDependencyForComponent:1 onType:typeInfo].floatValue}];
    case DEValueType::DIMENSION_VEC2:
      return [DEValue
        valueWithDimensionVec2:DimensionVec2 {[self resolveDependencyForComponent:0 onType:typeInfo].dimensionValue,
                                              [self resolveDependencyForComponent:1 onType:typeInfo].dimensionValue}];
    case DEValueType::SPACING_VEC2:
      return [DEValue
        valueWithSpacingVec2:SpacingVec2 {[self resolveDependencyForComponent:0 onType:typeInfo].spacingValue,
                                          [self resolveDependencyForComponent:1 onType:typeInfo].spacingValue}];
    case DEValueType::VEC3:
      return
        [DEValue valueWithFloatVec3:DEFloatVec3 {[self resolveDependencyForComponent:0 onType:typeInfo].floatValue,
                                                 [self resolveDependencyForComponent:1 onType:typeInfo].floatValue,
                                                 [self resolveDependencyForComponent:2 onType:typeInfo].floatValue}];
    case DEValueType::VEC4:
      return
        [DEValue valueWithFloatVec4:DEFloatVec4 {[self resolveDependencyForComponent:0 onType:typeInfo].floatValue,
                                                 [self resolveDependencyForComponent:1 onType:typeInfo].floatValue,
                                                 [self resolveDependencyForComponent:2 onType:typeInfo].floatValue,
                                                 [self resolveDependencyForComponent:3 onType:typeInfo].floatValue}];
    default:
      return self;
  }
  D_NON_EXHAUSTIVE_SWITCH_END
}

@end

NS_ASSUME_NONNULL_END
