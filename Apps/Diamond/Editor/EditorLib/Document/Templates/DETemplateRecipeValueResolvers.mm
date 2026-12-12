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

#import "DETemplateRecipeValueResolvers.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>

id<DETemplateRecipeValueResolver> DETemplateRecipeValueResolverForJSON(id json, DEValueType expectedValueType)
{
  NSString *type = DESafeCastToClass(json[@"type"], NSString);
  Class resolverClass;
  if ([type isEqualToString:@"prefs"]) {
    resolverClass = DETemplateRecipePreferencesValueResolver.class;
  } else if ([type isEqualToString:@"concrete"]) {
    resolverClass = DETemplateRecipeConcreteValueResolver.class;
  } else {
    DECReportMustFix(@"Unexpected type: %@ in %@", type, json);
  }

  return [[resolverClass alloc] initWithJSONObject:json expectedValueType:expectedValueType];
}

@implementation DETemplateRecipeConcreteValueResolver
@synthesize value = _value;

- (nullable instancetype)initWithJSONObject:(id)jsonObject expectedValueType:(DEValueType)valueType
{
  self = [super init];
  if (!self) {
    return nil;
  }

  id valueJSON = jsonObject[@"value"];

  switch (valueType) {
    case DEValueType::BOOLEAN:
      if ([valueJSON isKindOfClass:NSNumber.class]) {
        _value = [DEValue valueWithBool:((NSNumber *)valueJSON).boolValue];
      }
      break;
    case DEValueType::FLOAT:
      if ([valueJSON isKindOfClass:NSNumber.class]) {
        _value = [DEValue valueWithFloat:((NSNumber *)valueJSON).doubleValue];
      }
      break;
    case DEValueType::INTEGER:
      if ([valueJSON isKindOfClass:NSNumber.class]) {
        _value = [DEValue valueWithFloat:((NSNumber *)valueJSON).integerValue];
      }
      break;
    case DEValueType::STRING:
      if ([valueJSON isKindOfClass:NSString.class]) {
        _value = [DEValue valueWithString:valueJSON];
      }
      break;
    case DEValueType::UNSTRUCTURED:
      _value = [DEValue valueWithString:valueJSON];
      break;
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::PATH:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
    case DEValueType::COLOR:
      DEReportMustFix(@"Not implemented");
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEValueType, valueType);
      break;
  }

  if (!_value) {
    return nil;
  }

  return self;
}

@end

@implementation DETemplateRecipePreferencesValueResolver
@synthesize value = _value;

- (instancetype)initWithJSONObject:(id)jsonObject expectedValueType:(DEValueType)valueType
{
  NSString *const prefKey = DESafeCastToClass(jsonObject[@"value"], NSString);
  if (!prefKey) {
    return nil;
  }

  const id prefValue = [DEPreferences valueForKey:prefKey];
  if (!prefValue) {
    return nil;
  }

  self = [super init];
  if (!self) {
    return nil;
  }

  switch (valueType) {
    case DEValueType::BOOLEAN:
      if ([prefValue isKindOfClass:NSNumber.class]) {
        _value = [DEValue valueWithBool:((NSNumber *)prefValue).boolValue];
      }
      break;
    case DEValueType::FLOAT:
      if ([prefValue isKindOfClass:NSNumber.class]) {
        _value = [DEValue valueWithFloat:((NSNumber *)prefValue).doubleValue];
      }
      break;
    case DEValueType::INTEGER:
      if ([prefValue isKindOfClass:NSNumber.class]) {
        _value = [DEValue valueWithFloat:((NSNumber *)prefValue).integerValue];
      }
      break;
    case DEValueType::STRING:
      if ([prefValue isKindOfClass:NSString.class]) {
        _value = [DEValue valueWithString:prefValue];
      }
      break;
    case DEValueType::UNSTRUCTURED:
      _value = [DEValue valueWithString:prefValue];
      break;
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::PATH:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
    case DEValueType::COLOR:
      DEReportMustFix(@"Not implemented");
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEValueType, valueType);
      break;
  }

  if (!_value) {
    return nil;
  }

  return self;
}

@end
