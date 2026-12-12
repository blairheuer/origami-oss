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

#import "DETextAttributesModel.h"

#import <Foundation/Foundation.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPorts.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <diamond/foundation/flatbuffer_helpers.h>
#import <diamond/foundation/layer_ports.h>

const NSRange DEMaxRange = {0, NSUIntegerMax};

using namespace diamond;
using namespace diamond::engine;

@implementation DETextAttributesModel {
  TextAttributes _engineTextAttributes;
  TextAttributes _tmpTextAttributes;
  NSUInteger _tmpLocation;
}

#pragma mark - Initializers

+ (instancetype)modelWithEngineTextAttributes:(TextAttributes)engineTextAttributes
{
  // Normally we don't carry temporal attributes for an empty range, so we just send empty and max location.
  return [DETextAttributesModel modelWithEngineTextAttributes:engineTextAttributes
                                                tmpAttributes:*TextAttributes::empty()
                                                  tmpLocation:NSUIntegerMax];
}

+ (instancetype)modelWithEngineTextAttributes:(TextAttributes)engineTextAttributes
                                tmpAttributes:(TextAttributes)tmpAttributes
                                  tmpLocation:(NSUInteger)tmpLocation
{
  DETextAttributesModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_engineTextAttributes = engineTextAttributes;
  model->_tmpTextAttributes = tmpAttributes;
  model->_tmpLocation = tmpLocation;

  return model;
}

+ (instancetype)modelWithTextAttributesValuesByPort:(NSDictionary<NSNumber *, DEValue *> *)textAttributesByPort
{
  TextAttribute attribute {};
  DEValue *strValue = textAttributesByPort[@(DELayerPortTag::Text)];
  NSRange fullRange = NSMakeRange(0, strValue.stringValue.length);

  // Populate the current attribute with the values we have.
  for (NSNumber *key in textAttributesByPort) {
    attribute =
      _attributeFromTagValueAndRange(attribute, key.deIdentifierValue, (DEValue *)textAttributesByPort[key], fullRange);
  }

  TextAttributes textAttributes {
    .length = strValue.stringValue.length,
    .attributes = {attribute},
  };
  return [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];
}

- (instancetype)attributesByAddingAttributesValuesByPort:(NSDictionary<NSNumber *, DEValue *> *)textAttributesByPort
                                                 onRange:(NSRange)range
{
  if (NSEqualRanges(range, DEMaxRange)) {
    range = NSMakeRange(range.location, _engineTextAttributes.length);
  }

  TextAttribute attribute {};
  // Populate the current attribute with the values we have.
  for (NSNumber *key in textAttributesByPort) {
    attribute =
      _attributeFromTagValueAndRange(attribute, key.deIdentifierValue, (DEValue *)textAttributesByPort[key], range);
  }
  TextAttributes newAttributes = _engineTextAttributes;
  newAttributes.pushAttribute(attribute);
  return [DETextAttributesModel modelWithEngineTextAttributes:newAttributes];
}

- (instancetype)attributesByAddingTextAttribute:(DEValue *)value forTag:(DEIdentifier)tag onRange:(NSRange)range
{
  TextAttributes newAttributes;
  NSRange newRange;

  if (range.length == 0) {
    // If we have an empty range, that is trying to set an attribute, we need to create a temporal attribute to hold that value
    // in case the user wants to input some text from that point.
    // this is a special case only for canvas edit.

    newRange = NSMakeRange(range.location, 1);

    // First we check if we already have a temporal attribute, if that's the case we can use it and keep adding values to this temporal space
    // also we need to check that the location is the same otherwise the temporal attribute is not valid anymore.
    if ([self _isTemporalAttributesValidForLocation:range.location]) {
      newAttributes = _tmpTextAttributes;
    } else {
      // If we don't have a temporal attribute, then use the main attribues and grow it by adding a range.
      newAttributes = _engineTextAttributes;
      newAttributes.addRange(Range(newRange.location, 1));
    }
  } else {
    newAttributes = _engineTextAttributes;
    newRange = range;
    // If the range is the maximum, clip it ot the current's maximum, not the global maximum.
    if (NSEqualRanges(range, DEMaxRange)) {
      newRange = NSMakeRange(range.location, _engineTextAttributes.length);
    }
  }

  TextAttribute attribute = _attributeFromTagValueAndRange(TextAttribute {}, tag, value, newRange);
  newAttributes.pushAttribute(attribute);

  return (range.length == 0) ? [DETextAttributesModel modelWithEngineTextAttributes:_engineTextAttributes
                                                                      tmpAttributes:newAttributes
                                                                        tmpLocation:range.location]
                             : [DETextAttributesModel modelWithEngineTextAttributes:newAttributes];
}

