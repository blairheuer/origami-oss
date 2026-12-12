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

#import "DESpacingAutocompletePortController.h"

#import <EditorLib/DESpacingEditingHelpers.h>
#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValueFormatter.h>

using namespace diamond::spacing;

@implementation DESpacingAutocompletePortController

- (NSString *)identifier
{
  return NSStringFromClass(self.class);
}

#pragma mark - DEAutocompleteVectorPortController

- (NSUInteger)numberOfComponentsForTypeInfo:(DETypeInfo *)typeInfo
{
  return DEValueTypeNumberOfComponents(typeInfo.type);
}

- (NSArray<NSString *> *)subportLabelsForTypeInfo:(DETypeInfo *)typeInfo
{
  return [DEValueFormatter labelTextsForTypeInfo:[DETypeInfo typeInfoWithType:DEValueType::SPACING_VEC2]];
}

#pragma mark - DEAutocompletePortController

- (std::vector<DEInspectorAutocompleteOption>)autocompleteOptionsForLayer:(BOOL)isLayer
                                                                 inLayout:(BOOL)inLayout
                                                             supportsAuto:(BOOL)supportsAuto
{
  return autocomplete::DESpacingAutocompleteOptions();
}

- (DEValue *)updatedValueWithCurrent:(DEValue *)current
                         stringValue:(NSString *)stringValue
                  autocompleteOption:(std::optional<DEInspectorAutocompleteOption>)autocompleteOption
                      valueFormatter:(DEValueFormatter *)formatter
{
  return helpers::DEUpdateSpacingValue(current, stringValue, autocompleteOption, formatter);
}

- (BOOL)scrubbingSupported
{
  return YES;
}

- (DETypeInfo *)scrubbingTypeForTypeInfo:(DETypeInfo *)typeInfo
{
  return [DETypeInfo typeInfoWithType:DEValueType::SPACING];
}

- (DEFloat)currentFloatValueForScrubbing:(DEValue *)value
{
  const auto &spacing = value.spacingValue;
  // If we are scrubbing from a non fixed value then reset back to 0
  if (!helpers::DESpacingHasFixedValue(spacing)) {
    return 0.0;
  } else {
    return spacing.value;
  }
}

- (DEValue *)valueAfterScrubbingFloat:(DEFloat)floatValue
                 usingEngineDimension:(diamond::engine::Dimension)dimensionValue
{
  return [DEValue valueWithSpacing:diamond::engine::SpacingMake(floatValue)];
}

- (NSString *)stringValueForValue:(DEValue *)value
{
  return helpers::DESpacingValueAsString(value.spacingValue);
}

- (BOOL)valueHasAutocompleteOption:(DEValue *)value
{
  const auto &spacing = value.spacingValue;
  return spacing.type != diamond::engine::SpacingType::FIXED;
}

- (void)trackEventUpdateValue:(DEValue *)value forPorts:(NSArray<NSNumber *> *)ports
{
  // No tracking
}

@end
