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

#include "jsi_patch.h"

#include <diamond/DEReport/DEReport.h>

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::js {
#pragma mark - JSIPatch

static std::optional<diamond::engine::TypeInfo> _optionalTypeInfoFromJSI(
    const facebook::jsi::Value& typeInfoVal,
    facebook::jsi::Runtime& rt) {
  if (typeInfoVal.isUndefined() || typeInfoVal.isNull() ||
      !typeInfoVal.isObject()) {
    return std::nullopt;
  }

  auto typeInfoObj = typeInfoVal.getObject(rt);
  if (!typeInfoObj.isArray(rt)) {
    return std::nullopt;
  }

  auto typeInfoArr = typeInfoObj.getArray(rt);
  if (typeInfoArr.length(rt) < 2) {
    return std::nullopt;
  }

  auto typeVal = typeInfoArr.getValueAtIndex(rt, 0);
  auto subtypeVal = typeInfoArr.getValueAtIndex(rt, 1);
  if (!typeVal.isNumber() || !subtypeVal.isNumber()) {
    return std::nullopt;
  }

  return diamond::engine::TypeInfo{
      static_cast<diamond::engine::Type>(typeVal.asNumber()),
      static_cast<diamond::engine::Subtype>(subtypeVal.asNumber())};
}

static std::vector<diamond::engine::TypeInfo> _typeInfoArrayFromJSI(
    const facebook::jsi::Value& typeInfosVal,
    facebook::jsi::Runtime& rt) {
  if (typeInfosVal.isUndefined() || typeInfosVal.isNull() ||
      !typeInfosVal.isObject()) {
    return {};
  }

  auto typeInfosObj = typeInfosVal.getObject(rt);
  if (!typeInfosObj.isArray(rt)) {
    return {};
  }

  auto typeInfosArr = typeInfosObj.getArray(rt);
  std::vector<diamond::engine::TypeInfo> result;
  result.reserve(typeInfosArr.length(rt));
  for (size_t i = 0; i < typeInfosArr.length(rt); ++i) {
    auto typeInfo =
        _optionalTypeInfoFromJSI(typeInfosArr.getValueAtIndex(rt, i), rt);
    if (typeInfo.has_value()) {
      result.emplace_back(typeInfo.value());
    }
  }
  return result;
}

static std::vector<std::string> _stringArrayFromJSI(
    const facebook::jsi::Value& stringsVal,
    facebook::jsi::Runtime& rt) {
  if (stringsVal.isUndefined() || stringsVal.isNull() ||
      !stringsVal.isObject()) {
    return {};
  }

  auto stringsObj = stringsVal.getObject(rt);
  if (!stringsObj.isArray(rt)) {
    return {};
  }

  auto stringsArr = stringsObj.getArray(rt);
  std::vector<std::string> result;
  result.reserve(stringsArr.length(rt));
  for (size_t i = 0; i < stringsArr.length(rt); ++i) {
    auto stringVal = stringsArr.getValueAtIndex(rt, i);
    if (stringVal.isString()) {
      result.emplace_back(stringVal.getString(rt).utf8(rt));
    }
  }
  return result;
}

static std::vector<JSIPort> _processPortArray(
    const facebook::jsi::Value& arrayVal,
    facebook::jsi::Runtime& rt) {
  if (!arrayVal.isObject()) {
    DEReportWarning("Ports are empty, this is valid but weird, please check.");
    return {};
  }
  auto portsObj = arrayVal.getObject(rt);
  if (!portsObj.isArray(rt)) {
    DEReportMustFix("ports from JS Patch is not an array");
    return {};
  }

  auto portsArray = portsObj.getArray(rt);
  const size_t length = portsArray.length(rt);
  std::vector<JSIPort> result;
  result.reserve(length);
  for (size_t i = 0; i < length; i++) {
    auto portVal = portsArray.getValueAtIndex(rt, i);
    if (portVal.isObject()) {
      result.emplace_back(portVal.getObject(rt), rt);
    } else {
      DEReportMustFix("Port from JS Patch is not an object");
    }
  }

  return result;
}

JSIPatch::JSIPatch(
    const DIdentifier identifier,
    const facebook::jsi::Object& obj,
    facebook::jsi::Runtime& rt)
    : identifier_(identifier),
      inputs_(_processPortArray(obj.getProperty(rt, "_inputs"), rt)),
      outputs_(_processPortArray(obj.getProperty(rt, "_outputs"), rt)),
      supportedVariants_(
          _typeInfoArrayFromJSI(obj.getProperty(rt, "_supportedVariants"), rt)),
      selectedVariant_(_optionalTypeInfoFromJSI(
          obj.getProperty(rt, "_resolvedVariantType"),
          rt)),
      warnings_(_stringArrayFromJSI(obj.getProperty(rt, "_warnings"), rt)) {
  auto hasTypeVarianceVal = obj.getProperty(rt, "_hasTypeVariance");
  if (hasTypeVarianceVal.isBool()) {
    hasTypeVariance_ = hasTypeVarianceVal.asBool();
  }

  auto loopAwareVal = obj.getProperty(rt, "loopAware");
  if (loopAwareVal.isBool()) {
    loopAware_ = loopAwareVal.asBool();
  } else {
    loopAware_ = false;
  }

  bool customEvaluateFn = false;
  auto needsEvaluateVal = obj.getProperty(rt, "needsEvaluate");
  if (needsEvaluateVal.isObject()) {
    auto needsEvaluateObj = needsEvaluateVal.getObject(rt);
    customEvaluateFn = needsEvaluateObj.isFunction(rt);
  }

  bool needsToEvaluate = false;
  auto alwaysNeedsToEvaluateVal = obj.getProperty(rt, "alwaysNeedsToEvaluate");
  if (alwaysNeedsToEvaluateVal.isBool()) {
    needsToEvaluate = alwaysNeedsToEvaluateVal.asBool();
  }

  alwaysNeedsToEvaluate_ = needsToEvaluate || customEvaluateFn;
}

bool JSIPatch::arePortsEqual(const JSIPatch& a, const JSIPatch& b) {
  return a.inputs_ == b.inputs_ && a.outputs_ == b.outputs_;
}

const std::vector<JSIPort>& JSIPatch::inputs() const {
  return inputs_;
}

const std::vector<JSIPort>& JSIPatch::outputs() const {
  return outputs_;
}

const std::vector<engine::TypeInfo>& JSIPatch::supportedVariants() const {
  return supportedVariants_;
}

const std::optional<engine::TypeInfo>& JSIPatch::selectedVariant() const {
  return selectedVariant_;
}

const std::vector<std::string>& JSIPatch::warnings() const {
  return warnings_;
}

bool JSIPatch::hasTypeVariance() const {
  return hasTypeVariance_;
}

bool JSIPatch::loopAware() const {
  return loopAware_;
}

bool JSIPatch::alwaysNeedsToEvaluate() const {
  return alwaysNeedsToEvaluate_;
}
} // namespace diamond::js
