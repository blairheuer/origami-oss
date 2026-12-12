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
/**
 * @name Arctangent
 * @abstract Calculate the arctangent of Yx and Y
 * @input X: X value
 * @input X: Y value
 * @output Angle: Angle about the X axis formed by the line from 0,0 to X,Y, in
 * Degrees.
 * @usage Use this patch to turn an x and y coordinate or difference into an
 * angle in degrees. Say, when rotating a photo, you want to use the two touch
 * positions to figure out the new angle.
 * @discussion More discussion of the math concept here:
 * http://en.wikipedia.org/wiki/Atan2
 */

class ArctangentPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    X = 11,
    Y = 12,
    Angle = 101,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class SinePatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Angle = 11,
    Sine = 101,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};

class CosinePatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Angle = 11,
    Cosine = 101,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
