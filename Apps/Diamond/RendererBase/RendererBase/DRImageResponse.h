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

#import <RendererBase/DRImage.h>
#include <diamond/MediaCore/ImageRequestStatus.h>
#include <folly/memory/not_null.h>

namespace diamond::renderer {
/// Class that wraps a DRImage with a status.
/// An image that comes from a PhotoLibrary for example might not be ready to be rendered but it exists so we need to convey that meaning through this class.
class DRImageResponse {
public:
  static folly::not_null_unique_ptr<DRImageResponse> fromStatusAndImage(const media::ImageRequestStatus status,
                                                                        DRImage *image);
  DRImage *image() const;
  media::ImageRequestStatus status() const;
  DRImageResponse(const media::ImageRequestStatus status, DRImage *image)
    : status_(status)
    , image_(image) { };

private:
  media::ImageRequestStatus status_;
  DRImage *image_;
};
} // namespace diamond::renderer