- (instancetype)attributesByUpdatingRange:(NSRange)range withAction:(DETextAttributeAction)action
{
  TextAttributes newAttributes = [self _validAttributesForLocation:range.location];

  // If the range is the maximum, clip it ot the current's maximum, not the global maximum.
  if (!NSEqualRanges(range, DEMaxRange)) {
    switch (action) {
      case DETextAttributeUpdateActionAdd:
        if ([self _isTemporalAttributesValidForLocation:range.location]) {
          // Since the temporal attribute has a length + 1, we need to remove that extra space at the end.
          newAttributes.addRange(diamond::Range(range.location, range.length - 1));
        } else {
          newAttributes.addRange(diamond::Range(range.location, range.length));
        }
        break;
      case DETextAttributeUpdateActionRemove:
        newAttributes.removeRange(diamond::Range(range.location, range.length));
        break;
      default:
        break;
    }
  }

  return [DETextAttributesModel modelWithEngineTextAttributes:newAttributes];
}

#pragma mark - Utilities

- (void)_invalidateTemporalAttributes
{
  if (!_tmpTextAttributes.isEmpty()) {
    _tmpTextAttributes = *TextAttributes::empty();
    _tmpLocation = NSUIntegerMax;
  }
}

- (BOOL)_isTemporalAttributesValidForLocation:(NSUInteger)location
{
  return (!_tmpTextAttributes.isEmpty() && _tmpLocation == location);
}

- (TextAttributes)_validAttributesForLocation:(NSUInteger)location
{
  if ([self _isTemporalAttributesValidForLocation:location]) {
    return _tmpTextAttributes;
  } else {
    return _engineTextAttributes;
  }
}

- (TextAttributes)engineTextAttributes
{
  return _engineTextAttributes;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p: length:%llu attributes:%lu>",
                                    self.class,
                                    self,
                                    _engineTextAttributes.length,
                                    _engineTextAttributes.attributes.size()];
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[DETextAttributesModel class]] && [object isEqualToTextAttributesModel:self];
}

- (BOOL)isEqualToTextAttributesModel:(DETextAttributesModel *)other
{
  return other == self || _engineTextAttributes == other->_engineTextAttributes;
}

- (NSArray<DEValue *> *)attributesValueForTag:(DEIdentifier)tag
                                      onRange:(NSRange)range
                              shouldClipRange:(BOOL)shouldClipRange
{
  Range r;
  if (shouldClipRange) {
    r = clipRange(Range(range.location, range.length), _engineTextAttributes.length);
  } else {
    r = Range(range.location, range.length);
  }

  TextAttributes workingAttributes;

  if ([self _isTemporalAttributesValidForLocation:r.location]) {
    // If we are querying a valid temporal attribute we just need to shift the location + 1 for the range we added.
    workingAttributes = _tmpTextAttributes;
    r.location += 1;
  } else {
    // If not, we need to make sure to invalidate temporal attributes
    workingAttributes = _engineTextAttributes;
    [self _invalidateTemporalAttributes];
  }

  auto matchedAttributes = workingAttributes.attributesInRange(r);
  NSMutableSet<DEValue *> *set = [NSMutableSet new];
  for (const auto &attribute : matchedAttributes) {
    if (auto val = _valueFromAttributeAndTag(attribute, tag)) {
      [set addObject:val];
    }
  }

  return set.allObjects;
}

#pragma mark - Helpers

NS_INLINE TextDecoratorStyle _decoratorStyleFrom(DEValue *const value)
{
  return dflatbuffers::valueToEnum<TextDecoratorStyle>(value.integerValue);
}

NS_INLINE DEValue *_valueFromDecoratorStyle(const TextDecoratorStyle style)
{
  return [DEValue valueWithInteger:(DEInteger)style];
}

NS_INLINE TextTransformType _textTransformFrom(DEValue *const value)
{
  return dflatbuffers::valueToEnum<TextTransformType>(value.integerValue);
}

NS_INLINE DEValue *_valueFromTextTransform(const TextTransformType transformType)
{
  switch (transformType) {
    case TextTransformType::None:
    default:
      return [DEValue valueWithInteger:0];
    case TextTransformType::Uppercase:
      return [DEValue valueWithInteger:1];
    case TextTransformType::Lowercase:
      return [DEValue valueWithInteger:2];
    case TextTransformType::Capitalize:
      return [DEValue valueWithInteger:3];
  }
}

