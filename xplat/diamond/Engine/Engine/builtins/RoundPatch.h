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
 * @name Round
 * @abstract Rounds its input value to an integer in three ways.
 * @input Input: Value to be rounded to an integer
 * @output Rounded: Value rounded towards nearest integer number N. In the
 * result of a tie, numbers further from 0.0 win: if the input is positive, N +
 * 0.5 will be rounded to N + 1; if the input is negative, N - 0.5 will be
 * rounded to N - 1.
 * @output Rounded Down : Value rounded down. If the input is positive, it will
 * be less positive. If the number is negative, it will make it more negative.
 * @output Rounded Up : Value rounded up. If the input is positive, it will be
 * less positive. If the number is negative, it will make it more negative.
 * @usage Use this patch to turn a continuous input like a scroll position into
 * a fixed value like a offset in number of pages.
 * @discussion More discussion of the math concept here:
 * http://en.wikipedia.org/wiki/Rounding and here:
 * http://en.wikipedia.org/wiki/Floor_and_ceiling_functions . Rounded Up is
 * equivalent to the ceil funciton, Rounded Down is floor.
 */

class RoundPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    INPUT = 10,
    PLACES = 11,

    ROUNDED = 100,
    FLOORED = 101,
    CEILED = 102,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
