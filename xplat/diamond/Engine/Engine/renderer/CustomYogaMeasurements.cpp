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

#include "CustomYogaMeasurements.h"

#include <diamond/foundation/geometry.h>
#include <folly/container/F14Map.h>

// TODO: Remove this code when TextBuilder uses TextBuilderSkia
// inside.

using namespace diamond::text;
namespace diamond::engine {
static YGSize _customMeasurements(
    const DimensionVec2& sizeFromPort,
    const float availableWidth,
    const float availableHeight,
    const std::function<YGSize(
        const YGSize& size,
        bool* const widthIsAuto,
        bool* const heightIsAuto)> computedSizeLambda) {
  const Dimension& widthDimension = sizeFromPort.x;
  const Dimension& heightDimension = sizeFromPort.y;

  YGSize size = {
      static_cast<float>(fabs(widthDimension.value)),
      static_cast<float>(fabs(heightDimension.value))};

  // Adjust the size we will pass to computation based on the type of size.

  bool widthIsAuto = false;
  switch (widthDimension.type) {
    case DimensionType::FIXED:
      // No-op
      break;
    case DimensionType::AUTO:
      widthIsAuto = true;
      break;
    case DimensionType::GROW:
    case DimensionType::PERCENTAGE:
      // availableWidth already adjusted for growth or percentage
      if (!YGFloatIsUndefined(availableWidth)) {
        size.width = availableWidth;
      } else {
        widthIsAuto = true;
      }
      break;
  }

  bool heightIsAuto = false;
  switch (heightDimension.type) {
    case DimensionType::FIXED:
      // No-op
      break;
    case DimensionType::AUTO:
      heightIsAuto = true;
      break;
    case DimensionType::GROW:
    case DimensionType::PERCENTAGE:
      // availableHeight already adjusted for growth or percentage
      if (!YGFloatIsUndefined(availableHeight)) {
        size.height = availableHeight;
      } else {
        heightIsAuto = true;
      }
      break;
  }

  const YGSize computedSize =
      computedSizeLambda(size, &widthIsAuto, &heightIsAuto);

  // Update size based on computation factoring in the original size type.

  if (widthIsAuto) {
    size.width = computedSize.width;
  }
  if (heightIsAuto) {
    size.height = computedSize.height;
  }

  return size;
}

YGSize measureText(
    const std::shared_ptr<diamond::text::TextBuilder>& textBuilder,
    const DimensionVec2& sizeFromPort,
    const TextSettings& textSettings,
    YogaNodeContext* const yogaNodeContext,
    const float availableWidth,
    const float availableHeight,
    const bool useCapHeightBaseline) {
  if (!useCapHeightBaseline) {
    yogaNodeContext->setAlignmentInsets({0, 0, 0, 0});
  }

  return _customMeasurements(
      sizeFromPort,
      availableWidth,
      availableHeight,
      [&](const YGSize& size,
          bool* const widthIsAuto,
          bool* const heightIsAuto) -> YGSize {
        // A zero width or height is also used to signify auto, so if we see
        // those values, update the booleans (so that the calling method will
        // set the result) and we will use all available space instead of zero
        // space.
        if (!*widthIsAuto && diamond::math::FloatsEqual(size.width, 0.f)) {
          *widthIsAuto = true;
        }
        if (!*heightIsAuto && diamond::math::FloatsEqual(size.height, 0.f)) {
          *heightIsAuto = true;
        }

        const FloatVec2 maxSize = {
            .x = (*widthIsAuto ? TextBuilder::maxAutoSize() : size.width),
            .y = (*heightIsAuto ? TextBuilder::maxAutoSize() : size.height),
        };

    // TODO: Remove this code when TextBuilder uses TextBuilderSkia
    // inside.

        textBuilder->applyTextSettings(textSettings);

        if (useCapHeightBaseline) {
          TextMeasurement measurement =
              textBuilder->measureFromCapHeightToBaselineWithSize(maxSize);

          yogaNodeContext->setAlignmentInsets(
              {0,
               -measurement.paddingNeededAboveCapHeight,
               0,
               -measurement.paddingNeededBelowBaseline});

          return {
              static_cast<float>(measurement.width),
              static_cast<float>(measurement.height)};
        } else {
          auto rect = textBuilder->boundingRectWithSize(maxSize);
          return {
              static_cast<float>(rect.width()),
              static_cast<float>(rect.height()),
          };
        }
      });
}

YGSize measureShape(
    const DimensionVec2& sizeFromPort,
    const std::optional<Path>& optionalPath,
    const float availableWidth,
    const float availableHeight) {
  return _customMeasurements(
      sizeFromPort,
      availableWidth,
      availableHeight,
      [&optionalPath](
          const YGSize& size,
          bool* const widthIsAuto,
          bool* const heightIsAuto) -> YGSize {
        YGSize computedSize = YGSize{0, 0};
        if (*widthIsAuto || *heightIsAuto) {
          if (optionalPath.has_value()) {
            const auto shapeBoundingBox = optionalPath->boundingBox();
            if (!rectangleIsEmpty(shapeBoundingBox)) {
              computedSize = YGSize{
                  static_cast<float>(shapeBoundingBox.width()),
                  static_cast<float>(shapeBoundingBox.height())};
            }
          }
        }
        return computedSize;
      });
}
} // namespace diamond::engine
