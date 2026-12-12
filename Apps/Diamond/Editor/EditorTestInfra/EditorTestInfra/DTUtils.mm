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

#import "DTUtils.h"

#import <DEReportObjC/DEReportObjC.h>

using namespace diamond::engine;

namespace diamond::test {
diamond::engine::Dimension dimensionFromSizeDimension(const DTSizeDimension &d)
{
  switch (d.type) {
    case DTSizeDimensionType::FIXED:
      return DimensionMake(d.value);
    case DTSizeDimensionType::AUTO:
      return DimensionMakeAuto();
    case DTSizeDimensionType::GROW:
      return DimensionMakeGrow();
    case DTSizeDimensionType::PERCENTAGE:
      return DimensionMakePercentage(d.value);
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DTSizeDimensionType, d.type);
  }
}

diamond::engine::DimensionVec2 dimensionVec2FromSize(const DTSize &s)
{
  return {dimensionFromSizeDimension(s.width), dimensionFromSizeDimension(s.height)};
}

FloatVec2 alignmentToFloatVec2(const DTAlign a)
{
  switch (a) {
    case DTAlign::TopLeft:
      return {0.0, 0.0};
    case DTAlign::TopCenter:
      return {0.5, 0.0};
    case DTAlign::TopRight:
      return {1.0, 0.0};
    case DTAlign::RightMiddle:
      return {1.0, 0.5};
    case DTAlign::BottomRight:
      return {1.0, 1.0};
    case DTAlign::BottomCenter:
      return {0.5, 1.0};
    case DTAlign::BottomLeft:
      return {0.0, 1.0};
    case DTAlign::LeftMiddle:
      return {0.0, 0.5};
    case DTAlign::Center:
      return {0.5, 0.5};
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DTAlign, a);
  }
}

bool caseInsensitiveCompare(const std::string &str1, const std::string &str2)
{
  return ((str1.size() == str2.size()) &&
          std::equal(str1.begin(), str1.end(), str2.begin(), [](const char &c1, const char &c2) {
            return (c1 == c2 || std::tolower(c1) == std::tolower(c2));
          }));
}
}
