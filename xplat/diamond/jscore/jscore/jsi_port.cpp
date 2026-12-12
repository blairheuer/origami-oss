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

#include "jsi_port.h"

#include <diamond/DEReport/DEReport.h>

#include "jsi_engine_interop.h"

using namespace facebook::jsi;

namespace diamond::js {

static diamond::engine::TypeInfo _typeInfoFromJSI(
    const facebook::jsi::Value& typeInfoVal,
    facebook::jsi::Runtime& rt) {
  if (!typeInfoVal.isObject()) {
    DEReportWarning("TypeInfo property from JS Patch must be an object");
    return {};
  }
  auto typeInfoObj = typeInfoVal.getObject(rt);
  if (!typeInfoObj.isArray(rt)) {
    DEReportMustFix("TypeInfo property from JS Patch needs to be an array");
    return {};
  }

  auto typeInfoArr = typeInfoObj.getArray(rt);
  const size_t length = typeInfoArr.length(rt);

  if (length < 2) {
    DEReportMustFix(
        "TypeInfo property from JS Patch needs a two component array");
    return {};
  }

  auto typeVal = typeInfoArr.getValueAtIndex(rt, 0);
  auto subtypeVal = typeInfoArr.getValueAtIndex(rt, 1);

  if (typeVal.isNumber() && subtypeVal.isNumber()) {
    return diamond::engine::TypeInfo{
        static_cast<diamond::engine::Type>(typeVal.asNumber()),
        static_cast<diamond::engine::Subtype>(subtypeVal.asNumber())};
  }

  DEReportMustFix("TypeInfo property from JS Patch has invalid type");
  return {};
}

static std::vector<std::string> _enumOptionsFromJSI(
    const facebook::jsi::Value& enumOptionsVal,
    facebook::jsi::Runtime& rt) {
  if (enumOptionsVal.isUndefined()) {
    return {};
  }

  if (!enumOptionsVal.isObject()) {
    DEReportWarning("enumOptions property from JS Patch must be an object");
    return {};
  }
  auto enumOptionsObj = enumOptionsVal.getObject(rt);
  if (!enumOptionsObj.isArray(rt)) {
    DEReportMustFix("enumOptions property from JS Patch needs to be an array");
    return {};
  }

  auto enumOptionsObjArr = enumOptionsObj.getArray(rt);
  const size_t length = enumOptionsObjArr.length(rt);
  std::vector<std::string> enumOptions;
  enumOptions.reserve(length);
  for (size_t i = 0; i < length; i++) {
    auto enumVal = enumOptionsObjArr.getValueAtIndex(rt, i);
    if (enumVal.isString()) {
      enumOptions.emplace_back(enumVal.getString(rt).utf8(rt));
    } else {
      DEReportMustFix("Enum Option from JS Port is not a string");
    }
  }

  return enumOptions;
}

JSIPort::JSIPort(const facebook::jsi::Object& obj, facebook::jsi::Runtime& rt) {
  auto nameVal = obj.getProperty(rt, "name");
  if (nameVal.isString()) {
    name_ = nameVal.getString(rt).utf8(rt);
  }

  auto tagVal = obj.getProperty(rt, "tag");
  if (tagVal.isNumber()) {
    tag_ = static_cast<engine::PortTag>(tagVal.asNumber());
  } else {
    DEReportWarning("All ports created by JS must have a Tag");
    // In case we don't have a tag we just set the default one JS code uses:
    tag_ = 1000;
  }

  auto isVariantVal = obj.getProperty(rt, "__isVariant");
  if (isVariantVal.isBool()) {
    isVariant_ = isVariantVal.asBool();
  }

  typeInfo_ = _typeInfoFromJSI(obj.getProperty(rt, "typeInfo"), rt);

  std::string err;
  defaultValue_ = jsiValueToEngineValue(
      obj.getProperty(rt, "defaultValue"), rt, typeInfo_.type, nullptr, err);

  if (!err.empty()) {
    DEReportWarning(
        "defaultValue property from JS has some errors %s", err.c_str());
  }

  if (typeInfo_.type == engine::Type::INTEGER &&
      typeInfo_.subtype ==
          static_cast<engine::Subtype>(engine::SubtypeInteger::Enum)) {
    enumOptions_ = _enumOptionsFromJSI(obj.getProperty(rt, "enumOptions"), rt);
  }
}

const std::string& JSIPort::name() const {
  return name_;
}

engine::PortTag JSIPort::tag() const {
  return tag_;
}

bool JSIPort::isVariant() const {
  return isVariant_;
}

const engine::TypeInfo& JSIPort::typeInfo() const {
  return typeInfo_;
}

const engine::Value& JSIPort::defaultValue() const {
  return defaultValue_;
}

const std::vector<std::string>& JSIPort::enumOptions() const {
  return enumOptions_;
}

bool JSIPort::operator==(const JSIPort& other) const {
  return name_ == other.name_ && tag_ == other.tag_ &&
      isVariant_ == other.isVariant_ && typeInfo_ == other.typeInfo_ &&
      enumOptions_ == other.enumOptions_ &&
      defaultValue_ == other.defaultValue_;
}

} // namespace diamond::js
