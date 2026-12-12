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

#import "HostTypes.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEResourceInfo+Utils.h>

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::editor::scripting {
static std::string _stringFromDEResourceType(const DEResourceType type)
{
  switch (type) {
    case DEResourceTypeImage:
      return "image";
    case DEResourceTypeVideo:
      return "video";
    case DEResourceTypeSound:
      return "sound";
    case DEResourceTypeDataFile:
      return "json";
    case DEResourceTypeScript:
      return "script";
    case DEResourceTypeKeyframes:
      return "keyframes";
    case DEResourceTypeLottieAnimation:
      return "lottie";
    case DEResourceTypeModel3D:
      return "3D";
    case DEResourceTypeSparkEffect:
    case DEResourceTypeUnknown:
    default:
      return "unknown";
  }
}

#pragma mark - Resource

DEProspectiveResource *_Nullable Resource::asProspectiveResource() const
{
  return prospectiveResource_;
}

DEValue *Resource::asValue() const
{
  DEIdentifier opaque = DEIdentifierInvalid;
  DEResourceType type = DEResourceTypeUnknown;
  if (resourceInfo_) {
    type = resourceInfo_.type;
    opaque = resourceInfo_.opaque;
  } else if (prospectiveResource_) {
    type = prospectiveResource_.type;
    opaque = prospectiveResource_.opaque;
  }

  switch (type) {
    case DEResourceTypeImage:
      return [DEValue valueWithImage:opaque];
    case DEResourceTypeVideo:
      return [DEValue valueWithVideo:opaque];
    case DEResourceTypeSound:
      return [DEValue valueWithSound:opaque];
    case DEResourceTypeDataFile:
      return [DEValue valueWithDataFileForOpaque:opaque];
    case DEResourceTypeScript:
      return [DEValue valueWithScriptForOpaque:opaque];
    case DEResourceTypeKeyframes:
      return [DEValue valueWithKeyframes:opaque];
    case DEResourceTypeLottieAnimation:
      return [DEValue valueWithLottieAnimation:opaque];
    case DEResourceTypeModel3D:
      return [DEValue valueWith3DModel:opaque];
    case DEResourceTypeSparkEffect:
      return nil;
    case DEResourceTypeUnknown:
      return [DEValue valueWithDataFileForOpaque:opaque];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEResourceType, type);
  }
}

DEIdentifier Resource::opaque() const
{
  if (auto res = asProspectiveResource()) {
    return res.opaque;
  }
  return resourceInfo_.opaque;
}

NSURL *_Nullable Resource::getURL() const
{
  if (auto res = asProspectiveResource()) {
    return res.URL;
  }
  return resourceInfo_.urlsForType[@(DEResourceInfoURLTypeFile)];
}

void Resource::promoteToUploadedResource(DEResourceInfo *resource)
{
  if (resource == nil || resourceInfo_ != nil) {
    return;
  }
  resourceInfo_ = resource;
  prospectiveResource_ = nil;
}

Value Resource::get(facebook::jsi::Runtime &rt, const facebook::jsi::PropNameID &propName)
{
  auto name = propName.utf8(rt);
  if (name == "name") {
    NSString *fileName = resourceInfo_.name ?: prospectiveResource_.URL.lastPathComponent;
    return fileName ? String::createFromUtf8(rt, diamond::fromNSString(fileName)) : Value::null();
  } else if (name == "type") {
    const DEResourceType type = resourceInfo_ ? resourceInfo_.type : prospectiveResource_.type;
    return String::createFromUtf8(rt, _stringFromDEResourceType(type));
  }

  return Value::undefined();
}

std::vector<PropNameID> Resource::getPropertyNames(Runtime &rt)
{
  return PropNameID::names(rt, "name", "type");
}

std::string Resource::jsClassName() const
{
  return "Resource";
}

#pragma mark - Vector

DEValue *Vector::asValue() const
{
  if (z_.has_value() && w_.has_value()) {
    return [DEValue valueWithFloatVec4:DEFloatVec4 {x_, y_, z_.value(), w_.value()}];
  } else if (z_.has_value()) {
    return [DEValue valueWithFloatVec3:DEFloatVec3 {x_, y_, z_.value()}];
  } else {
    return [DEValue valueWithFloatVec2:DEFloatVec2 {x_, y_}];
  }
}

Value Vector::get(Runtime &rt, const PropNameID &propName)
{
  auto name = propName.utf8(rt);
  if (name == "x") {
    return {x_};
  } else if (name == "y") {
    return {y_};
  } else if (name == "z") {
    if (z_.has_value()) {
      return {z_.value()};
    }
  } else if (name == "w") {
    if (w_.has_value()) {
      return {w_.value()};
    }
  }

  return Value::undefined();
}

std::vector<PropNameID> Vector::getPropertyNames(Runtime &rt)
{
  std::vector<PropNameID> props;
  props.emplace_back(PropNameID::forUtf8(rt, "x"));
  props.emplace_back(PropNameID::forUtf8(rt, "y"));
  if (z_.has_value()) {
    props.emplace_back(PropNameID::forUtf8(rt, "z"));
  }
  if (w_.has_value()) {
    props.emplace_back(PropNameID::forUtf8(rt, "w"));
  }
  return props;
}

