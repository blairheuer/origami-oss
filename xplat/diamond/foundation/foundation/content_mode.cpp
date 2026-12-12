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

#include "content_mode.h"

#include <diamond/foundation/dmath.h>

#include <cmath>

using namespace diamond::engine;

namespace diamond::foundation {

engine::Rectangle aspectFillRectFromSize(
    const engine::Size& naturalSize,
    const engine::Size& targetSize) {
  return aspectFillRectFromRect(
      naturalSize, deRectangleMake(PointZero, targetSize));
}

engine::Rectangle aspectFitRectFromSize(
    const engine::Size& naturalSize,
    const engine::Size& targetSize) {
  return aspectFitRectFromRect(
      naturalSize, deRectangleMake(PointZero, targetSize));
}

engine::Float aspectFitScaleFactor(
    const engine::Size& naturalSize,
    const engine::Size& targetSize) {
  if (math::FloatIsZero(naturalSize.width()) ||
      math::FloatIsZero(naturalSize.height())) {
    return 1.0;
  }

  // Determine the axis we need to use
  const bool stretchToHeight = (targetSize.height() / naturalSize.height() *
                                naturalSize.width()) <= targetSize.width();
  if (stretchToHeight) {
    return targetSize.height() / naturalSize.height();
  } else {
    return targetSize.width() / naturalSize.width();
  }
}

engine::Rectangle rectFromSizeWithContentMode(
    const engine::Size& naturalSize,
    const engine::Size& targetSize,
    const engine::ContentMode contentMode) {
  return rectFromRectWithContentMode(
      naturalSize, deRectangleMake(PointZero, targetSize), contentMode);
}

engine::Rectangle aspectFillRectFromRect(
    const engine::Size& naturalSize,
    const engine::Rectangle& targetRect) {
  if (math::FloatIsZero(naturalSize.width()) ||
      math::FloatIsZero(naturalSize.height())) {
    return RectangleZero;
  }
  const auto targetSize = targetRect.size();
  Float wScale = targetSize.width() / naturalSize.width();
  Rectangle wRect = deRectangleMake(
      targetRect.xPos(),
      targetRect.yPos() +
          std::floor(targetSize.height() - naturalSize.height() * wScale) / 2.0,
      targetSize.width(),
      std::ceil(naturalSize.height() * wScale));

  Float hScale = targetSize.height() / naturalSize.height();
  Rectangle hRect = deRectangleMake(
      targetRect.xPos() +
          floor(targetSize.width() - naturalSize.width() * hScale) / 2.0,
      targetRect.yPos(),
      std::ceil(naturalSize.width() * hScale),
      targetSize.height());

  Float naturalRatio = naturalSize.width() / naturalSize.height();

  if ((naturalRatio < 1. && wRect.size().height() < targetSize.height()) ||
      !(naturalRatio < 1. || hRect.size().width() < targetSize.width())) {
    return hRect;
  } else {
    return wRect;
  }
}

engine::Rectangle aspectFitRectFromRect(
    const engine::Size& naturalSize,
    const engine::Rectangle& targetRect) {
  if (math::FloatIsZero(naturalSize.width()) ||
      math::FloatIsZero(naturalSize.height())) {
    return RectangleZero;
  }

  const auto targetSize = targetRect.size();
  Float targetRatio = targetSize.width() / targetSize.height();
  Float naturalRatio = naturalSize.width() / naturalSize.height();

  if (targetRatio > naturalRatio) {
    Float hScale = targetSize.height() / naturalSize.height();
    return deRectangleMake(
        targetRect.xPos() +
            std::floor(targetSize.width() - naturalSize.width() * hScale) / 2.0,
        targetRect.yPos(),
        std::ceil(naturalSize.width() * hScale),
        targetSize.height());
  } else {
    Float wScale = targetSize.width() / naturalSize.width();
    return deRectangleMake(
        targetRect.xPos(),
        targetRect.yPos() +
            std::floor(targetSize.height() - naturalSize.height() * wScale) /
                2.0,
        targetSize.width(),
        ceil(naturalSize.height() * wScale));
  }
}

engine::Rectangle rectFromRectWithContentMode(
    const engine::Size& naturalSize,
    const engine::Rectangle& targetRect,
    const engine::ContentMode contentMode) {
  Rectangle newRect = targetRect;
  switch (contentMode) {
    case diamond::engine::ContentMode::RESIZE_ASPECT:
      newRect = aspectFitRectFromRect(naturalSize, targetRect);
      break;
    case diamond::engine::ContentMode::RESIZE_ASPECT_FILL:
      newRect = aspectFillRectFromRect(naturalSize, targetRect);
      break;
    case diamond::engine::ContentMode::RESIZE:
    case diamond::engine::ContentMode::TILE:
      break;
  }
  return newRect;
}

} // end namespace diamond::foundation
