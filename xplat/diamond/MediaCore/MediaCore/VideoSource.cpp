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

#include "VideoSource.h"

namespace diamond::media {

VideoSource::VideoSource(
    const diamond::url& url,
    const ContentOrientation contentOrientation,
    const bool isMirrored,
    const ColorBufferType colorBufferType)
    : url_(url) {
  setContentOrientation(contentOrientation);
  setIsMirrored(isMirrored);
  setColorBufferType(colorBufferType);
}

const diamond::url& VideoSource::url() const {
  return url_;
}
} // namespace diamond::media
