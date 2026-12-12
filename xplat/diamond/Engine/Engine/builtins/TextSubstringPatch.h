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
 * @name Substring
 * @abstract Produces substring from a given input text using provided position
 * and length.
 * @input Text: Source string to be transformed.
 * @input Position: Offset to begin resulting substring at.
 * @input Length: Length of the substring.
 * @output Substring : Substring of the given text using given position and
 * length.
 * @usage Use this patch to create a substring of a given string.
 * @discussion If `Position` exceeds total length of `Text`, empty string is
 * returned. If `Position` + `Length` exceeds total length of the string, we
 * return all substring starting from given `Position`. Otherwise and exact
 * substring is returned.
 */

class TextSubstringPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    TEXT = 10,
    POSITION = 11,
    LENGTH = 12,

    SUBSTRING = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;
};
} // namespace diamond::engine