std::string Vector::jsClassName() const
{
  return "Vector";
}

void Vector::installAsGlobalCtor(facebook::jsi::Runtime &runtime)
{
  Function ctor = Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "VectorFn"),
    4,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      std::shared_ptr<Vector> newHostObject;
      if (count < 2) {
        throw JSError(rt, "Vector needs at least 2 parameters");
      }
      bool allArgsAreNumber = true;
      for (size_t i = 0; i < count; i++) {
        allArgsAreNumber = allArgsAreNumber && args[i].isNumber();
      }
      if (!allArgsAreNumber) {
        throw JSError(rt, "Vector: All parameters must be numeric");
      }
      if (count == 2) {
        newHostObject = std::make_shared<Vector>(args[0].getNumber(), args[1].getNumber());
      } else if (count == 3) {
        newHostObject = std::make_shared<Vector>(args[0].getNumber(), args[1].getNumber(), args[2].getNumber());
      } else {
        newHostObject =
          std::make_shared<Vector>(args[0].getNumber(), args[1].getNumber(), args[2].getNumber(), args[3].getNumber());
      }

      return Object::createFromHostObject(rt, newHostObject);
    });

  Object proto = Object(runtime);
  ctor.setProperty(runtime, "prototype", proto);
  runtime.global().setProperty(runtime, "VectorFn", Value(runtime, ctor));
}

std::string Vector::wrapperConstructorCode()
{
  const std::string wrapper = R"(
      function Vector(...args) {
        val = VectorFn(...args);
        Object.setPrototypeOf(val, VectorFn.prototype);
        return val;
      }
      Vector.prototype = VectorFn.prototype;
    )";
  return wrapper;
}

#pragma mark - Size

DEValue *Size::asValue() const
{
  return [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2 {width_, height_}];
}

static Value _dimensionAsValue(Runtime &rt, const diamond::engine::Dimension dimension)
{
  switch (dimension.type) {
    case diamond::engine::DimensionType::FIXED:
      return {dimension.asScalar()};
    case diamond::engine::DimensionType::AUTO:
      return String::createFromUtf8(rt, "AUTO");
    case diamond::engine::DimensionType::GROW:
      return String::createFromUtf8(rt, "GROW");
    case diamond::engine::DimensionType::PERCENTAGE:
      return String::createFromUtf8(rt, std::to_string(dimension.asPercentageToOneHundred()) + "%");
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::DimensionType, dimension.type);
  }
}

Value Size::get(Runtime &rt, const PropNameID &propName)
{
  auto name = propName.utf8(rt);
  if (name == "width") {
    return _dimensionAsValue(rt, width_);
  } else if (name == "height") {
    return _dimensionAsValue(rt, height_);
  }

  return Value::undefined();
}

std::vector<PropNameID> Size::getPropertyNames(Runtime &rt)
{
  return PropNameID::names(rt, "width", "height");
}

std::string Size::jsClassName() const
{
  return "Size";
}

static diamond::engine::Dimension _valueToDimension(Runtime &rt, const Value &value)
{
  if (value.isString()) {
    const std::string str = value.asString(rt).utf8(rt);
    if (str == "AUTO") {
      return diamond::engine::DimensionMakeAuto();
    } else if (str == "GROW") {
      return diamond::engine::DimensionMakeGrow();
    } else {
      return diamond::engine::DimensionMake(str);
    }
  } else if (value.isNumber()) {
    return diamond::engine::DimensionMake(value.asNumber());
  }

  return {};
}

void Size::installAsGlobalCtor(facebook::jsi::Runtime &runtime)
{
  Function ctor =
    Function::createFromHostFunction(runtime,
                                     PropNameID::forAscii(runtime, "SizeFn"),
                                     4,
                                     [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
                                       std::shared_ptr<Size> newHostObject;
                                       if (count != 2) {
                                         throw JSError(rt, "Size needs 2 parameters");
                                       }

                                       const auto width = _valueToDimension(rt, args[0]);
                                       const auto height = _valueToDimension(rt, args[1]);

                                       newHostObject = std::make_shared<Size>(width, height);

                                       return Object::createFromHostObject(rt, newHostObject);
                                     });

  Object proto = Object(runtime);
  ctor.setProperty(runtime, "prototype", proto);
  runtime.global().setProperty(runtime, "SizeFn", Value(runtime, ctor));
}

std::string Size::wrapperConstructorCode()
{
  const std::string wrapper = R"(
    function Size(w,h) {
      val = SizeFn(w,h);
      Object.setPrototypeOf(val, SizeFn.prototype);
      return val;
    }
    Size.prototype = SizeFn.prototype;
    Size.AUTO = "AUTO";
    Size.GROW = "GROW";
  )";
  return wrapper;
}

#pragma mark - OrigamiType

DEValue *OrigamiType::asValue() const
{
  return value_;
}

Value OrigamiType::get(facebook::jsi::Runtime &rt, const facebook::jsi::PropNameID &propName)
{
  return Value::undefined();
}

std::vector<PropNameID> OrigamiType::getPropertyNames(Runtime &rt)
{
  return {};
}

std::string OrigamiType::jsClassName() const
{
  return "OrigamiType";
}
} // namespace diamond::editor::scripting
