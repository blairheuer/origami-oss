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

#import "DEDimensionAutocompletePortController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEDimensionEditingHelpers.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValueFormatter.h>

using namespace diamond::dimension;

@implementation DEDimensionAutocompletePortController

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
  return [DEValueFormatter labelTextsForTypeInfo:typeInfo];
}

#pragma mark - DEAutocompletePortController

- (std::vector<DEInspectorAutocompleteOption>)autocompleteOptionsForLayer:(BOOL)isLayer
                                                                 inLayout:(BOOL)inLayout
                                                             supportsAuto:(BOOL)supportsAuto
{
  return autocomplete::DEDimensionAutocompleteOptions(inLayout, supportsAuto);
}

- (DEValue *)updatedValueWithCurrent:(DEValue *)current
                         stringValue:(NSString *)stringValue
                  autocompleteOption:(std::optional<DEInspectorAutocompleteOption>)autocompleteOption
                      valueFormatter:(DEValueFormatter *)formatter
{
  return helpers::DEUpdateDimensionValue(current, stringValue, autocompleteOption, formatter);
}

- (BOOL)scrubbingSupported
{
  return YES;
}

- (DETypeInfo *)scrubbingTypeForTypeInfo:(DETypeInfo *)typeInfo
{
  return [DETypeInfo typeInfoWithType:DEValueType::DIMENSION];
}

- (DEFloat)currentFloatValueForScrubbing:(DEValue *)value
{
  const auto &dimension = value.dimensionValue;
  if (helpers::DEDimensionIsPercentage(dimension)) {
    return dimension.value;
  }
  // If we are scrubbing from AUTO or GROW then we want to reset back to 0
  if (!helpers::DEDimensionHasFixedSize(dimension)) {
    return 0.0;
  } else {
    return dimension.value;
  }
}

- (DEValue *)valueAfterScrubbingFloat:(DEFloat)floatValue
                 usingEngineDimension:(diamond::engine::Dimension)dimensionValue
{
  if (helpers::DEDimensionIsPercentage(dimensionValue)) {
    return [DEValue valueWithDimension:diamond::engine::DimensionMakePercent(floatValue)];
  }
  return [DEValue valueWithDimension:diamond::engine::DimensionMake(floatValue)];
}

- (NSString *)stringValueForValue:(DEValue *)value
{
  return helpers::DEDimensionValueAsString(value.dimensionValue);
}

- (BOOL)valueHasAutocompleteOption:(DEValue *)value
{
  const auto &dimension = value.dimensionValue;
  return dimension.type != diamond::engine::DimensionType::FIXED;
}

- (void)trackEventUpdateValue:(DEValue *)value forPorts:(NSArray<NSNumber *> *)ports
{
  for (NSNumber *portId in ports) {
    NSString *event;
    switch (value.dimensionValue.type) {
      case diamond::engine::DimensionType::FIXED:
        event = DEAnalyticsEvent.LayoutSizeFixed;
        [[DEFalcoAnalytics sharedAnalytics] logLayoutSizeFixed:portId];
        break;
      case diamond::engine::DimensionType::GROW:
        event = DEAnalyticsEvent.LayoutSizeGrow;
        [[DEFalcoAnalytics sharedAnalytics] logLayoutSizeGrow:portId];
        break;
      case diamond::engine::DimensionType::PERCENTAGE:
        event = DEAnalyticsEvent.LayoutSizePercentage;
        [[DEFalcoAnalytics sharedAnalytics] logLayoutSizePercentage:portId];
        break;
      case diamond::engine::DimensionType::AUTO:
        event = DEAnalyticsEvent.LayoutSizeAuto;
        [[DEFalcoAnalytics sharedAnalytics] logLayoutSizeAuto:portId];
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::DimensionType, value.dimensionValue.type);
        break;
    }
    [[DEAnalytics sharedAnalytics] trackEventWithName:event userInfo:@{@"extra_data_fields" : @ {@"port_id" : portId}}];
  }
}

@end
