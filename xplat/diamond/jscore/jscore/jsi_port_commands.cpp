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

#include "jsi_port_commands.h"

#include <limits>
#include <string>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/foundation/log_generated.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/value.h>
#include <hermes/hermes.h>

#include "jsi_engine_interop.h"

namespace diamond::js {
facebook::jsi::Value isPortDirty(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const engine::LoopIndex loopIndex,
    facebook::jsi::Runtime& rt) {
  std::string err;
  return engineValueToJSIValue(
      engine::Value(ctx->isDirtyAtLoopIndex(tag, loopIndex)),
      engine::Type::BOOLEAN,
      rt,
      ctx,
      err);
}

facebook::jsi::Value getValueFromPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const engine::LoopIndex loopIndex,
    facebook::jsi::Runtime& rt) {
  if (!ctx->inputExistsWithTag(tag)) {
    ctx->consoleLog(
        "Attempt to read from a port that does not exist.",
        diamond::engine::LogType::WARNING);
    return facebook::jsi::Value();
  }

  const engine::Loop& loop = ctx->readLoop(tag);
  const engine::Value& v = valueAtLoopIndex(loop, loopIndex);
  std::string error;
  auto result =
      engineValueToJSIValue(v, ctx->inputTypeInfo(tag).type, rt, ctx, error);
  if (!error.empty()) {
    ctx->consoleLog(error, diamond::engine::LogType::ERROR);
  }
  return result;
}

facebook::jsi::Value getLoopFromPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    facebook::jsi::Runtime& rt) {
  if (!ctx->inputExistsWithTag(tag)) {
    ctx->consoleLog(
        "Attempt to read from a port that does not exist.",
        diamond::engine::LogType::WARNING);
    return facebook::jsi::Value();
  }

  const engine::Loop& loop = ctx->readLoop(tag);
  const engine::TypeInfo& typeInfo = ctx->inputTypeInfo(tag);
  std::string error;

  facebook::jsi::Array jsArray(rt, loop.size());

  for (engine::LoopIndex loopIndex = 0; loopIndex < loop.size(); ++loopIndex) {
    jsArray.setValueAtIndex(
        rt,
        loopIndex,
        engineValueToJSIValue(
            loop.at(loopIndex), typeInfo.type, rt, ctx, error));
    if (!error.empty()) {
      ctx->consoleLog(error, diamond::engine::LogType::ERROR);
      return facebook::jsi::Value();
    }
  }

  return facebook::jsi::Value(rt, jsArray);
}

void setValueForPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const facebook::jsi::Value& value,
    const engine::LoopIndex loopIndex,
    const engine::LoopCount loopCount,
    folly::F14FastMap<engine::PortTag, engine::Loop>& pendingOutputLoops,
    facebook::jsi::Runtime& rt) {
  if (!ctx->outputExistsWithTag(tag)) {
    ctx->consoleLog(
        "Attempt to write to a port that does not exist.",
        diamond::engine::LogType::WARNING);
    return;
  }

  std::string error;
  auto v = jsiValueToEngineValue(
      value, rt, ctx->outputTypeInfo(tag).type, ctx, error);
  if (!error.empty()) {
    ctx->consoleLog(error, diamond::engine::LogType::ERROR);
    return;
  }

  storePendingOutputValue(
      ctx, tag, std::move(v), loopIndex, loopCount, pendingOutputLoops);
}

void setLoopForPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const facebook::jsi::Value& values,
    facebook::jsi::Runtime& rt) {
  if (!ctx->outputExistsWithTag(tag)) {
    ctx->consoleLog(
        "Attempt to write to a port that does not exist.",
        diamond::engine::LogType::WARNING);
    return;
  }

  if (!values.isObject()) {
    ctx->consoleLog(
        "Attempt to set an output's values property incorrectly. The values property must be set to an array. Ignoring.",
        diamond::engine::LogType::WARNING);
    return;
  }

  auto valuesObj = values.asObject(rt);
  if (!valuesObj.isArray(rt)) {
    ctx->consoleLog(
        "Attempt to set an output's values property incorrectly. The values property must be set to an array. Ignoring.",
        diamond::engine::LogType::WARNING);
    return;
  }

  auto valuesArr = valuesObj.getArray(rt);
  std::string error;
  const size_t length = valuesArr.length(rt);
  engine::Loop loop;
  loop.reserve(length);
  const engine::TypeInfo& typeInfo = ctx->outputTypeInfo(tag);

  for (size_t i = 0; i < length; i++) {
    auto v = jsiValueToEngineValue(
        valuesArr.getValueAtIndex(rt, i), rt, typeInfo.type, ctx, error);
    if (!error.empty()) {
      ctx->consoleLog(error, diamond::engine::LogType::ERROR);
      return;
    }
    loop.emplace_back(std::move(v));
  }

  ctx->writeLoop(tag, std::move(loop));
}

