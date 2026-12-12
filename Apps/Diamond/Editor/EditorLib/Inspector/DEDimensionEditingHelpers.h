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

#import <optional>
#import <vector>

#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <diamond/foundation/types.h>

typedef struct {
  NSString *name = nil;
  NSString *identifier = nil;
} DEDimensionOption;

/*
 This file contains helper methods for working with the Dimension and DimensionVec2 types in inspectors.
 A lot of this logic is shared between the component version for the patch editor and the row controller version
 for the inspector, so it made sense to unify into shared helpers
 */

namespace diamond::dimension::autocomplete {
static const DEDimensionOption Grow = {
  .name = @"Grow",
  .identifier = @"grow",
};

static const DEDimensionOption Auto = {.name = @"Auto", .identifier = @"auto"};

static const DEDimensionOption OneHundredPercent = {.name = @"100%", .identifier = @"100%"};

NS_INLINE std::vector<DEInspectorAutocompleteOption> DEDimensionAutocompleteOptions(BOOL inLayout,
                                                                                    BOOL supportsAutoSize)
{
  std::vector<DEInspectorAutocompleteOption> options;
  using namespace diamond::dimension::autocomplete;

  if (supportsAutoSize) {
    options.push_back(
      {.identifier = Auto.identifier, .title = Auto.name, .subtitle = @"Fit to children", .iconName = @"layout-auto"});
  }

  if (inLayout) {
    options.push_back(
      {.identifier = Grow.identifier, .title = Grow.name, .subtitle = @"Fill empty space", .iconName = @"layout-grow"});
  }

  options.push_back({
    .identifier = OneHundredPercent.identifier,
    .title = OneHundredPercent.name,
    .subtitle = @"Match parent size",
    .iconName = @"layout-percentage",
    .autoSelectRequiresExactMatch = true,
  });

  return options;
}
} // namespace diamond::dimension::autocomplete
namespace diamond::dimension::helpers {
NS_INLINE NSString *DEDimensionValueAsString(const diamond::engine::Dimension &dimension)
{
  static const auto type = [DETypeInfo typeInfoWithType:DEValueType::DIMENSION];

  if (dimension.type == diamond::engine::DimensionType::AUTO) {
    return autocomplete::Auto.name;
  } else if (dimension.type == diamond::engine::DimensionType::GROW) {
    return autocomplete::Grow.name;
  } else if (dimension.type == diamond::engine::DimensionType::PERCENTAGE) {
    return [[DEValueFormatter stringFromNumber:dimension.asPercentageToOneHundred()
                                      typeInfo:type] stringByAppendingString:@"%"];
  }
  // Format the string as a number
  return [DEValueFormatter stringFromNumber:dimension.value typeInfo:type];
}

NS_INLINE BOOL DEDimensionHasFixedSize(const diamond::engine::Dimension &d)
{
  return d.type == diamond::engine::DimensionType::FIXED;
}

NS_INLINE BOOL DEDimensionIsPercentage(const diamond::engine::Dimension &d)
{
  return d.type == diamond::engine::DimensionType::PERCENTAGE;
}

NS_INLINE std::optional<diamond::engine::Dimension>
DEUpdateDimension(diamond::engine::Dimension currentDimension,
                  NSString *stringValue,
                  std::optional<DEInspectorAutocompleteOption> option,
                  DEValueFormatter *formatter)
{
  diamond::engine::DimensionType newDimensionType = currentDimension.type;
  DEFloat newAxisValue = currentDimension.value;

  if (option.has_value()) {
    const auto &currentOption = option.value();
    // If we have a matching autocomplete option then update what our dimension type is
    if ([currentOption.identifier isEqualToString:diamond::dimension::autocomplete::Auto.identifier]) {
      newDimensionType = diamond::engine::DimensionType::AUTO;
    } else if ([currentOption.identifier isEqualToString:diamond::dimension::autocomplete::Grow.identifier]) {
      newDimensionType = diamond::engine::DimensionType::GROW;
    } else if ([currentOption.identifier
                 isEqualToString:diamond::dimension::autocomplete::OneHundredPercent.identifier]) {
      newDimensionType = diamond::engine::DimensionType::PERCENTAGE;
      newAxisValue = 1.0;
    }
  } else {
    // If we don't match any autocomplete options, it can either be a PERCENTAGE or FIXED dimension type.
    if ([stringValue hasSuffix:@"%"]) {
      // Remove the percentage and see if it can be parsed as a number. If so, we need to divide by 100 to make it a percentage
      NSString *stringWithoutPercentage = [stringValue substringToIndex:(stringValue.length - 1)];

      DEValue *parsedValue = [formatter valueFromString:stringWithoutPercentage
                                               typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]];
      if (parsedValue) {
        DEFloat percentageValue = parsedValue.floatValue / 100.0;
        return engine::DimensionMakePercentage(percentageValue);
      }
    }

    // If we got here, then percentage wasn't a match so we will try FIXED dimension type
    newDimensionType = diamond::engine::DimensionType::FIXED;
    DEValue *parsedValue = [formatter valueFromString:stringValue
                                             typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]];
    if (parsedValue) {
      newAxisValue = parsedValue.floatValue;
    } else {
      return std::nullopt;
    }
  }
  currentDimension.type = newDimensionType;
  currentDimension.value = newAxisValue;
  return currentDimension;
}

NS_INLINE DEValue *DEUpdateDimensionValue(DEValue *current,
                                          NSString *stringValue,
                                          std::optional<DEInspectorAutocompleteOption> option,
                                          DEValueFormatter *formatter)
{
  // Get the current dimension value
  diamond::engine::Dimension currentDimension = current.dimensionValue;
  const auto newDimension = DEUpdateDimension(currentDimension, stringValue, option, formatter);
  if (newDimension.has_value()) {
    return [DEValue valueWithDimension:newDimension.value()];
  } else {
    return nil;
  }
}
} // namespace diamond::dimension::helpers
