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

#pragma once

#include <diamond/core/url.h>
#include "MediaDisplayMetadata.h"

namespace diamond::media {
/// This is a class for storing video source and metadata.
class VideoSource : public MediaDisplayMetadata {
 public:
  VideoSource(
      const diamond::url& url,
      const ContentOrientation contentOrientation,
      const bool isMirrored,
      const ColorBufferType colorBufferType);
  const diamond::url& url() const;

 private:
  diamond::url url_;
};
} // namespace diamond::media
