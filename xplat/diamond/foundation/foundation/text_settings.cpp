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

#include "text_settings.h"

#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/utils/math.h>

using namespace diamond::math;

static const double kTextSettingsTolerance = 0.001;

namespace diamond::engine {
bool TextSettings::operator==(const TextSettings& other) const {
  return (
      (text == other.text) && (fontName == other.fontName) &&
      (fontDescriptor == other.fontDescriptor) &&
      (FloatsEqualWithTolerance(
          fontSize, other.fontSize, kTextSettingsTolerance)) &&
      (FloatsEqualWithTolerance(
          characterSpacing, other.characterSpacing, kTextSettingsTolerance)) &&
      (FloatsEqualWithTolerance(
          lineHeight, other.lineHeight, kTextSettingsTolerance)) &&
      (FloatsEqualWithTolerance(
          paragraphSpacing, other.paragraphSpacing, kTextSettingsTolerance)) &&
      (alignment == other.alignment) &&
      (verticalAlignment == other.verticalAlignment) &&
      (decoratorStyle == other.decoratorStyle) &&
      (textTransform == other.textTransform) && (link == other.link) &&
      (attributes == other.attributes) && (truncation == other.truncation) &&
      (layoutCapHeightBaseline == other.layoutCapHeightBaseline));
}

bool TextSettings::operator!=(const TextSettings& other) const {
  return !(*this == other);
}

void TextSettings::print() const {
  printf(
      "text: %s\n\
       fontName: %s\n\
       fontSize: %f\n\
       characterSpacing: %f\n\
       lineHeight: %f\n\
       paragraphSpacing: %f\n",
      text.c_str(),
      fontName.c_str(),
      fontSize,
      characterSpacing,
      lineHeight,
      paragraphSpacing);
  printf(
      "alignment: %hhd\n\
       verticalAlignment: %hhd\n\
       decoratorStyle: %hhu\n\
       textTransform: %hhu\n\
       truncation: %hhu\n",
      to_underlying(alignment),
      to_underlying(verticalAlignment),
      to_underlying(decoratorStyle),
      to_underlying(textTransform),
      to_underlying(truncation));
  printf("link: %s\n", link.c_str());
  printf("fontDescriptor: %s\n", fontDescriptor.asDebugString().c_str());

  attributes.print();
}
} // namespace diamond::engine
