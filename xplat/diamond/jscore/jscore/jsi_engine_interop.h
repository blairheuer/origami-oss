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
#include <string>

#include <diamond/foundation/IScriptingPatchEval.h>
#include <diamond/foundation/types.h>

#pragma mark - Forward declarations

namespace diamond::engine {
struct Value;
struct Unstructured;
} // namespace diamond::engine

namespace facebook::jsi {
class Object;
class Runtime;
class Value;
} // namespace facebook::jsi

namespace diamond::js {
/// Converts a Hermes JS Value into an Origami Unstructured object.
engine::Unstructured jsiValueToUnstructured(
    const facebook::jsi::Value& value,
    facebook::jsi::Runtime& rt);

/// Converts a Hermes JS Value into an Origami Value.
/// Note: Type is mostly ignored except when is an Unstructured. For everything
/// else we take the actual JS Value type as the base for the conversion.
engine::Value jsiValueToEngineValue(
    const facebook::jsi::Value& value,
    facebook::jsi::Runtime& rt,
    const engine::Type t,
    engine::IScriptingPatchEval* const ctx,
    std::string& error_out);

/// Convert an Origami Value into a Hermes JS Value.
facebook::jsi::Value engineValueToJSIValue(
    const engine::Value& value,
    const engine::Type t,
    facebook::jsi::Runtime& rt,
    engine::IScriptingPatchEval* const ctx,
    std::string& error_out);

/// We want to be "lenient" with the type of object properties that can come
/// from JS that we convert to Vec data types in Origami We allow several
/// property names such as the classic x,y,z,w but also others like r,g,b,a
std::vector<engine::Float> vecFromObj(
    const facebook::jsi::Object& obj,
    facebook::jsi::Runtime& rt);
} // namespace diamond::js
