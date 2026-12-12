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

#include "text_attributes.h"

#include <algorithm>
#include <iomanip>
#include <iostream>

#include <diamond/foundation/value.h>
#include <diamond/utils/hash.h>
#include <diamond/utils/math.h>
#include <folly/MapUtil.h>

namespace diamond::engine {

std::string fontNameFromValue(const Value& value) {
  const auto uu = value.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  if (u.type() == Unstructured::Type::MAP) {
    const Unstructured::Map& fontMap = u.asMap();
    const auto nameIt = fontMap.find("name");
    return nameIt != fontMap.end() ? nameIt->second.asString() : std::string();
  }
  // A STRING value (or a STRING-typed Unstructured) is the font name itself.
  return u.asString();
}

Unstructured fontDescriptorFromValue(const Value& value) {
  const auto uu = value.asUnstructuredRefOrCopy();
  const Unstructured& u = uu.unstructured;
  return u.type() == Unstructured::Type::MAP ? u : Unstructured();
}

#pragma mark - Text Attribute

bool TextAttribute::operator==(const TextAttribute& other) const {
  return isAttributeEqual(*this, other) && range == other.range;
}

bool TextAttribute::operator!=(const TextAttribute& other) const {
  return !(*this == other);
}

static inline void _printOptionalColor(
    const char* msg,
    const std::optional<GradientColor>& c) {
  if (c.has_value()) {
    GradientColor v = *c;
    std::cout << std::fixed;
    std::cout << msg << "<";
    std::cout << std::setprecision(2) << v.getFirstColor().x << ",";
    std::cout << std::setprecision(2) << v.getFirstColor().y << ",";
    std::cout << std::setprecision(2) << v.getFirstColor().z << ",";
    std::cout << std::setprecision(2) << v.getFirstColor().w;
    std::cout << ">" << std::endl;
  }
}

static inline std::string _stringFromTextDecorator(const TextDecoratorStyle s) {
  switch (s) {
    case TextDecoratorStyle::UnderlineSingle:
      return "Underline";
    case TextDecoratorStyle::StrikeThroughSingle:
      return "Strike Through";
    case TextDecoratorStyle::UnderlineDouble:
      return "Double Underline";
    case TextDecoratorStyle::StrikeThroughDouble:
      return "Double Strike Through";
    default:
      return "None";
  }
}

static inline void _printDecoratorStyle(
    const char* msg,
    const TextDecoratorStyle s) {
  std::cout << msg << " " << _stringFromTextDecorator(s);
}

static inline std::string _stringFromTextTransform(const TextTransformType s) {
  switch (s) {
    case TextTransformType::None:
      return "None";
    case TextTransformType::Uppercase:
      return "Uppercase";
    case TextTransformType::Lowercase:
      return "Lowercase";
    case TextTransformType::Capitalize:
      return "Capitalize";
    default:
      break;
  }
  return "None";
}

static inline void _printTextTransform(
    const char* msg,
    const TextTransformType s) {
  std::cout << msg << " " << _stringFromTextTransform(s);
}

void TextAttribute::print() const {
  double lFontSize = fontSize.has_value() ? *fontSize : 14.0;
  std::cout << std::endl;
  std::cout << "[" << range.location << ", " << range.length << std::endl;
  std::cout << std::fixed;
  std::cout << "\tfont:" << fontName << std::setprecision(2) << lFontSize
            << std::endl;
  _printOptionalColor("\tfgColor:", foregroundColor);
  _printOptionalColor("\tbgColor:", backgroundColor);
  _printOptionalColor("\tstrokeColor:", strokeColor);
  if (strokeWidth.has_value()) {
    std::cout << "\t strokeWidth: " << std::setprecision(2) << *strokeWidth
              << std::endl;
  }

  std::cout << "\t charSpacing:"
            << (characterSpacing.has_value() ? std::to_string(*characterSpacing)
                                             : "undefined");
  std::cout << "\t paragraphSpacing:"
            << (paragraphSpacing.has_value() ? std::to_string(*paragraphSpacing)
                                             : "undefined");

  if (decoratorStyle.has_value()) {
    _printDecoratorStyle("\t decorator:", *decoratorStyle);
  }
  if (textTransform.has_value()) {
    _printTextTransform("\t transform:", *textTransform);
  }

  std::cout << "\t textStyle: " << textStyleIdentifier << std::endl;
  std::cout << "\t colorStyle: " << colorStyleIdentifier << std::endl;
}

// A font descriptor is meaningful only when it is a non-empty Map (e.g. carries
// axis values). An empty/default Unstructured means "no descriptor" and is
// treated as absent everywhere.
static inline bool _hasFontDescriptor(const Unstructured& descriptor) {
  return descriptor.type() == Unstructured::Type::MAP &&
      !descriptor.asMap().empty();
}

Unstructured TextAttribute::asUnstructured() const {
  double lFontSize = fontSize.has_value() ? *fontSize : 14.0;
  double lCharacterSpacing =
      characterSpacing.has_value() ? *characterSpacing : -10000;
  double lLineHeight = lineHeight.has_value() ? *lineHeight : 0;
  double lParagraphSpacing =
      paragraphSpacing.has_value() ? *paragraphSpacing : 0;

  Unstructured::Map u = Unstructured::Map{
      {"range",
       Unstructured::Map{
           {"location", Unstructured(static_cast<Integer>(range.location))},
           {"length", Unstructured(static_cast<Integer>(range.length))}}},
      {"font", fontName.c_str()},
      {"fontSize", Unstructured(lFontSize)},
      {"characterSpacing", Unstructured(lCharacterSpacing)},
      {"lineHeight", Unstructured(lLineHeight)},
      {"paragraphSpacing", Unstructured(lParagraphSpacing)},
  };

  if (foregroundColor.has_value()) {
    u.emplace("textColor", Unstructured(*foregroundColor));
  }
  if (backgroundColor.has_value()) {
    u.emplace("backgroundColor", Unstructured(*backgroundColor));
  }
  if (strokeColor.has_value()) {
    u.emplace("strokeColor", Unstructured(*strokeColor));
  }
  if (strokeWidth.has_value()) {
    u.emplace("strokeWidth", Unstructured(*strokeWidth));
  }
  if (decoratorStyle.has_value()) {
    u.emplace(
        "decorator", Unstructured(_stringFromTextDecorator(*decoratorStyle)));
  }
  if (textTransform.has_value()) {
    u.emplace(
        "transform", Unstructured(_stringFromTextTransform(*textTransform)));
  }
  // A font is a single value under one "font" key: a bare string (static) or a
  // {name, axes} Map (variable). When this run carries a variable-font
  // descriptor it supersedes the plain name.
  if (_hasFontDescriptor(fontDescriptor)) {
    u["font"] = fontDescriptor;
  }

  return u;
}

bool TextAttribute::hasAttributesSet() const {
  return (!fontName.empty() || fontSize.has_value() ||
          foregroundColor.has_value() || backgroundColor.has_value() ||
          strokeColor.has_value() || strokeWidth.has_value() ||
          characterSpacing.has_value() || lineHeight.has_value() ||
          paragraphSpacing.has_value() || decoratorStyle.has_value() ||
          textTransform.has_value()) ||
      !textStyleIdentifier.empty() || !colorStyleIdentifier.empty() ||
      foregroundColorLegacy.has_value() || backgroundColorLegacy.has_value() ||
      strokeColorLegacy.has_value() || _hasFontDescriptor(fontDescriptor);
}

static inline bool isEqualGC(const GradientColor& v1, const GradientColor& v2) {
  return math::FloatsEqual(v1.getFirstColor().x, v2.getFirstColor().x) &&
      math::FloatsEqual(v1.getFirstColor().y, v2.getFirstColor().y) &&
      math::FloatsEqual(v1.getFirstColor().z, v2.getFirstColor().z) &&
      math::FloatsEqual(v1.getFirstColor().w, v2.getFirstColor().w);
}

static inline bool isOptionalColorEqual(
    const std::optional<GradientColor>& c1,
    const std::optional<GradientColor>& c2) {
  if (c1.has_value() && c2.has_value()) {
    return isEqualGC(*c1, *c2);
  } else if (!c1.has_value() && !c2.has_value()) {
    return true;
  }
  return false;
}

static inline bool isOptionalDoubleEqual(
    const std::optional<Float>& v1,
    const std::optional<Float>& v2) {
  if (v1.has_value() && v2.has_value()) {
    return math::FloatsEqual(*v1, *v2);
  } else if (!v1.has_value() && !v2.has_value()) {
    return true;
  }
  return false;
}

bool isAttributeEqual(const TextAttribute& att1, const TextAttribute& att2) {
  return att1.fontName == att2.fontName &&
      isOptionalDoubleEqual(att1.fontSize, att2.fontSize) &&
      isOptionalColorEqual(att1.foregroundColor, att2.foregroundColor) &&
      isOptionalColorEqual(att1.backgroundColor, att2.backgroundColor) &&
      isOptionalColorEqual(att1.strokeColor, att2.strokeColor) &&
      isOptionalDoubleEqual(att1.strokeWidth, att2.strokeWidth) &&
      isOptionalDoubleEqual(att1.characterSpacing, att2.characterSpacing) &&
      isOptionalDoubleEqual(att1.lineHeight, att2.lineHeight) &&
      isOptionalDoubleEqual(att1.paragraphSpacing, att2.paragraphSpacing) &&
      att1.decoratorStyle == att2.decoratorStyle &&
      att1.textTransform == att2.textTransform && att1.link == att2.link &&
      att1.textStyleIdentifier == att2.textStyleIdentifier &&
      att1.colorStyleIdentifier == att2.colorStyleIdentifier &&
      att1.fontDescriptor == att2.fontDescriptor;
}

TextAttribute mergeAttributeStyle(
    const TextAttribute& mainAttribute,
    const TextAttribute& secondaryAttribute) {
  TextAttribute finalAttrib = mainAttribute;
  if (finalAttrib.fontName.empty()) {
    finalAttrib.fontName = secondaryAttribute.fontName;
  }
  if (!finalAttrib.fontSize.has_value() &&
      secondaryAttribute.fontSize.has_value()) {
    finalAttrib.fontSize = secondaryAttribute.fontSize;
  }
  if (!finalAttrib.foregroundColor.has_value() &&
      secondaryAttribute.foregroundColor.has_value()) {
    finalAttrib.foregroundColor = secondaryAttribute.foregroundColor;
  }
  if (!finalAttrib.backgroundColor.has_value() &&
      secondaryAttribute.backgroundColor.has_value()) {
    finalAttrib.backgroundColor = secondaryAttribute.backgroundColor;
  }
  if (!finalAttrib.strokeColor.has_value() &&
      secondaryAttribute.strokeColor.has_value()) {
    finalAttrib.strokeColor = secondaryAttribute.strokeColor;
  }
  if (!finalAttrib.strokeWidth.has_value() &&
      secondaryAttribute.strokeWidth.has_value()) {
    finalAttrib.strokeWidth = secondaryAttribute.strokeWidth;
  }
  if (!finalAttrib.characterSpacing.has_value() &&
      secondaryAttribute.characterSpacing.has_value()) {
    finalAttrib.characterSpacing = secondaryAttribute.characterSpacing;
  }
  if (!finalAttrib.lineHeight.has_value() &&
      secondaryAttribute.lineHeight.has_value()) {
    finalAttrib.lineHeight = secondaryAttribute.lineHeight;
  }
  if (!finalAttrib.paragraphSpacing.has_value() &&
      secondaryAttribute.paragraphSpacing.has_value()) {
    finalAttrib.paragraphSpacing = secondaryAttribute.paragraphSpacing;
  }
  if (!finalAttrib.decoratorStyle.has_value() &&
      secondaryAttribute.decoratorStyle.has_value()) {
    finalAttrib.decoratorStyle = secondaryAttribute.decoratorStyle;
  }
  if (!finalAttrib.textTransform.has_value() &&
      secondaryAttribute.textTransform.has_value()) {
    finalAttrib.textTransform = secondaryAttribute.textTransform;
  }
  if (!_hasFontDescriptor(finalAttrib.fontDescriptor) &&
      _hasFontDescriptor(secondaryAttribute.fontDescriptor)) {
    finalAttrib.fontDescriptor = secondaryAttribute.fontDescriptor;
  }

  return finalAttrib;
}

#pragma mark - Text Attributes

std::vector<TextAttribute> TextAttributes::attributesInRange(
    const Range& range,
    Range& arrayRange) {
  std::vector<TextAttribute> attrs;
  UInteger start = 0, end = 0, index = 0;
  bool startFlag = true;
  for (auto& attribute : attributes) {
    if (range.isEmpty()) {
      // There's not going to be an intersection on an empty range,
      // but still we can find one attribute (and only one) in that location.
      // We also have an 'extra location' -1 that should bring the first
      // attribute.
      UInteger loc = (range.location > 0) ? range.location - 1 : 0;
      if (attribute.range.locationLiesInRange(loc)) {
        attrs.push_back(attribute);
        arrayRange.location = index;
        arrayRange.length = 1;
        return attrs;
      }
    } else if (range.intersects(attribute.range)) {
      if (startFlag) {
        start = index;
        startFlag = false;
      }
      attrs.push_back(attribute);
    } else if (!startFlag) {
      end = index;
      break;
    }
    index++;
  }

  end = (end == 0) ? index : end;
  arrayRange.location = start;
  arrayRange.length = end - start;

  return attrs;
}

std::vector<TextAttribute> TextAttributes::attributesInRange(
    const Range& range) {
  Range r = Range();
  return attributesInRange(range, r);
}

static inline void mergeAttribute(
    TextAttribute& att1,
    const TextAttribute& att2) {
  if (!att2.fontName.empty()) {
    att1.fontName = att2.fontName;
  }
  if (att2.fontSize.has_value()) {
    att1.fontSize = *(att2.fontSize);
  }
  if (att2.foregroundColor.has_value()) {
    att1.foregroundColor = att2.foregroundColor;
  }
  if (att2.backgroundColor.has_value()) {
    att1.backgroundColor = att2.backgroundColor;
  }
  if (att2.strokeColor.has_value()) {
    att1.strokeColor = att2.strokeColor;
  }
  if (att2.strokeWidth.has_value()) {
    att1.strokeWidth = *(att2.strokeWidth);
  }
  if (att2.characterSpacing.has_value()) {
    att1.characterSpacing = *(att2.characterSpacing);
  }
  if (att2.lineHeight.has_value()) {
    att1.lineHeight = *(att2.lineHeight);
  }
  if (att2.paragraphSpacing.has_value()) {
    att1.paragraphSpacing = *(att2.paragraphSpacing);
  }
  if (att2.decoratorStyle.has_value()) {
    att1.decoratorStyle = *(att2.decoratorStyle);
  }
  if (att2.textTransform.has_value()) {
    att1.textTransform = *(att2.textTransform);
  }
  if (!att2.textStyleIdentifier.empty()) {
    att1.textStyleIdentifier = att2.textStyleIdentifier;
  }
  if (!att2.colorStyleIdentifier.empty()) {
    att1.colorStyleIdentifier = att2.colorStyleIdentifier;
  }
  if (_hasFontDescriptor(att2.fontDescriptor)) {
    att1.fontDescriptor = att2.fontDescriptor;
  }
}

static inline std::vector<TextAttribute> _mergeContiguousAttributes(
    const std::vector<TextAttribute>& attributes) {
  std::vector<TextAttribute> mergedAttributes;
  if (attributes.empty()) {
    return mergedAttributes;
  }
  TextAttribute tmpAttribute = attributes.front();
  bool pendingAdd = false;
  for (const auto& currentAttribute : attributes) {
    if (isAttributeEqual(tmpAttribute, currentAttribute)) {
      TextAttribute newAttribute = currentAttribute;
      newAttribute.range =
          unionRange(currentAttribute.range, tmpAttribute.range);
      tmpAttribute = newAttribute;
      pendingAdd = true;
    } else {
      if (pendingAdd) {
        if (!mergedAttributes.empty()) {
          // if it's not empty remove the previous one.
          mergedAttributes.pop_back();
        }
        mergedAttributes.push_back(tmpAttribute);
        pendingAdd = false;
      }
      mergedAttributes.push_back(currentAttribute);
      tmpAttribute = currentAttribute;
    }
  }
  if (pendingAdd) {
    if (!mergedAttributes.empty()) {
      // if it's not empty remove the previous one.
      mergedAttributes.pop_back();
    }
    mergedAttributes.push_back(tmpAttribute);
  }
  return mergedAttributes;
}

void TextAttributes::pushAttribute(const TextAttribute& attribute) {
  // If the attribute does not have a range bail early.
  if (attribute.range.isEmpty()) {
    return;
  }

  if (isEmpty()) {
    // If the Attributes are empty, before pushing the current attribute create
    // a default one.
    if (length < attribute.range.maxRange()) {
      length = attribute.range.maxRange();
    }
    attributes.push_back(TextAttribute{.range = Range(0, length)});
  }

  // Bail early if we don't have any attribute to set.
  if (!attribute.hasAttributesSet()) {
    return;
  }

  Range eraseRange = Range();
  auto matchedAttributes = attributesInRange(attribute.range, eraseRange);
  bool previousAttributeDidNotMatch = false;
  std::vector<TextAttribute> temporalAttributes;
  for (const auto& oldAttribute : matchedAttributes) {
    if (!isAttributeEqual(attribute, oldAttribute)) {
      // +----------------------------------------------+
      // |         +---+ +------------+  +---+          |
      // |         | A | |Intersection|  | B |          |
      // | +-------+---+-+------+-----+--+---+-------+  |
      // | |             |      |     |              |  |
      // | +-----+---+---+------+-----+---+---+------+  |
      // | |     | L |   |            |   | R |      |  |
      // | +-----+---+---+------+-----+---+---+------+  |
      // |                                              |
      // +----------------------------------------------+
      // We need to create a new attribute for the intersection
      // And update the old attribute range from the Left side and the right
      // side if needed.
      attributes.erase(attributes.begin() + eraseRange.location);

      // Shrink Left Side of the range attribute if there is some.
      auto leftRange = leftOuterRange(attribute.range, oldAttribute.range);
      if (!leftRange.isEmpty() && !previousAttributeDidNotMatch &&
          leftRange.intersects(oldAttribute.range)) {
        TextAttribute leftAttribute = oldAttribute;
        leftAttribute.range = leftRange;
        temporalAttributes.push_back(leftAttribute);
      }

      // Insert this in the middle.
      auto newRange = intersectionRange(attribute.range, oldAttribute.range);
      TextAttribute newAttribute = oldAttribute;
      newAttribute.range = newRange;
      mergeAttribute(newAttribute, attribute);
      temporalAttributes.push_back(newAttribute);

      // Shrink Right Side of the range attribute if there is some.
      auto rightRange = rightOuterRange(attribute.range, oldAttribute.range);
      if (!rightRange.isEmpty() && rightRange.intersects(oldAttribute.range)) {
        TextAttribute rightAttribute = oldAttribute;
        rightAttribute.range = rightRange;
        temporalAttributes.push_back(rightAttribute);
      }

      previousAttributeDidNotMatch = true;
    } else {
      previousAttributeDidNotMatch = false;

      // To keep the order in the attributes, delete the current one from the
      // list and just add it into the temporal ones.
      temporalAttributes.push_back(oldAttribute);
      attributes.erase(attributes.begin() + eraseRange.location);
    }
  }

  if (temporalAttributes.empty()) {
    return;
  }
  // Merge equal contiguous attributes. Only if Attributes have changed.

  attributes.reserve(
      attributes.size() + temporalAttributes.size()); // Reserve space first
  attributes.insert(
      attributes.begin() + eraseRange.location,
      temporalAttributes.begin(),
      temporalAttributes.end());
  std::vector<TextAttribute> newAttributes =
      _mergeContiguousAttributes(attributes);
  attributes = newAttributes;
}

void TextAttributes::mergeAttributes(const TextAttributes& attribs) {
  // First set the length to the biggest of the two attributes.
  // And fill the remaining space with the default attribute.
  if (attribs.length > length) {
    attributes.push_back({.range = Range(length, attribs.length - length)});
    length = attribs.length;
  }

  // Push all the new attributes into this.
  for (const auto& attribute : attribs.attributes) {
    pushAttribute(attribute);
  }
}

void TextAttributes::removeRange(const Range& proposedRange) {
  auto range = clipRange(proposedRange, length);

  // If we are deleting the whole thing, delete all attributes too.
  if (length <= range.length) {
    length = 0;
    attributes.clear();
    return;
  }
  Range eraseRange = Range();
  auto matchedAttributes = attributesInRange(range, eraseRange);
  length = length - range.length;
  UInteger index = 0;
  UInteger deletedCount = 0;
  bool attributesHasChanged = false;
  for (const auto& oldAttribute : matchedAttributes) {
    auto& attribute = attributes[eraseRange.location + index];

    auto leftRange = leftOuterRange(oldAttribute.range, range);
    auto rightRange = rightOuterRange(oldAttribute.range, range);
    auto centerRange = intersectionRange(oldAttribute.range, range);

    if (centerRange == oldAttribute.range) {
      attributes.erase(attributes.begin() + eraseRange.location + index);
      attributesHasChanged = true;
      deletedCount++;
      continue;
    } else if (
        !leftRange.isEmpty() && !rightRange.isEmpty() &&
        (attribute.range.length > range.length)) {
      // If we have left and right remanents in one attribute this means that
      // the deleted section is only here so we can stop the work.
      attribute.range = Range(
          attribute.range.location, attribute.range.length - range.length);
      index++;
      continue;
    } else if (
        !leftRange.isEmpty() &&
        attribute.range.locationLiesInRange(leftRange.location)) {
      attribute.range = leftRange;
    } else if (!rightRange.isEmpty()) {
      attribute.range = Range(
          !leftRange.isEmpty() ? leftRange.location
                               : (rightRange.location - centerRange.length),
          rightRange.length);
    }
    index++;
  }

  // Update the following attributes with a new location.
  for (auto it = attributes.begin() + eraseRange.maxRange() - deletedCount;
       it != attributes.end();
       ++it) {
    it->range = Range(it->range.location - range.length, it->range.length);
  }
  // If the attribute is the first one and has left the right side empty, slide
  // it to the beginning.
  if (deletedCount > 0 &&
      ((attributes.begin() + eraseRange.maxRange() - deletedCount) ==
       attributes.end())) {
    auto it = attributes.begin();
    it->range = Range(0, it->range.location + it->range.length);
  }

  // Merge equal contiguous attributes. Only if Attributes have changed.
  if (!attributesHasChanged) {
    return;
  }

  std::vector<TextAttribute> temporalAttributes;
  std::copy(
      attributes.begin(), attributes.end(), back_inserter(temporalAttributes));
  std::vector<TextAttribute> newAttributes =
      _mergeContiguousAttributes(temporalAttributes);
  attributes = newAttributes;
}

void TextAttributes::addRange(const Range& range) {
  // Bail early if the range is out of bounds.
  if (range.location > length) {
    return;
  }
  length += range.length;
  // The location to insert starts at the previous range.
  UInteger loc = (range.location > 0) ? range.location - 1 : 0;
  Range minRange = Range(loc, 1);
  Range arrayRange = Range();
  auto matchedAttributes = attributesInRange(minRange, arrayRange);
  bool firstElement = true;
  for (auto it = attributes.begin() + arrayRange.location;
       it != attributes.end();
       ++it) {
    if (firstElement) {
      it->range = Range(it->range.location, it->range.length + range.length);
      firstElement = false;
    } else {
      it->range = Range(it->range.location + range.length, it->range.length);
    }
  }
}

void TextAttributes::forceNewLength(UInteger newLength) {
  if (length != newLength) {
    UInteger delta;
    if (length > newLength) {
      delta = length - newLength;
      removeRange(Range(length - delta, delta));
    } else {
      delta = newLength - length;
      const Range r = Range(length, delta);
      addRange(r);
      // We need to add an empty attribute for the added range.
      attributes.push_back({.range = r});
    }
  }
}

void TextAttributes::adjustRangesForNSString(
    const std::vector<diamond::Range>& adjustments) {
  // Adjust the ranges
  for (auto& attribute : attributes) {
    Range adjustedRange = attribute.range;
    for (const auto& adjustment : adjustments) {
      // Adjust location based on any adjustments before this range.
      if (adjustment.location < attribute.range.location) {
        adjustedRange.location += adjustment.length;
      }
      // Adjust length based on any adjustments inside this range.
      if (attribute.range.locationLiesInRange(adjustment.location)) {
        adjustedRange.length += adjustment.length;
      }
    }
    attribute.range = adjustedRange;
  }
  // Adjust the length
  UInteger adjustedLength = length;
  for (const auto& adjustment : adjustments) {
    adjustedLength += adjustment.length;
  }
  length = adjustedLength;
}

void TextAttributes::print() const {
  std::cout << "attributes length: " << length << std::endl;
  for (const auto& attribute : attributes) {
    attribute.print();
  }
}

bool TextAttributes::operator==(const TextAttributes& other) const {
  return attributes == other.attributes && length == other.length;
}

bool TextAttributes::operator!=(const TextAttributes& other) const {
  return !(*this == other);
}

const std::shared_ptr<const TextAttributes>& TextAttributes::empty() {
  static const TextAttributes emptyAttributes{
      .length = 0,
  };
  static std::shared_ptr<const TextAttributes> emptyAttributesSharedPtr;
  if (!emptyAttributesSharedPtr) {
    emptyAttributesSharedPtr =
        std::make_shared<const TextAttributes>(emptyAttributes);
  }
  return emptyAttributesSharedPtr;
}

bool TextAttributes::isEmpty() const {
  return (length == 0 || attributes.empty());
}

Unstructured TextAttributes::asUnstructured() const {
  if (isEmpty()) {
    return Unstructured::empty();
  }
  Unstructured::Array attributesArray;
  for (const auto& attribute : attributes) {
    attributesArray.push_back(attribute.asUnstructured());
  }
  return attributesArray;
}

#pragma mark - Text Attributes From Unstructured

static Range rangeForValue(const Unstructured::Map& value) {
  return Range(
      folly::get_default(value, "location", Unstructured((Integer)0))
          .asInteger(),
      folly::get_default(value, "length", Unstructured((Integer)0))
          .asInteger());
}

enum class _ColorComponent {
  RED,
  GREEN,
  BLUE,
  ALPHA,
};

static inline Float valueFromComponent(
    _ColorComponent c,
    const Unstructured::Map& value) {
  std::vector<std::string> vectorSearch;
  switch (c) {
    case _ColorComponent::RED:
      vectorSearch = {"r", "X", "x", "R"};
      break;
    case _ColorComponent::GREEN:
      vectorSearch = {"g", "Y", "y", "G"};
      break;
    case _ColorComponent::BLUE:
      vectorSearch = {"b", "Z", "z", "B"};
      break;
    case _ColorComponent::ALPHA:
      vectorSearch = {"a", "W", "w", "A"};
      break;
  }

  for (const std::string& s : vectorSearch) {
    if (value.find(s) != value.end()) {
      return value.at(s).asFloat();
    }
  }

  return 0.0;
}

static inline GradientColor colorForValue(const Unstructured& value) {
  if (value.type() != engine::Unstructured::Type::MAP) {
    return {};
  }

  const Unstructured::Map& map = value.asMap();

  return GradientColor({
      valueFromComponent(_ColorComponent::RED, map),
      valueFromComponent(_ColorComponent::GREEN, map),
      valueFromComponent(_ColorComponent::BLUE, map),
      valueFromComponent(_ColorComponent::ALPHA, map),
  });
}

static inline std::optional<TextTransformType> textTransformTypeForValue(
    const Unstructured& value) {
  static std::once_flag t;
  static std::map<std::string, TextTransformType> valueToTransformTypeMap;
  std::call_once(t, [&]() {
    valueToTransformTypeMap["none"] = TextTransformType::None;
    valueToTransformTypeMap["None"] = TextTransformType::None;
    valueToTransformTypeMap["uppercase"] = TextTransformType::Uppercase;
    valueToTransformTypeMap["Uppercase"] = TextTransformType::Uppercase;
    valueToTransformTypeMap["lowercase"] = TextTransformType::Lowercase;
    valueToTransformTypeMap["Lowercase"] = TextTransformType::Lowercase;
    valueToTransformTypeMap["capitalize"] = TextTransformType::Capitalize;
    valueToTransformTypeMap["Capitalize"] = TextTransformType::Capitalize;
  });
  const auto it = valueToTransformTypeMap.find(value.asString());
  if (it == valueToTransformTypeMap.end()) {
    return std::nullopt;
  } else {
    return it->second;
  }
}

static inline std::optional<TextDecoratorStyle> textDecoratorStyleForValue(
    const Unstructured& value) {
  static std::once_flag t;
  static std::map<std::string, TextDecoratorStyle> valueToTextDecoratorStyleMap;
  std::call_once(t, [&]() {
    valueToTextDecoratorStyleMap["underline-none"] = TextDecoratorStyle::None;
    valueToTextDecoratorStyleMap["None"] = TextDecoratorStyle::None;
    valueToTextDecoratorStyleMap["underline-single"] =
        TextDecoratorStyle::UnderlineSingle;
    valueToTextDecoratorStyleMap["Underline"] =
        TextDecoratorStyle::UnderlineSingle;
    valueToTextDecoratorStyleMap["underline-double"] =
        TextDecoratorStyle::UnderlineDouble;
    valueToTextDecoratorStyleMap["Double Underline"] =
        TextDecoratorStyle::UnderlineDouble;
    valueToTextDecoratorStyleMap["strikethrough-none"] =
        TextDecoratorStyle::None;
    valueToTextDecoratorStyleMap["strikethrough-single"] =
        TextDecoratorStyle::StrikeThroughSingle;
    valueToTextDecoratorStyleMap["Strike Through"] =
        TextDecoratorStyle::StrikeThroughSingle;
    valueToTextDecoratorStyleMap["strikethrough-double"] =
        TextDecoratorStyle::StrikeThroughDouble;
    valueToTextDecoratorStyleMap["Double Strike Through"] =
        TextDecoratorStyle::StrikeThroughDouble;
  });
  const auto it = valueToTextDecoratorStyleMap.find(value.asString());
  if (it == valueToTextDecoratorStyleMap.end()) {
    return std::nullopt;
  } else {
    return it->second;
  }
}

static void updateTextAttributeForKeyValue(
    const std::string& key,
    const Unstructured& value,
    TextAttribute& attribute,
    Float scale) {
  static std::once_flag t;
  static std::map<std::string, TextAttributeType> keyToAttributeTypeMap;
  std::call_once(t, [&]() {
    keyToAttributeTypeMap["fontPostscriptName"] = TextAttributeType::FontName;
    keyToAttributeTypeMap["font"] = TextAttributeType::FontName;
    keyToAttributeTypeMap["fontSize"] = TextAttributeType::FontSize;
    keyToAttributeTypeMap["textColor"] = TextAttributeType::ForegroundColor;
    keyToAttributeTypeMap["backgroundColor"] =
        TextAttributeType::BackgroundColor;
    keyToAttributeTypeMap["strokeColor"] = TextAttributeType::StrokeColor;
    keyToAttributeTypeMap["strokeWidth"] = TextAttributeType::StrokeWidth;
    keyToAttributeTypeMap["characterSpacing"] =
        TextAttributeType::CharacterSpacing;
    keyToAttributeTypeMap["lineHeight"] = TextAttributeType::LineHeight;
    keyToAttributeTypeMap["paragraphSpacing"] =
        TextAttributeType::ParagraphSpacing;
    keyToAttributeTypeMap["underline"] = TextAttributeType::DecoratorStyle;
    keyToAttributeTypeMap["strikethrough"] = TextAttributeType::DecoratorStyle;
    keyToAttributeTypeMap["decorator"] = TextAttributeType::DecoratorStyle;
    keyToAttributeTypeMap["textTransform"] = TextAttributeType::TextTransform;
    keyToAttributeTypeMap["transform"] = TextAttributeType::TextTransform;
    keyToAttributeTypeMap["link"] = TextAttributeType::Link;
  });

  if (keyToAttributeTypeMap.find(key) == keyToAttributeTypeMap.end()) {
    return;
  }

  auto type = keyToAttributeTypeMap[key];

  switch (type) {
    case TextAttributeType::FontName: {
      if (value.type() == Unstructured::Type::MAP) {
        // Variable font: the value is the full {name, axes} font Map. Keep the
        // base name in `fontName` (render base / string-only consumers) and the
        // whole Map in `fontDescriptor`.
        const Unstructured::Map& fontMap = value.asMap();
        const auto nameIt = fontMap.find("name");
        attribute.fontName =
            nameIt != fontMap.end() ? nameIt->second.asString() : std::string();
        attribute.fontDescriptor = value;
      } else {
        attribute.fontName = value.asString();
      }
      break;
    }
    case TextAttributeType::FontSize: {
      attribute.fontSize = value.asFloat() * scale;
      break;
    }
    case TextAttributeType::ForegroundColor: {
      attribute.foregroundColor = colorForValue(value);
      break;
    }
    case TextAttributeType::BackgroundColor: {
      attribute.backgroundColor = colorForValue(value);
      break;
    }
    case TextAttributeType::StrokeColor: {
      attribute.strokeColor = colorForValue(value);
      break;
    }
    case TextAttributeType::StrokeWidth: {
      attribute.strokeWidth = value.asFloat();
      break;
    }
    case TextAttributeType::CharacterSpacing: {
      attribute.characterSpacing = value.asFloat() * scale;
      break;
    }
    case TextAttributeType::LineHeight: {
      attribute.lineHeight = value.asFloat() * scale;
      break;
    }
    case TextAttributeType::ParagraphSpacing: {
      attribute.paragraphSpacing = value.asFloat() * scale;
      break;
    }
    case TextAttributeType::DecoratorStyle: {
      const auto& preDecoratorStyle = attribute.decoratorStyle;
      // We need to accumulate this value, if the previous key wasn't present or
      // has none, then we can override it.
      if (!preDecoratorStyle.has_value() ||
          (preDecoratorStyle.has_value() &&
           *preDecoratorStyle == TextDecoratorStyle::None)) {
        std::string str;
        if (key == "decorator") {
          str = value.asString();
        } else {
          str = key + "-" + value.asString();
        }
        attribute.decoratorStyle = textDecoratorStyleForValue(str);
      }
      break;
    }
    case TextAttributeType::TextTransform: {
      attribute.textTransform = textTransformTypeForValue(value);
      break;
    }
    case TextAttributeType::Link: {
      // TODO: Support link.
      break;
    }
    case TextAttributeType::None: {
      break;
    }
  }
}

TextAttributes textAttributesFromUnstructured(
    const Unstructured& u,
    Integer length,
    Float scale) {
  TextAttributes attributes = {
      .length =
          static_cast<UInteger>(std::max(length, static_cast<Integer>(0)))};
  if (u.type() != engine::Unstructured::Type::ARRAY) {
    return attributes;
  }

  Unstructured::Array attributesArray = u.asArray();

  // Attribute length cannot be a negative number, but if this method passes a
  // negative value It means that we need to compute the full length based on
  // the attributes. Otherwise we just set the length that was being passed.
  unsigned long attributeLength = 0;
  if (length < 0) {
    for (const auto& attr : attributesArray) {
      const Unstructured::Map& attributeRun = attr.asMap();
      const auto follyRange =
          folly::get_optional<std::optional>(attributeRun, "range");
      if (!follyRange.has_value()) {
        continue;
      }

      const Range range = rangeForValue(follyRange.value().asMap());
      attributeLength =
          std::max(range.location + range.length, attributeLength);
    }
    attributes.length = attributeLength;
  }

  for (const auto& attr : attributesArray) {
    const Unstructured::Map& attributeRun = attr.asMap();

    const auto follyRange =
        folly::get_optional<std::optional>(attributeRun, "range");

    // If we don't have a range for this run, the attributes are probably broken
    // and there's no point in parsing any attributes.
    if (!follyRange.has_value()) {
      continue;
    }
    const Range range = rangeForValue(follyRange.value().asMap());

    TextAttribute attribute = {.range = range};

    for (auto& iter : attributeRun) {
      updateTextAttributeForKeyValue(iter.first, iter.second, attribute, scale);
    }

    attributes.pushAttribute(attribute);
  }
  return attributes;
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::TextAttribute>::operator()(
    const diamond::engine::TextAttribute& textAttribute) const {
  size_t seed = 0;
  diamond::hash_combine(seed, textAttribute.range.length);
  diamond::hash_combine(seed, textAttribute.range.location);
  diamond::hash_combine(seed, textAttribute.fontName);
  diamond::hash_combine(seed, textAttribute.fontSize.value_or(0));
  if (textAttribute.foregroundColor.has_value()) {
    diamond::hash_combine(seed, *(textAttribute.foregroundColor));
  }
  if (textAttribute.backgroundColor.has_value()) {
    diamond::hash_combine(seed, *(textAttribute.backgroundColor));
  }
  if (textAttribute.strokeColor.has_value()) {
    diamond::hash_combine(seed, *(textAttribute.strokeColor));
  }
  diamond::hash_combine(seed, textAttribute.strokeWidth.value_or(0));
  diamond::hash_combine(seed, textAttribute.characterSpacing.value_or(0));
  diamond::hash_combine(seed, textAttribute.lineHeight.value_or(0));
  diamond::hash_combine(seed, textAttribute.paragraphSpacing.value_or(0));
  if (textAttribute.decoratorStyle.has_value()) {
    diamond::hash_combine(seed, to_underlying(*(textAttribute.decoratorStyle)));
  }
  if (textAttribute.textTransform.has_value()) {
    diamond::hash_combine(seed, to_underlying(*(textAttribute.textTransform)));
  }
  diamond::hash_combine(seed, textAttribute.link);
  diamond::hash_combine(seed, textAttribute.textStyleIdentifier);
  diamond::hash_combine(seed, textAttribute.colorStyleIdentifier);
  diamond::hash_combine(seed, textAttribute.fontDescriptor.hash());
  return seed;
}

size_t std::hash<diamond::engine::TextAttributes>::operator()(
    const diamond::engine::TextAttributes& textAttributes) const {
  size_t seed = 0;
  for (const auto& textAttribute : textAttributes.attributes) {
    diamond::hash_combine(seed, textAttribute);
  }
  return seed;
}
