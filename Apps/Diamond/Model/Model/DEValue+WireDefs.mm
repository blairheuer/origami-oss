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

#import "DEValue+WireDefs.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPathModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <diamond/foundation/PatchIndexPath.h>

namespace diamond {
engine::TypeInfo wireTypeInfoFromDETypeInfo(DETypeInfo *typeInfo)
{
  std::optional<diamond::engine::Value> minimumValue;
  if (typeInfo.minimumValue) {
    minimumValue = typeInfo.minimumValue.engineValue;
  }
  std::optional<diamond::engine::Value> maximumValue;
  if (typeInfo.maximumValue) {
    maximumValue = typeInfo.maximumValue.engineValue;
  }
  std::optional<diamond::engine::Value> autoSentinelValue;
  if (typeInfo.autoSentinelValue) {
    autoSentinelValue = typeInfo.autoSentinelValue.engineValue;
  }

  engine::TypeInfo result = {
    typeInfo.type,
    typeInfo.subtype.raw,
    diamond::engine::TypeInfo::MinimumValue(minimumValue),
    diamond::engine::TypeInfo::MaximumValue(maximumValue),
    diamond::engine::TypeInfo::AutoSentinelValue(autoSentinelValue),
    typeInfo.dependencyVector,
  };
  return result;
}

DETypeInfo *DETypeInfoFromWireTypeInfo(engine::TypeInfo typeInfo)
{
  DEValue *minimumValue =
    typeInfo.minimumValue.has_value() ? [DEValue valueWithWireValue:*(typeInfo.minimumValue)] : nil;
  DEValue *maximumValue =
    typeInfo.maximumValue.has_value() ? [DEValue valueWithWireValue:*(typeInfo.maximumValue)] : nil;
  DEValue *autoSentinelValue =
    typeInfo.autoSentinelValue.has_value() ? [DEValue valueWithWireValue:*(typeInfo.autoSentinelValue)] : nil;
  DETypeInfo *result = [DETypeInfo typeInfoWithType:typeInfo.type
                                            subtype: {.raw = typeInfo.subtype}
                                       minimumValue:minimumValue
                                       maximumValue:maximumValue
                                  autoSentinelValue:autoSentinelValue
                                   dependencyVector:typeInfo.dependencyVector];
  return result;
}
} // diamond

@implementation DEValue (WireDefs)

+ (instancetype)valueWithWireValue:(diamond::engine::Value)wireValue
{
  return [self valueWithEngineValue:std::move(wireValue)];
}

- (const diamond::engine::Value &)wireValue
{
  return self.engineValue;
}

@end
