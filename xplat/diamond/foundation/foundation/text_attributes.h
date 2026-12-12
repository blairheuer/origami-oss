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

#include <mutex>
#include <vector>

#include <diamond/core/range.h>
#include <diamond/foundation/render_layer_enums_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>

namespace diamond::engine {
struct Value;

// A font port value is either a plain string (a static font's PostScript name)
// or a Map
// {"name": …, <axisTag>: …} (a variable font). These extract, respectively, the
// base font name and the variable-font descriptor (empty when the value isn't a
// Map) from either shape, so builtin patches can consume the unified font
// value.
std::string fontNameFromValue(const Value& value);
Unstructured fontDescriptorFromValue(const Value& value);

#pragma mark - Text Attribute

struct TextAttribute {
  Range range = {};
  std::string fontName = {};
  std::optional<Float> fontSize = std::nullopt;
  std::optional<FloatVec4> foregroundColorLegacy = std::nullopt; /* unused */
  std::optional<FloatVec4> backgroundColorLegacy = std::nullopt; /* unused */
  std::optional<FloatVec4> strokeColorLegacy = std::nullopt; /* unused */
  std::optional<Float> strokeWidth = std::nullopt;
  std::optional<Float> characterSpacing = std::nullopt;
  std::optional<Float> lineHeight = std::nullopt; /* unused */
  std::optional<Float> paragraphSpacing = std::nullopt;
  std::optional<diamond::engine::TextDecoratorStyle> decoratorStyle =
      std::nullopt;
  std::optional<diamond::engine::TextTransformType> textTransform =
      std::nullopt;
  std::string link = {}; /* unused */
  std::string textStyleIdentifier = {};
  std::string colorStyleIdentifier = {};
  std::optional<GradientColor> foregroundColor = std::nullopt;
  std::optional<GradientColor> backgroundColor = std::nullopt;
  std::optional<GradientColor> strokeColor = std::nullopt;
  // Optional variable-font descriptor (an Unstructured Map, e.g. {axes: {wght:
  // 700, ...}}) carried alongside `fontName`. Empty for non-variable fonts and
  // for files written before this field existed. Applied by the renderer
  // (DTTextBuilder); produced by the Variable Font Selector patch.
  Unstructured fontDescriptor = {};

  bool operator==(const TextAttribute& other) const;
  bool operator!=(const TextAttribute& other) const;

  Unstructured asUnstructured() const;

  void print() const;
  bool hasAttributesSet() const;
};

// Utility method to verify if two text attributes are equal without taking the
// range into account.
bool isAttributeEqual(const TextAttribute& att1, const TextAttribute& att2);

/// Combines the two attributes. But precedence is important.
/// mainAttribute would only take secondaryAttribute properties when they are
/// "empty" (nullopt) And this only applies to style properties, meaning that
/// Range of mainAttribute would always be preserved.
TextAttribute mergeAttributeStyle(
    const TextAttribute& mainAttribute,
    const TextAttribute& secondaryAttribute);

#pragma mark - Text Attributes

struct TextAttributes {
  UInteger length = 0;
  std::vector<TextAttribute> attributes;

  /**
   Returns the attributes that intersect a given range.

   @param range the range to search for attributes.
   @param arrayRange an out parameter to get a range of the starting index
   within the array and the length.
   @return a vector of the attributes ordered within the search range.
   */
  std::vector<TextAttribute> attributesInRange(
      const Range& range,
      Range& arrayRange);
  std::vector<TextAttribute> attributesInRange(const Range& range);

  /**
   Adds a new attribute to the list, in the correct range.
   Depending on the situation adding a new attribute, might "break" another
   attribute in that case the attribute should be split. and updated.

   @param attrib the new attribute to add
   */
  void pushAttribute(const TextAttribute& attrib);

  /**
   Merges two sets of attributes, using the second one as the override

   @param attribs the attributes to merge
   */
  void mergeAttributes(const TextAttributes& attribs);

  /**
   When removing "space" (characters on a string) we need to update the
   attributes. Attributes might change the range, or even be removed.

   @param range the location and the elements to be removed.
   */
  void removeRange(const Range& range);

  /**
   When adding "space" (characters on a string) we need to update the
   attributes. The attribute in the range location updates the size, and the
   following attributes update their location.

   @param range the location and the elements to be appended.
   */
  void addRange(const Range& range);

  /**
   Updates the length of the current attributes by adding or removing the
   neccesary range at the end of the attributes list.

   @param newLength the desired new length. This function has no effect if
   newLength == length
   */
  void forceNewLength(UInteger newLength);

  /**
   Our ranges properly account for multi-character emojis using graphemes, but
   NSString does not account for this in the same way and may have multiple
   characters for some emojis. This will adjust our ranges (and length) based on
   the extra character(s) at each provided adjustment location.
   @param adjustments Ranges that specify how many extra characters are at each
   location when used with NSString.
   */
  void adjustRangesForNSString(const std::vector<diamond::Range>& adjustments);

  bool operator==(const TextAttributes& other) const;
  bool operator!=(const TextAttributes& other) const;

  Unstructured asUnstructured() const;

  static const std::shared_ptr<const TextAttributes>& empty();

  bool isEmpty() const;

  void print() const;
};

TextAttributes textAttributesFromUnstructured(
    const Unstructured& u,
    Integer length = -1,
    Float scale = 1.0);
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::TextAttribute> {
  size_t operator()(const diamond::engine::TextAttribute& textAttribute) const;
};

template <>
struct hash<diamond::engine::TextAttributes> {
  size_t operator()(
      const diamond::engine::TextAttributes& textAttributes) const;
};
} // namespace std
