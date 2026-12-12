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

#include <diamond/foundation/IScriptingPatchEval.h>
#include <diamond/image/Image.h>
#include <diamond/jscore/JSIFunctionalClass.h>
#include <hermes/hermes.h>

namespace diamond::js {
/// This class is an interface to be able to manipulate an image on JS
/// Interface.
class Image final : public JSIFunctionalClass {
 public:
  /// Creates an Image from a patch.
  explicit Image(std::shared_ptr<image::Image> image)
      : JSIFunctionalClass("Image", initGetters(), {}),
        image_(image),
        isReadOnly_(true) {}

  /// Creates an empty Image to be filled later via setPixelAt...
  explicit Image(engine::FloatVec2 size)
      : JSIFunctionalClass("Image", initGetters(), {}),
        image_(std::make_shared<image::Image>(std::move(size))),
        isReadOnly_(false) {}

  /// Creates an Image out of an ArrayBuffer in JS.
  Image(const uint8_t* ptr, const unsigned int width, const unsigned int height)
      : JSIFunctionalClass("Image", initGetters(), {}),
        image_(
            std::make_shared<image::Image>(
                ptr,
                width,
                height,
                image::PixelFormat::RGBA8)),
        isReadOnly_(false) {}

  /// Creates a copy image out of an image
  Image(std::shared_ptr<js::Image> image, engine::FloatVec2 size)
      : JSIFunctionalClass("Image", initGetters(), {}),
        image_(std::make_shared<image::Image>(image->image_, std::move(size))),
        isReadOnly_(false) {}

  std::shared_ptr<const engine::ImageResource> imageResource() const;

  engine::ID resourceID() const;

  static void installAsGlobalCtor(facebook::jsi::Runtime& rt);

 private:
#pragma mark - Members

  std::shared_ptr<image::Image> image_;
  const bool isReadOnly_;

#pragma mark - Methods

  std::unordered_map<std::string, js::getterFn> initGetters() {
    return {
        {"width",
         [this](auto&& PH1) {
           return getWidth(std::forward<decltype(PH1)>(PH1));
         }},
        {"height",
         [this](auto&& PH1) {
           return getHeight(std::forward<decltype(PH1)>(PH1));
         }},
        {"format",
         [this](auto&& PH1) {
           return getFormat(std::forward<decltype(PH1)>(PH1));
         }},
        {"getPixelAt",
         [this](auto&& PH1) {
           return getPixelAt(std::forward<decltype(PH1)>(PH1));
         }},
        {"setPixelAt",
         [this](auto&& PH1) {
           return setPixelAt(std::forward<decltype(PH1)>(PH1));
         }},
    };
  }

  facebook::jsi::Value getWidth(facebook::jsi::Runtime&);
  facebook::jsi::Value getHeight(facebook::jsi::Runtime&);
  facebook::jsi::Value getFormat(facebook::jsi::Runtime&);
  facebook::jsi::Value getPixelAt(facebook::jsi::Runtime&);
  facebook::jsi::Value setPixelAt(facebook::jsi::Runtime&);
};
} // end namespace diamond::js
