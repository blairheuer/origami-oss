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

#include <diamond/foundation/text_settings.h>
#include <diamond/foundation/types.h>

namespace diamond::text {

struct TextMeasurement {
  diamond::engine::Float width = 0.0;
  diamond::engine::Float height = 0.0;
  diamond::engine::Float paddingNeededAboveCapHeight = 0.0;
  diamond::engine::Float paddingNeededBelowBaseline = 0.0;
};

class TextBuilder {
 public:
  TextBuilder();
  ~TextBuilder();

  static diamond::engine::Float maxAutoSize();
  void setText(const std::string& text);
  void setFontName(const std::string& fontName);
  void setFontSize(diamond::engine::Float size);
  void setCharacterSpacing(diamond::engine::Float size);
  void setLineHeight(diamond::engine::Float size);
  void setParagraphSpacing(diamond::engine::Float spacing);
  void applyTextSettings(const diamond::engine::TextSettings& textSettings);
  TextMeasurement measureFromCapHeightToBaselineWithSize(
      const diamond::engine::FloatVec2& size);
  diamond::engine::Rectangle boundingRectWithSize(
      const diamond::engine::FloatVec2& v);
  // Following pImpl technique to allow implementations to hide/customize
  // implemetation details. See:
  // https://en.cppreference.com/w/cpp/language/pimpl
 private:
  struct textBuilderImpl;
  std::unique_ptr<textBuilderImpl> pImpl_{nullptr};
};
} // namespace diamond::text
