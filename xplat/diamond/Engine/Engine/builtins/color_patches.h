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

#include "prototype.h"

namespace diamond::engine {
class ColorFromRGB final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    R = 1,
    G = 2,
    B = 3,
    A = 4,
    COLOR = 11,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ColorToRGB final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    COLOR = 1,
    R = 11,
    G = 12,
    B = 13,
    A = 14,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ColorFromHSL final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    H = 1,
    S = 2,
    L = 3,
    A = 4,
    COLOR = 1,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ColorToHSL final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    COLOR = 1,
    H = 11,
    S = 12,
    L = 13,
    A = 14,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ColorFromHex final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    HEX = 1,
    COLOR = 11,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ColorToHex final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    COLOR = 1,
    HEX = 11,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
