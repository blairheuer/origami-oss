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
} DESpacingOption;

/*
 This file contains helper methods for working with the Spacing and SpacingVec2 types in inspectors.
 */

namespace diamond::spacing::autocomplete {
static const DESpacingOption Around = {
  .name = @"Evenly",
  .identifier = @"around",
};

static const DESpacingOption Between = {.name = @"Between", .identifier = @"between"};

NS_INLINE std::vector<DEInspectorAutocompleteOption> DESpacingAutocompleteOptions()
{
  using namespace diamond::spacing::autocomplete;
  return {
    {.identifier = Around.identifier,
     .title = Around.name,
     .subtitle = @"Fill space evenly around content",
     .iconName = @"layout-space-around"},
    {.identifier = Between.identifier,
     .title = Between.name,
     .subtitle = @"Fill space between content",
     .iconName = @"layout-space-between"},
  };
}
} // namespace diamond::spacing::autocomplete
namespace diamond::spacing::helpers {
NS_INLINE NSString *DESpacingValueAsString(const diamond::engine::Spacing &spacing)
{
  static const auto type = [DETypeInfo typeInfoWithType:DEValueType::SPACING];

  if (spacing.type == diamond::engine::SpacingType::AROUND) {
    return autocomplete::Around.name;
  } else if (spacing.type == diamond::engine::SpacingType::BETWEEN) {
    return autocomplete::Between.name;
  }
  // Format the string as a number
  return [DEValueFormatter stringFromNumber:spacing.value typeInfo:type];
}

NS_INLINE BOOL DESpacingHasFixedValue(const diamond::engine::Spacing &s)
{
  return s.type == diamond::engine::SpacingType::FIXED;
}

NS_INLINE std::optional<diamond::engine::Spacing> DEUpdateSpacing(diamond::engine::Spacing currentSpacing,
                                                                  NSString *stringValue,
                                                                  std::optional<DEInspectorAutocompleteOption> option,
                                                                  DEValueFormatter *formatter)
{
  diamond::engine::SpacingType newSpacingType = currentSpacing.type;
  DEFloat newAxisValue = currentSpacing.value;

  if (option.has_value()) {
    const auto &currentOption = option.value();
    // If we have a matching autocomplete option then update what our spacing type is
    if ([currentOption.identifier isEqualToString:diamond::spacing::autocomplete::Around.identifier]) {
      newSpacingType = diamond::engine::SpacingType::AROUND;
    } else if ([currentOption.identifier isEqualToString:diamond::spacing::autocomplete::Between.identifier]) {
      newSpacingType = diamond::engine::SpacingType::BETWEEN;
    }
  } else {
    // If we don't match any options then reset to being a FIXED dimension type and parse the text as a number
    newSpacingType = diamond::engine::SpacingType::FIXED;
    static DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
    DEValue *parsedValue = [formatter valueFromString:stringValue typeInfo:typeInfo];
    if (parsedValue) {
      newAxisValue = parsedValue.floatValue;
    } else {
      return std::nullopt;
    }
  }
  currentSpacing.type = newSpacingType;
  currentSpacing.value = newAxisValue;
  return currentSpacing;
}

NS_INLINE DEValue *DEUpdateSpacingValue(DEValue *current,
                                        NSString *stringValue,
                                        std::optional<DEInspectorAutocompleteOption> option,
                                        DEValueFormatter *formatter)
{
  // Get the current spacing value
  diamond::engine::Spacing spacing = current.spacingValue;
  const auto newSpacing = DEUpdateSpacing(spacing, stringValue, option, formatter);
  if (newSpacing.has_value()) {
    return [DEValue valueWithSpacing:newSpacing.value()];
  } else {
    return nil;
  }
}
} // namespace diamond::spacing::helpers
