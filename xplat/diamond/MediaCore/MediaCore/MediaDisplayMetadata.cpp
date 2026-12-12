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

#include "MediaDisplayMetadata.h"

namespace diamond::media {

float MediaDisplayMetadata::contentOrientationToRotationDegree(
    ContentOrientation contentOrientation) {
  switch (contentOrientation) {
    case ContentOrientation::Portrait:
      return 0.0;
    case ContentOrientation::LandscapeLeft:
      return 270.0;
    case ContentOrientation::LandscapeRight:
      return 90.0;
    case ContentOrientation::UpsideDown:
      return 180.0;
  }
}

void MediaDisplayMetadata::setContentOrientation(
    const ContentOrientation contentOrientation) {
  contentOrientation_ = contentOrientation;
}

ContentOrientation MediaDisplayMetadata::contentOrientation() const {
  return contentOrientation_;
}

void MediaDisplayMetadata::setIsMirrored(const bool isMirrored) {
  isMirrored_ = isMirrored;
}

bool MediaDisplayMetadata::isMirrored() const {
  return isMirrored_;
}

void MediaDisplayMetadata::setColorBufferType(
    const ColorBufferType colorBufferType) {
  colorBufferType_ = colorBufferType;
}

ColorBufferType MediaDisplayMetadata::colorBufferType() const {
  return colorBufferType_;
}
} // namespace diamond::media
