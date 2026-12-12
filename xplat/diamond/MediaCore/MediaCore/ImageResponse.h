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

#include <memory>

#include <folly/memory/not_null.h>

#include "ImageRequestStatus.h"

namespace diamond::media {
class ImageContainer;

/// Class that wraps an ImageContainer (which works as an image) with a
/// status.
/// An image that comes from a PhotoLibrary for example might not be
/// ready to be rendered but it exists so we need to convey that meaning through
/// this class.
class ImageResponse {
 public:
  static folly::not_null_unique_ptr<ImageResponse> fromStatusAndImage(
      const ImageRequestStatus status,
      std::shared_ptr<ImageContainer> image);
  const std::shared_ptr<ImageContainer>& imageContainer() const;
  ImageRequestStatus status() const;
  ImageResponse(
      const ImageRequestStatus status,
      std::shared_ptr<ImageContainer> image)
      : status_(status), image_(std::move(image)) {};

 private:
  ImageRequestStatus status_;
  std::shared_ptr<ImageContainer> image_;
};
} // namespace diamond::media