NS_INLINE TextAttribute _attributeFromTagValueAndRange(const TextAttribute &baseAttribute,
                                                       DEIdentifier portTag,
                                                       DEValue *value,
                                                       NSRange &range)
{
  TextAttribute newAttribute = baseAttribute;
  Range engineRange(range.location, range.length);
  switch (portTag) {
    case DELayerPortTag::FontName:
      newAttribute.range = engineRange;
      newAttribute.fontName = diamond::fromNSString(value.stringValue);
      break;
    case DELayerPortTag::FontSize:
      newAttribute.range = engineRange;
      newAttribute.fontSize = value.floatValue;
      break;
    case DELayerPortTag::ForegroundColor: {
      GradientColor gc = value.gradientColorValue;
      newAttribute.range = engineRange;
      newAttribute.foregroundColor = gc;
      break;
    }
    case DELayerPortTag::BackgroundColor: {
      GradientColor gc = value.gradientColorValue;
      newAttribute.range = engineRange;
      newAttribute.backgroundColor = gc;
      break;
    }
    case DELayerPortTag::StrokeColor: {
      GradientColor gc = value.gradientColorValue;
      newAttribute.range = engineRange;
      newAttribute.strokeColor = gc;
      break;
    }
    case DELayerPortTag::StrokeWidth:
      newAttribute.range = engineRange;
      newAttribute.strokeWidth = value.floatValue;
      break;
    case DELayerPortTag::CharacterSpacing:
      newAttribute.range = engineRange;
      newAttribute.characterSpacing = value.floatValue;
      break;
    case DELayerPortTag::LineHeight:
      newAttribute.range = engineRange;
      newAttribute.lineHeight = value.floatValue;
      break;
    case DELayerPortTag::ParagraphSpacing:
      newAttribute.range = engineRange;
      newAttribute.paragraphSpacing = value.floatValue;
      break;
    case DELayerPortTag::TextDecorator:
      newAttribute.range = engineRange;
      newAttribute.decoratorStyle = _decoratorStyleFrom(value);
      break;
    case DELayerPortTag::TextTransform:
      newAttribute.range = engineRange;
      newAttribute.textTransform = _textTransformFrom(value);
      break;
    case DELayerPortTag::DesignSystemTextStyle:
      newAttribute.range = engineRange;
      newAttribute.textStyleIdentifier = diamond::fromNSString(value.stringValue);
      break;
    case DELayerPortTag::ColorStyle:
      newAttribute.range = engineRange;
      newAttribute.colorStyleIdentifier = diamond::fromNSString(value.stringValue);
      break;
    default:
      break;
  }
  return newAttribute;
}

NS_INLINE DEValue *_valueFromAttributeAndTag(const TextAttribute &attribute, DEIdentifier portTag)
{
  DEValue *value = nil;
  switch (portTag) {
    case DELayerPortTag::FontName:
      value = [DEValue valueWithString:[NSString stringWithUTF8String:attribute.fontName.c_str()]];
      break;
    case DELayerPortTag::FontSize:
      if (attribute.fontSize.has_value()) {
        value = [DEValue valueWithFloat:*(attribute.fontSize)];
      }
      break;
    case DELayerPortTag::ForegroundColor: {
      if (attribute.foregroundColor.has_value()) {
        GradientColor gc = *(attribute.foregroundColor);
        value = [DEValue valueWithEngineValue:Value(GradientColor(gc))];
      }
      break;
    }
    case DELayerPortTag::BackgroundColor: {
      if (attribute.backgroundColor.has_value()) {
        GradientColor gc = *(attribute.backgroundColor);
        value = [DEValue valueWithEngineValue:Value(GradientColor(gc))];
      }
      break;
    }
    case DELayerPortTag::StrokeColor: {
      if (attribute.strokeColor.has_value()) {
        GradientColor gc = *(attribute.strokeColor);
        value = [DEValue valueWithEngineValue:Value(GradientColor(gc))];
      }
      break;
    }
    case DELayerPortTag::StrokeWidth:
      if (attribute.strokeWidth.has_value()) {
        value = [DEValue valueWithFloat:*(attribute.strokeWidth)];
      }
      break;
    case DELayerPortTag::CharacterSpacing:
      if (attribute.characterSpacing.has_value()) {
        value = [DEValue valueWithFloat:*(attribute.characterSpacing)];
      }
      break;
    case DELayerPortTag::ParagraphSpacing:
      if (attribute.paragraphSpacing.has_value()) {
        value = [DEValue valueWithFloat:*(attribute.paragraphSpacing)];
      }
      break;
    case DELayerPortTag::TextDecorator:
      if (attribute.decoratorStyle.has_value()) {
        value = _valueFromDecoratorStyle(static_cast<TextDecoratorStyle>(*(attribute.decoratorStyle)));
      }
      break;
    case DELayerPortTag::TextTransform:
      if (attribute.textTransform.has_value()) {
        value = _valueFromTextTransform(static_cast<TextTransformType>(*(attribute.textTransform)));
      }
      break;
    case DELayerPortTag::DesignSystemTextStyle:
      value = [DEValue valueWithString:[NSString stringWithUTF8String:attribute.textStyleIdentifier.c_str()]];
      break;
    case DELayerPortTag::ColorStyle:
      value = [DEValue valueWithString:[NSString stringWithUTF8String:attribute.colorStyleIdentifier.c_str()]];
      break;
    default:
      break;
  }
  return value;
}

@end
