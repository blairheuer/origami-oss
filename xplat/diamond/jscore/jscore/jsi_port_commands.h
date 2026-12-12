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
#include <set>
#include <string>
#include <utility>

#include <diamond/foundation/IScriptingPatchEval.h>
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>

#pragma mark - Forward declarations

namespace diamond::engine {
struct Value;
}

namespace facebook::jsi {
class Value;
class Runtime;
} // namespace facebook::jsi

namespace diamond::js {
// Must be kept in sync with the JS Core script on jsi_origami_defines
enum class PortCommand : uint8_t {
  GET = 0,
  GET_LOOP = 1,
  SET = 2,
  SET_LOOP = 3,
  IS_DIRTY = 4,
  PULSE = 5,
  UNDEFINED = 6,
  MIN = GET,
  MAX = UNDEFINED,
};

/// Returns whether the port is dirty.
facebook::jsi::Value isPortDirty(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const engine::LoopIndex loopIndex,
    facebook::jsi::Runtime& rt);

/// Retrieves the value from a Port with Tag.
facebook::jsi::Value getValueFromPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const engine::LoopIndex loopIndex,
    facebook::jsi::Runtime& rt);

/// Retrieves a looped value from a Port with Tag.
facebook::jsi::Value getLoopFromPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    facebook::jsi::Runtime& rt);

/// Sets a value for the given Port with Tag.
extern void setValueForPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const facebook::jsi::Value& value,
    const engine::LoopIndex loopIndex,
    const engine::LoopCount loopCount,
    folly::F14FastMap<engine::PortTag, engine::Loop>& pendingOutputLoops,
    facebook::jsi::Runtime& rt);

/// Sets a looped value for the given Port with Tag.
void setLoopForPort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const facebook::jsi::Value& values,
    facebook::jsi::Runtime& rt);

/// Pulses a Port with Tag.
void pulsePort(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    const engine::LoopIndex loopIndex,
    const engine::LoopCount loopCount,
    folly::F14FastMap<engine::PortTag, engine::Loop>& pendingOutputLoops,
    std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags);

/// Helper that allows setting underlying value for loop index.
void storePendingOutputValue(
    engine::IScriptingPatchEval* const ctx,
    const engine::PortTag tag,
    engine::Value value,
    const engine::LoopIndex loopIndex,
    const engine::LoopCount loopCount,
    folly::F14FastMap<engine::PortTag, engine::Loop>& pendingOutputLoops);

/// Get the port command from a value argument.
PortCommand portCommandFromJSValue(const facebook::jsi::Value& val);

/// Get the PortTag  from a value argument.
engine::PortTag portTagFromJSValue(const facebook::jsi::Value& val);
} // namespace diamond::js
