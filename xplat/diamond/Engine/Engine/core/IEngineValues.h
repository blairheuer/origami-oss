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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
/// Interface for the engine to handle values.
class IEngineValues {
 public:
  /// Sets the values in the engine.
  virtual void setValues(const DValueMap& values) = 0;

  /// Adds values to the engine.
  virtual void addValues(const DValueMap& values) = 0;

  /// Replaces all instances of oldValue with newValue.
  virtual void replaceValue(const Value& oldValue, const Value& newValue) = 0;

  /// Clears the value set on the given portID.
  virtual void clearValue(const PortID portID) = 0;

  virtual ~IEngineValues() {}
};
} // namespace diamond::engine
