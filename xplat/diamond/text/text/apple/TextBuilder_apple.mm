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

#include <CoreGraphics/CoreGraphics.h>
#include <EngineTypeAdapter/objc_interop.h>
#include <diamond/text/DTTextBuilder.h>
#include <diamond/text/TextBuilder.h>

namespace diamond::text {
using namespace diamond::engine;

struct TextBuilder::textBuilderImpl final {
  DTTextBuilder* textBuilder = nil;
};

TextBuilder::~TextBuilder() = default;

diamond::engine::Float TextBuilder::maxAutoSize() {
  return CGFLOAT_MAX;
}

TextBuilder::TextBuilder() : pImpl_(std::make_unique<textBuilderImpl>()) {
  pImpl_->textBuilder = [DTTextBuilder new];
}

void TextBuilder::setText(const std::string& text) {
  [pImpl_->textBuilder setText:text];
}

void TextBuilder::setFontName(const std::string& fontName) {
  [pImpl_->textBuilder setFontName:toNSString(fontName)];
}

void TextBuilder::setFontSize(Float size) {
  [pImpl_->textBuilder setFontSize:static_cast<Float>(size)];
}

void TextBuilder::setCharacterSpacing(Float size) {
  [pImpl_->textBuilder setCharacterSpacing:static_cast<Float>(size)];
}

void TextBuilder::setLineHeight(Float size) {
  [pImpl_->textBuilder setLineHeight:static_cast<Float>(size)];
}

void TextBuilder::setParagraphSpacing(Float spacing) {
  [pImpl_->textBuilder setParagraphSpacing:static_cast<Float>(spacing)];
}

void TextBuilder::applyTextSettings(const TextSettings& textSettings) {
  [pImpl_->textBuilder applyTextSettings:textSettings];
}

TextMeasurement TextBuilder::measureFromCapHeightToBaselineWithSize(
    const FloatVec2& size) {
  DTTextMeasurement measurement = [pImpl_->textBuilder
      measureFromCapHeightToBaselineWithSize:toCGSize(size)];

  return {
      measurement.width,
      measurement.height,
      measurement.paddingNeededAboveCapHeight,
      measurement.paddingNeededBelowBaseline,
  };
}

diamond::engine::Rectangle TextBuilder::boundingRectWithSize(
    const FloatVec2& size) {
  return fromCGRect([pImpl_->textBuilder boundingRectWithSize:toCGSize(size)]);
}
} // namespace diamond::text
