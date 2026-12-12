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

#import "DEGenericAutocompleteVectorPortController.h"

#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValueFormatter.h>

@implementation DEGenericAutocompleteVectorPortController

- (NSString *)identifier
{
  return NSStringFromClass(self.class);
}

- (std::vector<DEInspectorAutocompleteOption>)autocompleteOptionsForLayer:(BOOL)isLayer
                                                                 inLayout:(BOOL)inLayout
                                                             supportsAuto:(BOOL)supportsAuto
{
  return {};
}

- (DEFloat)currentFloatValueForScrubbing:(DEValue *)value
{
  return value.floatValue;
}

- (BOOL)scrubbingSupported
{
  return YES;
}

- (DETypeInfo *)scrubbingTypeForTypeInfo:(DETypeInfo *)typeInfo
{
  return typeInfo;
}

- (NSString *)stringValueForValue:(DEValue *)value
{
  return [DEValueFormatter stringFromNumber:value.floatValue];
}

- (DEValue *)updatedValueWithCurrent:(DEValue *)current
                         stringValue:(NSString *)stringValue
                  autocompleteOption:(std::optional<DEInspectorAutocompleteOption>)autocompleteOption
                      valueFormatter:(DEValueFormatter *)formatter
{
  return [formatter valueFromString:stringValue typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]];
}

- (DEValue *)valueAfterScrubbingFloat:(DEFloat)floatValue
                 usingEngineDimension:(diamond::engine::Dimension)dimensionValue
{
  return [DEValue valueWithFloat:floatValue];
}

- (BOOL)valueHasAutocompleteOption:(DEValue *)value
{
  return NO;
}

- (NSUInteger)numberOfComponentsForTypeInfo:(DETypeInfo *)typeInfo
{
  DEValueType type = typeInfo.type;
  return DEValueTypeNumberOfComponents(type);
}

- (NSArray<NSString *> *)subportLabelsForTypeInfo:(DETypeInfo *)typeInfo
{
  return [DEValueFormatter labelTextsForTypeInfo:typeInfo];
}

- (void)trackEventUpdateValue:(DEValue *)value forPorts:(NSArray<NSNumber *> *)ports
{
  // No tracking
}

@end
