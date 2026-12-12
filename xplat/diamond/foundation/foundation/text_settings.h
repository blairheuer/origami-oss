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

#include <vector>

#include <diamond/foundation/text_attributes.h>

namespace diamond::engine {
struct TextSettings {
  std::string text = {};
  std::string fontName = {};
  // Optional variable-font descriptor for the whole-layer font: an Unstructured
  // Map {"name": …, <axisTag>: …}. Empty for static fonts. Carried alongside
  // `fontName` and applied by the renderer (DTTextBuilder).
  Unstructured fontDescriptor = {};
  double fontSize = 0.0;
  double characterSpacing = 0.0;
  double lineHeight = 0.0;
  double paragraphSpacing = 0.0;
  diamond::engine::TextAlignment alignment =
      diamond::engine::TextAlignment::LEFT;
  diamond::engine::VerticalAlignment verticalAlignment =
      diamond::engine::VerticalAlignment::TOP;
  diamond::engine::TextDecoratorStyle decoratorStyle =
      diamond::engine::TextDecoratorStyle::None;
  diamond::engine::TextTransformType textTransform =
      diamond::engine::TextTransformType::None;
  std::string link = {};
  diamond::engine::TextAttributes attributes = {};
  bool layoutCapHeightBaseline = false;
  diamond::engine::TextTruncation truncation =
      diamond::engine::TextTruncation::None;
  bool operator==(const TextSettings& other) const;
  bool operator!=(const TextSettings& other) const;

  // Convenience print function
  void print() const;
};
} // namespace diamond::engine
