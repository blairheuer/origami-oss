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

#include "jsi_engine_interop.h"

#include <mutex>
#include <optional>
#include <vector>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/value.h>
#include <diamond/image/Image.h>
#include <hermes/hermes.h>

#include "jsi_image.h"
#include "jsi_resource.h"

namespace diamond::js {

#pragma mark - Private Class
#pragma region Private Class

/// This class needs to conform to MutableBuffer so we can create an ArrayBuffer
/// in JS
namespace {
class RawBuffer final : public facebook::jsi::MutableBuffer {
 public:
  explicit RawBuffer(std::unique_ptr<folly::IOBuf> buff)
      : buff_(std::move(buff)) {
    buff_->coalesce();
  }

  size_t size() const override {
    return buff_->length();
  }

  uint8_t* data() override {
    return buff_->writableData();
  }

 private:
  std::unique_ptr<folly::IOBuf> buff_;
};
} // namespace

#pragma endregion

#pragma mark - Private Functions
#pragma region Private Functions

static engine::Unstructured jsiArrayToUnstructured(
    const facebook::jsi::Array& arr,
    facebook::jsi::Runtime& rt) {
  const size_t length = arr.length(rt);
  engine::Unstructured::Array result;
  result.reserve(length);

  for (size_t i = 0; i < length; i++) {
    result.emplace_back(jsiValueToUnstructured(arr.getValueAtIndex(rt, i), rt));
  }
  return result;
}

static engine::Unstructured jsiObjectToUnstructured(
    const facebook::jsi::Object& obj,
    facebook::jsi::Runtime& rt) {
  if (obj.isArray(rt)) {
    return jsiArrayToUnstructured(obj.asArray(rt), rt);
  } else if (obj.isArrayBuffer(rt)) {
    return "[ArrayBuffer]";
  } else if (obj.isFunction(rt)) {
    return "[Function]";
  } else if (obj.isHostObject(rt)) {
    return "[HostObject]";
  } else {
    engine::Unstructured::Map result;
    auto props = obj.getPropertyNames(rt);
    const size_t length = props.length(rt);
    for (size_t i = 0; i < length; i++) {
      const std::string propertyName =
          props.getValueAtIndex(rt, i).asString(rt).utf8(rt);
      result[propertyName] =
          jsiValueToUnstructured(obj.getProperty(rt, propertyName.c_str()), rt);
    }
    return result;
  }
}

static std::optional<engine::Float> _numberValueFromJSIObjectProperty(
    const facebook::jsi::Object& obj,
    facebook::jsi::Runtime& rt,
    const char* property) {
  const auto value = obj.getProperty(rt, property);
  if (value.isNumber()) {
    return engine::killNaNs(value.asNumber());
  }
  return std::nullopt;
}

std::vector<engine::Float> vecFromObj(
    const facebook::jsi::Object& obj,
    facebook::jsi::Runtime& rt) {
  std::vector<engine::Float> result;
  static std::once_flag t;
  static std::vector<std::vector<std::string>> allValidVecPropNames;
  std::call_once(t, [&]() {
    allValidVecPropNames = {
        {"x", "y", "z", "w"},
        {"X", "Y", "X", "W"},
        {"r", "g", "b", "a"},
        {"R", "G", "B", "A"},
        {"w", "h"},
        {"W", "H"},
        {"red", "green", "blue", "alpha"},
        {"width", "height"},
    };
  });

  for (const auto& vecPropNames : allValidVecPropNames) {
    for (const auto& propName : vecPropNames) {
      // If we have a valid property name we also need to confirm it is a
      // numeric value.
      auto prop = _numberValueFromJSIObjectProperty(obj, rt, propName.c_str());
      if (prop) {
        result.emplace_back(*prop);
      }
    }
    // If we added values to the vector, we don't continue iterating to other
    // options.
    if (!result.empty()) {
      break;
    }
  }
  return result;
}

#pragma endregion

#pragma mark - Public Functions
#pragma region Public Functions

engine::Unstructured jsiValueToUnstructured(
    const facebook::jsi::Value& value,
    facebook::jsi::Runtime& rt) {
  if (value.isNumber()) {
    return engine::killNaNs(value.asNumber());
  } else if (value.isBool()) {
    return static_cast<engine::Bool>(value.asBool());
  } else if (value.isString()) {
    return value.getString(rt).utf8(rt);
  } else if (value.isObject()) {
    return jsiObjectToUnstructured(value.getObject(rt), rt);
  } else if (value.isUndefined()) {
    // Undefined in JS does not exist in Unstructured. So we're returning empty.
    return engine::Unstructured::empty();
  } else if (value.isNull()) {
    return engine::Unstructured::empty();
  } else {
    DEReportMustFix("Invalid jsi type in unstructured data");
    return engine::Unstructured::empty();
  }
}

engine::Value jsiValueToEngineValue(
    const facebook::jsi::Value& val,
    facebook::jsi::Runtime& rt,
    const engine::Type t,
    engine::IScriptingPatchEval* const ctx,
    std::string& error_out) {
  if (t == engine::Type::UNSTRUCTURED) {
    return engine::Value(jsiValueToUnstructured(val, rt));
  } else if (val.isNumber()) {
    // JSI doesn't have the concept of integer value. All numeric values are
    // always 'double' But we can make the conversion using the type.
    auto v = engine::Value(engine::killNaNs(val.asNumber()));
    if (t == engine::Type::INTEGER) {
      return engine::Value(engine::Integer(v));
    } else {
      return v;
    }
  } else if (val.isBool()) {
    return engine::Value(val.asBool());
  } else if (val.isString()) {
    return engine::Value(val.getString(rt).utf8(rt));
  } else if (val.isObject()) {
    auto obj = val.getObject(rt);
    if (obj.isHostObject(rt)) {
      auto hostObject = obj.asHostObject(rt);

      if (t == engine::Type::IMAGE) {
        std::shared_ptr<Image> img =
            std::dynamic_pointer_cast<Image>(hostObject);
        if (img && ctx) {
          if (auto imageResource = img->imageResource()) {
            return ctx->addResource(imageResource, img->resourceID());
          }
        }
      }

      // Handle JSIResource host objects for all resource types.
      std::shared_ptr<JSIResource> res =
          std::dynamic_pointer_cast<JSIResource>(hostObject);
      if (res && ctx && res->resource()) {
        return ctx->addResource(res->resource(), res->resourceID());
      }
    } else if (obj.isArrayBuffer(rt)) {
      auto arrayBuff = obj.getArrayBuffer(rt);
      auto rawData = engine::RawData(
          folly::IOBuf::copyBuffer(arrayBuff.data(rt), arrayBuff.length(rt)));
      return engine::Value(std::move(rawData));
    } else if (t == engine::Type::COLOR && obj.hasProperty(rt, "stops")) {
      auto u = jsiValueToUnstructured(val, rt);
      return engine::Value(engine::GradientColor::fromUnstructured(u));
    } else {
      auto vec = vecFromObj(obj, rt);
      if (vec.size() == 2) {
        return engine::Value(
            engine::FloatVec2{
                vec[0],
                vec[1],
            });
      } else if (vec.size() == 3) {
        return engine::Value(
            engine::FloatVec3{
                vec[0],
                vec[1],
                vec[2],
            });
      } else if (vec.size() == 4) {
        if (t == engine::Type::COLOR) {
          return engine::Value(
              engine::GradientColor(
                  engine::Color{vec[0], vec[1], vec[2], vec[3]}));
        }
        return engine::Value(
            engine::FloatVec4{
                vec[0],
                vec[1],
                vec[2],
                vec[3],
            });
      }
    }
  }
  error_out =
      "WARNING: Could not convert a JavaScript value into an appropriate Origami type. Ignoring.";
  return engine::Value::defaultValue(t);
}

static facebook::jsi::Value engineImageToJSIValue(
    const diamond::engine::ID resourceID,
    facebook::jsi::Runtime& rt,
    engine::IScriptingPatchEval* const ctx) {
  using namespace diamond::engine;
  if (ctx == nullptr) {
    DEReportMustFix(
        "Missing IScriptingPatchEval context. Please make sure you pass one.");
    return facebook::jsi::Value();
  }

  std::shared_ptr<image::Image> img = nullptr;
  const auto& resource = ctx->getResource(resourceID);
  if (resourceIsImage(resource)) {
    const auto imageResource = resourceAsImage(resource);
    auto imageFile = imageResource->file();
    if (ctx->ensureDataInMemoryForResourceFile(imageFile)) {
      img = std::make_shared<image::Image>(imageResource, resourceID);
    }
  }

  // If not an image, file missing or an empty one, just put an empty image
  if (img == nullptr) {
    img = std::make_shared<image::Image>(nullptr, resourceID);
  }

  auto newHostObject = std::make_shared<js::Image>(std::move(img));
  return facebook::jsi::Value(
      rt, facebook::jsi::Object::createFromHostObject(rt, newHostObject));
}

facebook::jsi::Value engineValueToJSIValue(
    const engine::Value& value,
    const engine::Type t,
    facebook::jsi::Runtime& rt,
    engine::IScriptingPatchEval* const ctx,
    std::string& error_out) {
  using namespace diamond::engine;
  switch (t) {
    case Type::FLOAT:
      return facebook::jsi::Value(Float(value));
    case Type::VEC2: {
      FloatVec2 vec = FloatVec2(value);
      facebook::jsi::Object obj(rt);
      obj.setProperty(rt, "x", facebook::jsi::Value(Float(vec.x)));
      obj.setProperty(rt, "y", facebook::jsi::Value(Float(vec.y)));
      return facebook::jsi::Value(rt, obj);
    }
    case Type::VEC3: {
      FloatVec3 vec = FloatVec3(value);
      facebook::jsi::Object obj(rt);
      obj.setProperty(rt, "x", facebook::jsi::Value(Float(vec.x)));
      obj.setProperty(rt, "y", facebook::jsi::Value(Float(vec.y)));
      obj.setProperty(rt, "z", facebook::jsi::Value(Float(vec.z)));
      return facebook::jsi::Value(rt, obj);
    }
    case Type::VEC4: {
      FloatVec4 vec = FloatVec4(value);
      facebook::jsi::Object obj(rt);
      obj.setProperty(rt, "x", facebook::jsi::Value(Float(vec.x)));
      obj.setProperty(rt, "y", facebook::jsi::Value(Float(vec.y)));
      obj.setProperty(rt, "z", facebook::jsi::Value(Float(vec.z)));
      obj.setProperty(rt, "w", facebook::jsi::Value(Float(vec.w)));
      return facebook::jsi::Value(rt, obj);
    }
    case Type::COLOR: {
      GradientColor gradientColor = static_cast<GradientColor>(value);

      // Backward compatibility: solid color → {x, y, z, w}
      if (gradientColor.gradientStops.size() <= 1 &&
          gradientColor.type == GradientColorType::NONE) {
        Color color = gradientColor.getFirstColor();
        facebook::jsi::Object obj(rt);
        obj.setProperty(rt, "x", facebook::jsi::Value(Float(color.x)));
        obj.setProperty(rt, "y", facebook::jsi::Value(Float(color.y)));
        obj.setProperty(rt, "z", facebook::jsi::Value(Float(color.z)));
        obj.setProperty(rt, "w", facebook::jsi::Value(Float(color.w)));
        return facebook::jsi::Value(rt, obj);
      }

      auto uu = value.asUnstructuredRefOrCopy();
      return engineValueToJSIValue(
          Value(uu.unstructured), Type::UNSTRUCTURED, rt, ctx, error_out);
    }
    case Type::BOOLEAN:
      return facebook::jsi::Value(Bool(value));
    case Type::INTEGER:
      return facebook::jsi::Value(static_cast<int>(Integer(value)));
    case Type::STRING:
      return facebook::jsi::Value(
          rt, facebook::jsi::String::createFromUtf8(rt, String(value)));
    case Type::UNSTRUCTURED: {
      const auto uu = value.asUnstructuredRefOrCopy();
      const auto& u = uu.unstructured;
      switch (u.type()) {
        case Unstructured::Type::UNDEFINED:
          return facebook::jsi::Value();
        case Unstructured::Type::MAP: {
          const auto& map = u.asMap();
          facebook::jsi::Object obj(rt);
          for (const auto& item : map) {
            obj.setProperty(
                rt,
                item.first.c_str(),
                engineValueToJSIValue(
                    item.second, Type::UNSTRUCTURED, rt, ctx, error_out));
          }
          return facebook::jsi::Value(rt, obj);
        }
        case Unstructured::Type::ARRAY: {
          const auto& arr = u.asArray();
          facebook::jsi::Array jsArray(rt, arr.size());
          for (int i = 0; i < arr.size(); i++) {
            jsArray.setValueAtIndex(
                rt,
                i,
                engineValueToJSIValue(
                    arr.at(i), Type::UNSTRUCTURED, rt, ctx, error_out));
          }
          return facebook::jsi::Value(rt, jsArray);
        }
        case Unstructured::Type::FLOAT:
          return engineValueToJSIValue(
              Value(u.asFloat()), Type::FLOAT, rt, ctx, error_out);
        case Unstructured::Type::INTEGER:
          return engineValueToJSIValue(
              Value(u.asInteger()), Type::INTEGER, rt, ctx, error_out);
        case Unstructured::Type::BOOLEAN:
          return engineValueToJSIValue(
              Value(u.asBool()), Type::BOOLEAN, rt, ctx, error_out);
        case Unstructured::Type::ID:
          return engineValueToJSIValue(
              Value(Integer(u.asId())), Type::INTEGER, rt, ctx, error_out);
        case Unstructured::Type::STRING:
          return engineValueToJSIValue(
              Value(u.asString()), Type::STRING, rt, ctx, error_out);
        case Unstructured::Type::RESOURCE_REFERENCE: {
          const auto& resource = u.asResource();
          if (resource.type == Type::IMAGE) {
            return engineImageToJSIValue(resource.identifier, rt, ctx);
          } else {
            return facebook::jsi::Value(); // Not a supported resource type
          }
        }
      }
    }
    case Type::IMAGE: {
      const ID imageID = value;
      return engineImageToJSIValue(imageID, rt, ctx);
    }
    case Type::RAW_DATA: {
      RawData data = RawData(value);
      auto rawBuff = std::make_shared<RawBuffer>(
          folly::IOBuf::copyBuffer(data.getData(), data.getLength()));
      facebook::jsi::ArrayBuffer jsRawData(rt, std::move(rawBuff));
      return facebook::jsi::Value(rt, jsRawData);
    }
    default:
      error_out =
          "WARNING: Reading from this type of port is not yet implemented.";
      return facebook::jsi::Value(); // returning undefined.
  }
}

#pragma endregion
} // namespace diamond::js
