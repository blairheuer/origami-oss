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

#include <diamond/MediaCore/ImageResponse.h>
#include <diamond/MediaCore/VideoSource.h>
#include <diamond/core/url.h>
#include <diamond/foundation/resource_generated.h>
#include "diamond/foundation/PhotoLibrary.h"

namespace diamond::client::photolibrary {

struct MediaItem {
  long id;
  std::string filePath;
  std::string album;
  std::string type;
  double naturalSizeWidth;
  double naturalSizeHeight;
  uint64_t creationDate;
  double duration;
  bool isFavorite;

  MediaItem(
      long id,
      const std::string& filePath,
      const std::string& album,
      const std::string& type,
      double naturalSizeWidth,
      double naturalSizeHeight,
      uint64_t creationDate,
      double duration,
      bool isFavorite)
      : id(id),
        filePath(filePath),
        album(album),
        type(type),
        naturalSizeWidth(naturalSizeWidth),
        naturalSizeHeight(naturalSizeHeight),
        creationDate(creationDate),
        duration(duration),
        isFavorite(isFavorite) {}
};

class IPhotoLibraryManager
    : public std::enable_shared_from_this<IPhotoLibraryManager> {
 public:
  /**
   * This will make a call to kotlin via JNI. On kotlin, we will check
   * whether the app has permission to access the photos and videos stored
   * on the device. If the app doesn't have permission, it will request
   * permission.
   *
   * After that we will fetch all the photos and videos, send the array to
   * C++ via JNI where it will be stored in two arrays, one for photos and
   * one for videos.
   *
   * This also starts a listener that checks for changes in the photos/videos
   * stored on the device and calls changedAssets() below.
   */
  virtual void authorizeAndFetchAssets() = 0;

  /**
   * On kotlin, we have a listener for changes in the photos/videos stored on
   * the device. This is called from it. This doesn't get the exact media files
   * changed, rather it requeries the files and make updates as needed.
   */
  virtual void updateAssets(const std::vector<MediaItem>& mediaList) = 0;

  /**
   * Returns the image data for the given image ID from the array of medias
   * already fetched.
   */
  virtual folly::not_null_unique_ptr<media::ImageResponse> getImage(
      diamond::engine::ID id,
      diamond::engine::Size size,
      diamond::engine::Float scale) const = 0;

  /**
   * Calls the listener with the video url for the given video ID from the
   * array of medias already fetched.
   */
  virtual void getVideo(
      diamond::engine::ID id,
      const std::function<
          void(const std::optional<std::shared_ptr<diamond::media::VideoSource>>
                   responseVideoSource)>&) const = 0;

  /**
   * Checks if a given image ID is present in the array of media already
   * fetched. If the image ID is present, but the asset is not an image, it
   * will return false.
   */
  virtual bool isFromPhotoLibrary(diamond::engine::ID id) const = 0;

  /**
   * Checks if a given video ID is present in the array of media already
   * fetched. If the image ID is present, but the asset is not a video, it
   * will return false.
   */
  virtual bool isVideoFromPhotoLibrary(diamond::engine::ID id) const = 0;

  virtual const engine::PhotoLibrary& photoLibrary() const = 0;

  virtual ~IPhotoLibraryManager() = default;
};
} // namespace diamond::client::photolibrary
