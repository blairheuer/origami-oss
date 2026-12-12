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

#include "jsi_image.h"

#include <string>

#include <diamond/foundation/resource_file.h>

#include "jsi_engine_interop.h"

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::js {
#pragma mark - Getters

Value Image::getWidth(Runtime& rt) {
  return image_ ? Value{static_cast<int>(image_->width())} : Value{0};
}

Value Image::getHeight(Runtime& rt) {
  return image_ ? Value{static_cast<int>(image_->height())} : Value{0};
}

Value Image::getFormat(Runtime& rt) {
  std::string formatStr = "Unknown";
  if (image_) {
    switch (image_->imageInfo().format) {
      case engine::ImageFormat::JPEG:
        formatStr = "JPEG";
        break;
      case engine::ImageFormat::PNG:
        formatStr = "PNG";
        break;
      case engine::ImageFormat::GIF:
        formatStr = "GIF";
        break;
      case engine::ImageFormat::WEBP:
        formatStr = "WEBP";
        break;
      case engine::ImageFormat::HDR:
        formatStr = "HDR";
        break;
      case engine::ImageFormat::EXR:
        formatStr = "EXR";
        break;
      case engine::ImageFormat::RAW:
        formatStr = "RAW";
        break;
      case engine::ImageFormat::INVALID:
        break;
    }
  }
  return String::createFromUtf8(rt, formatStr);
}

Value Image::getPixelAt(Runtime& rt) {
  return Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "getPixelAt"),
      2,
      [this](
          Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        if (count != 2) {
          throw JSError(
              rt, "getPixelAt method needs two parameters row and column");
        }

        if (!args[0].isNumber()) {
          throw JSError(rt, "row parameter must be numeric");
        }
        auto row = static_cast<unsigned int>(args[0].getNumber());

        if (!args[1].isNumber()) {
          throw JSError(rt, "column parameter must be numeric");
        }
        auto column = static_cast<unsigned int>(args[1].getNumber());
        if (image_ == nullptr) {
          throw JSError(rt, "Can't read a pixel from a null image");
        }
        auto color = image_->getPixel(row, column);

        Object obj(rt);
        obj.setProperty(rt, "x", Value(color.r / 255.));
        obj.setProperty(rt, "y", Value(color.g / 255.));
        obj.setProperty(rt, "z", Value(color.b / 255.));
        obj.setProperty(rt, "w", Value(color.a / 255.));
        return facebook::jsi::Value(rt, obj);
      });
}

Value Image::setPixelAt(Runtime& rt) {
  return Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "setPixelAt"),
      3,
      [this](
          Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        if (isReadOnly_) {
          throw JSError(
              rt,
              "setPixelAt can only be called on Images created within the JS Patch Context. Images passed from patches are read-only");
        }

        if (count != 3) {
          throw JSError(
              rt,
              "setPixelAt method needs three parameters: row and column for the pixel position and the color");
        }

        if (!args[0].isNumber()) {
          throw JSError(rt, "row parameter must be numeric");
        }
        auto row = static_cast<unsigned int>(args[0].getNumber());

        if (!args[1].isNumber()) {
          throw JSError(rt, "column parameter must be numeric");
        }

        auto column = static_cast<unsigned int>(args[1].getNumber());

        if (!args[2].isObject()) {
          throw JSError(rt, "color parameter must be a color object");
        }

        auto vec = vecFromObj(args[2].getObject(rt), rt);
        if (vec.size() < 3) {
          throw JSError(rt, "color parameter must be a color object");
        }

        auto colorVal = engine::irgba(
            static_cast<u_int8_t>(std::round(vec[0] * 255.)),
            static_cast<u_int8_t>(std::round(vec[1] * 255.)),
            static_cast<u_int8_t>(std::round(vec[2] * 255.)),
            static_cast<u_int8_t>(
                std::round((vec.size() == 4 ? vec[3] : 1.) * 255.)));

        image_->setPixel(row, column, colorVal);
        return Value::undefined();
      });
}

std::shared_ptr<const engine::ImageResource> Image::imageResource() const {
  return image_->imageResource();
}

engine::ID Image::resourceID() const {
  return image_->resourceID();
}

void Image::installAsGlobalCtor(facebook::jsi::Runtime& runtime) {
  Function ctor = Function::createFromHostFunction(
      runtime,
      PropNameID::forAscii(runtime, "ImageFn"),
      4,
      [](Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        std::shared_ptr<Image> newHostObject;
        if (count == 1) {
          // This is the Empty Image constructor

          if (!args[0].isObject()) {
            throw JSError(rt, "Parameter must be a size object.");
          }

          auto vec = vecFromObj(args[0].getObject(rt), rt);
          if (vec.size() != 2) {
            throw JSError(rt, "Parameter must be a size object.");
          }

          newHostObject = std::make_shared<Image>(engine::FloatVec2{
              vec[0],
              vec[1],
          });
        } else if (count == 2) {
          // This is the "Copy" constructor

          if (!args[0].isObject()) {
            throw JSError(rt, "Parameter #1 must be an Image object.");
          }

          auto obj = args[0].getObject(rt);
          if (!obj.isHostObject(rt)) {
            throw JSError(rt, "Parameter #1 must be an Image object.");
          }

          auto hostObject = obj.asHostObject(rt);
          std::shared_ptr<Image> imgParam =
              std::dynamic_pointer_cast<Image>(hostObject);
          if (imgParam == nullptr) {
            throw JSError(rt, "Parameter #1 must be an Image object.");
          }

          if (!args[1].isObject()) {
            throw JSError(rt, "Parameter #2 must be a size object.");
          }

          auto vec = vecFromObj(args[1].getObject(rt), rt);
          if (vec.size() != 2) {
            throw JSError(rt, "Parameter #2 must be a size object.");
          }

          auto imgSize = engine::FloatVec2{
              vec[0],
              vec[1],
          };
          if (imgParam->image_ == nullptr) {
            throw JSError(
                rt, "Cannot create an image from an empty/invalid image.");
          }
          newHostObject = std::make_shared<Image>(imgParam, imgSize);
        } else if (count == 3) {
          // This is the ArrayBuffer constructor

          if (!args[0].isObject()) {
            throw JSError(rt, "Parameter #1 must be an ArrayBuffer.");
          }

          auto obj = args[0].getObject(rt);
          if (!obj.isArrayBuffer(rt)) {
            throw JSError(rt, "Parameter #1 must be an ArrayBuffer.");
          }

          auto arrayBuffer = obj.getArrayBuffer(rt);

          if (!args[1].isNumber() || !args[2].isNumber()) {
            throw JSError(rt, "Parameters #2 and #3 must be numeric.");
          }

          auto row = static_cast<unsigned int>(args[1].getNumber());
          auto column = static_cast<unsigned int>(args[2].getNumber());

          if (arrayBuffer.length(rt) != (row * column * 4)) {
            throw JSError(
                rt,
                "The Size of the buffer doesn't match the size of the image.");
          }

          newHostObject =
              std::make_shared<Image>(arrayBuffer.data(rt), row, column);
        } else {
          throw JSError(
              rt, "Image: Wrong number of parameters to initialize an image.");
        }

        return Object::createFromHostObject(rt, newHostObject);
      });

  Object proto = Object(runtime);
  ctor.setProperty(runtime, "prototype", proto);
  runtime.global().setProperty(runtime, "ImageFn", Value(runtime, ctor));
}
} // end namespace diamond::js
