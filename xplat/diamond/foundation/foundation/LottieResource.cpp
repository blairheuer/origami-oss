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

#include "LottieResource.h"

namespace diamond::engine {
LottieResource::LottieResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    const std::shared_ptr<ResourceFile>& preview,
    LottieFileFormat format,
    const Float duration,
    const Float width,
    const Float height)
    : Resource(Type::LOTTIE_ANIMATION, name, file, bookmark, preview),
      format_(format),
      duration_(duration),
      width_(width),
      height_(height) {}

static std::shared_ptr<ResourceFile> fileFromUnstructured(
    const Value::UnstructuredRefOrCopy uu,
    std::string cacheName) {
  std::string data = uu.unstructured.asPrettyString();
  std::shared_ptr<ResourceFile> resourceFile = std::make_shared<ResourceFile>();
  resourceFile->type = ResourceFileType::MAIN;
  resourceFile->cacheFileName = cacheName;
  resourceFile->data = std::vector<uint8_t>(data.begin(), data.end());
  resourceFile->dataSize = data.length();

  return resourceFile;
}

LottieResource::LottieResource(
    const std::string& name,
    const Value::UnstructuredRefOrCopy uu)
    : Resource(Type::LOTTIE_ANIMATION, name, fileFromUnstructured(uu, name)),
      format_(LottieFileFormat::JSON) {
  Integer frameRate = 0;
  Integer animationFrameCount = 0;
  auto vecData = uu.unstructured;
  // Extracts the relevant information from the Dictionary
  if (vecData.type() != Unstructured::Type::MAP) {
    width_ = 0.;
    height_ = 0.;
    duration_ = 0.;
    return;
  }
  const auto& vectorMap = vecData.asMap();

  // See
  // https://github.com/airbnb/lottie-web/blob/master/docs/json/animation.json
  // for documentation on the JSON keys.
  if (const auto it = vectorMap.find("fr"); it != vectorMap.cend()) {
    frameRate = it->second.asInteger();
  }
  // Lottie animations have an inpoint and outpoint, which specify the start
  // and end frames for an animation. The total frames is the difference of the
  // two.
  if (const auto it = vectorMap.find("op"); it != vectorMap.cend()) {
    if (const auto it2 = vectorMap.find("ip"); it2 != vectorMap.cend()) {
      animationFrameCount = it->second.asInteger() - it2->second.asInteger();
    }
  }

  if (const auto it = vectorMap.find("w"); it != vectorMap.cend()) {
    if (const auto it2 = vectorMap.find("h"); it2 != vectorMap.cend()) {
      width_ = it->second.asFloat();
      height_ = it2->second.asFloat();
    }
  }

  duration_ =
      diamond::engine::killNaNs((Float)animationFrameCount / (Float)frameRate);
}

LottieFileFormat LottieResource::format(void) const {
  return format_;
}

Float LottieResource::duration(void) const {
  return duration_;
}

Float LottieResource::width(void) const {
  return width_;
}

Float LottieResource::height(void) const {
  return height_;
}

#pragma mark - Casting

bool resourceIsLottieFile(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::LOTTIE_ANIMATION : false;
}

std::shared_ptr<const LottieResource> resourceAsLottie(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsLottieFile(resource)
      ? std::static_pointer_cast<const LottieResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
