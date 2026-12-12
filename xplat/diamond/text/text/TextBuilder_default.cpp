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

#if !__APPLE__

#include <diamond/text/TextBuilder.h>

namespace diamond::text {
using namespace diamond::engine;

struct TextBuilder::textBuilderImpl final {};

TextBuilder::TextBuilder() : pImpl_(std::make_unique<textBuilderImpl>()) {}

TextBuilder::~TextBuilder() = default;

__unused diamond::engine::Float TextBuilder::maxAutoSize() {
  return DBL_MAX;
}

void TextBuilder::setText(const std::string& text) {
  // TODO Need to implement this for other platform
}

void TextBuilder::setFontName(const std::string& fontName) {
  // TODO Need to implement this for other platform
}

void TextBuilder::setFontSize(Float size) {
  // TODO Need to implement this for other platform
}

void TextBuilder::setCharacterSpacing(Float size) {
  // TODO Need to implement this for other platform
}

void TextBuilder::setLineHeight(Float size) {
  // TODO Need to implement this for other platform
}

void TextBuilder::setParagraphSpacing(Float spacing) {
  // TODO Need to implement this for other platform
}

void TextBuilder::applyTextSettings(const TextSettings& textSettings) {
  // TODO need to implement this for other platform
}

TextMeasurement TextBuilder::measureFromCapHeightToBaselineWithSize(
    const FloatVec2& size) {
  // TODO need to implement this for other platform
  return TextMeasurement{};
}

diamond::engine::Rectangle TextBuilder::boundingRectWithSize(
    const FloatVec2& v) {
  return RectangleZero;
}
} // namespace diamond::text

#endif
