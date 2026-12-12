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

#import "DEVisualLayoutValuesToEngine.h"

#import <DEReportObjC/DEReportObjC.h>

namespace diamond::layout {
DEFloatVec2 convertContainerAlignmentToVec2(DEContainerAlignment alignment)
{
  switch (alignment) {
    case DEContainerAlignmentTopLeft:
      return {0, 0};
    case DEContainerAlignmentTop:
      return {0.5, 0};
    case DEContainerAlignmentTopRight:
      return {1.0, 0};
    case DEContainerAlignmentRight:
      return {1.0, 0.5};
    case DEContainerAlignmentBottomRight:
      return {1.0, 1.0};
    case DEContainerAlignmentBottom:
      return {0.5, 1.0};
    case DEContainerAlignmentBottomLeft:
      return {0, 1.0};
    case DEContainerAlignmentLeft:
      return {0, 0.5};
    case DEContainerAlignmentCenter:
      return {0.5, 0.5};
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEContainerAlignment, alignment);
  }
}

DEFloatVec4 convertContainerPaddingsToVec4(DEPaddings paddings)
{
  return DEFloatVec4 {paddings.top, paddings.right, paddings.bottom, paddings.left};
}

diamond::engine::FlexDirection convertContainerDirectionToFlexDirection(DEContainerDirection direction)
{
  switch (direction) {
    case DEContainerDirectionVertical:
      return diamond::engine::FlexDirection::COLUMN;
    case DEContainerDirectionHorizontal:
      return diamond::engine::FlexDirection::ROW;
    case DEContainerDirectionGrid:
      return diamond::engine::FlexDirection::GRID;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEContainerDirection, direction);
  }
}

static diamond::engine::Dimension _convertContainerDimensionToEngineDimension(DESizeDimension dimension)
{
  switch (dimension.type) {
    case DESizeDimensionTypeFixed:
      return diamond::engine::DimensionMake(dimension.value);
    case DESizeDimensionTypeAuto:
      return diamond::engine::DimensionMakeAuto();
    case DESizeDimensionTypeGrow:
      return diamond::engine::DimensionMakeGrow();
    case DESizeDimensionTypePercentage:
      return diamond::engine::DimensionMakePercentage(dimension.value);
    default:
      // This enum does not have a 0 value
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESizeDimensionType, dimension.type);
  }
}

diamond::engine::DimensionVec2 convertContainerSizeToDimensionVec2(DESize size)
{
  return {_convertContainerDimensionToEngineDimension(size.width),
          _convertContainerDimensionToEngineDimension(size.height)};
}

static diamond::engine::Spacing _convertContainerSpacingToEngineSpacing(DESpacing spacing)
{
  switch (spacing.type) {
    case DESpacingTypeFixed:
      return {diamond::engine::SpacingType::FIXED, spacing.value};
    case DESpacingTypeBetween:
      return {diamond::engine::SpacingType::BETWEEN, 0};
    case DESpacingTypeAround:
      return {diamond::engine::SpacingType::AROUND, 0};
    default:
      // This enum does not have a 0 value
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESpacingType, spacing.type);
  }
}

diamond::engine::SpacingVec2 convertContainerSpacingToSpacingVec2(DESpacing x, DESpacing y)
{
  return {_convertContainerSpacingToEngineSpacing(x), _convertContainerSpacingToEngineSpacing(y)};
}
} // namespace diamond::layout
