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

#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
class ShapeRoundRect final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    ORIGIN = 1,
    SIZE,
    RADIUS,
    SHAPE = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ShapeCircle final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    CENTER = 1,
    RADIUS,
    SHAPE = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ShapeEllipse final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Center = 1,
    Size,
    Shape = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ShapeTriangle final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    FirstPoint = 1,
    SecondPoint,
    ThirdPoint,
    Shape = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};

class ShapeUnion final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    // Takes any number of input patches and does a Union of them
    Union = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