void pulsePort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const engine::LoopIndex loopIndex,
    const engine::LoopCount loopCount,
    folly::F14FastMap<engine::PortTag, engine::Loop>& pendingOutputLoops,
    std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags) {
  if (!ctx->outputExistsWithTag(tag)) {
    ctx->consoleLog(
        "Attempt to pulse a port that does not exist.",
        diamond::engine::LogType::WARNING);
    return;
  }
  const engine::TypeInfo& typeInfo = ctx->outputTypeInfo(tag);
  if (typeInfo.type != engine::Type::BOOLEAN ||
      typeInfo.subtype != engine::to_underlying(engine::SubtypeBool::Pulse)) {
    ctx->consoleLog(
        "Attempt to pulse a port that is not pulse-type.",
        diamond::engine::LogType::WARNING);
    return;
  }
  engine::Value value = true;

  // If this port was true last frame, then force dirty on this frame to pulse.
  const auto& lastLoop = ctx->readOutputLoop(tag);
  if (loopIndex < lastLoop.size() &&
      static_cast<bool>(lastLoop.at(loopIndex))) {
    value.setForcedDirtyOnFrameNumber(ctx->frameNumber());
  }
  pulseEndTags->emplace(std::make_pair(tag, loopIndex));
  storePendingOutputValue(
      ctx, tag, std::move(value), loopIndex, loopCount, pendingOutputLoops);
}

void storePendingOutputValue(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    engine::Value value,
    const engine::LoopIndex loopIndex,
    const engine::LoopCount loopCount,
    folly::F14FastMap<engine::PortTag, engine::Loop>& pendingOutputLoops) {
  if (auto it = pendingOutputLoops.find(tag); it != pendingOutputLoops.end()) {
    // We already have an output loop, so something else already triggered the
    // loop to be changed, so we can just move our value into place.
    it->second[loopIndex] = std::move(value);
  } else {
    // We do not have an output loop, so check if this write would change the
    // loop or require us to write an updated loop.
    const engine::Loop& currentLoop = ctx->readOutputLoop(tag);
    if (loopCount != currentLoop.size()) {
      // Existing loop count is different than what this will be, so resize and
      // store it with the value for this loop index changed (no need to do
      // equality check since we are updating the loop either way).
      engine::Loop updatedLoop = currentLoop;
      updatedLoop.resize(loopCount);
      updatedLoop[loopIndex] = std::move(value);
      pendingOutputLoops[tag] = std::move(updatedLoop);
    } else if (value != currentLoop.at(loopIndex)) {
      // Same size loop, but this value is different, so we will have to update
      // this value in the current loop without resizing it and then store it.
      engine::Loop updatedLoop = currentLoop;
      updatedLoop[loopIndex] = std::move(value);
      pendingOutputLoops[tag] = std::move(updatedLoop);
    }
  }
}

PortCommand portCommandFromJSValue(const facebook::jsi::Value& val) {
  if (!val.isNumber()) {
    return PortCommand::UNDEFINED;
  }

  auto portCmd = static_cast<PortCommand>(val.asNumber());
  if (portCmd > PortCommand::MAX) {
    return PortCommand::UNDEFINED;
  }

  return portCmd;
}

engine::PortTag portTagFromJSValue(const facebook::jsi::Value& val) {
  if (!val.isNumber()) {
    // If we don't have a port, default to the max value, so that port cannot be
    // found and throw an error to JS.
    return std::numeric_limits<engine::PortTag>::max();
  }

  return static_cast<engine::PortTag>(val.asNumber());
}
} // namespace diamond::js
