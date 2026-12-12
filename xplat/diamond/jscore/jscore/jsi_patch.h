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

#include <optional>
#include <string>
#include <vector>

#include <diamond/core/didentifier.h>
#include <hermes/hermes.h>

#include "jsi_port.h"

namespace diamond::js {
class JSIRuntime;

/// Class that represents a patch that comes from Hermes Runtime.
class JSIPatch {
 public:
  JSIPatch(
      const DIdentifier identifier,
      const facebook::jsi::Object& obj,
      facebook::jsi::Runtime& rt);
  const std::vector<JSIPort>& inputs() const;
  const std::vector<JSIPort>& outputs() const;
  const std::vector<engine::TypeInfo>& supportedVariants() const;
  const std::optional<engine::TypeInfo>& selectedVariant() const;
  const std::vector<std::string>& warnings() const;
  bool hasTypeVariance() const;
  bool loopAware() const;
  bool alwaysNeedsToEvaluate() const;

  static bool arePortsEqual(const JSIPatch&, const JSIPatch&);

 private:
  const DIdentifier identifier_;
  const std::vector<JSIPort> inputs_;
  const std::vector<JSIPort> outputs_;
  std::vector<engine::TypeInfo> supportedVariants_;
  std::optional<engine::TypeInfo> selectedVariant_;
  std::vector<std::string> warnings_;
  bool hasTypeVariance_ = false;
  bool loopAware_;
  bool alwaysNeedsToEvaluate_;

  friend class JSIRuntime;
};
} // namespace diamond::js
