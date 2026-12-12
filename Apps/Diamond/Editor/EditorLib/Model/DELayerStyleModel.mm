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

#import "DELayerStyleModel.h"

#import <EditorLib/DEValue+NSPasteboardWriting.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerStyleModel {
  NSDictionary<NSNumber *, DEValue *> *_styleValues;
}

static NSArray<NSNumber *> *stylePortTags()
{
  static NSArray<NSNumber *> *identifiers;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    identifiers = @[
      @(DELayerPortTag::BackgroundColor),
      @(DELayerPortTag::ForegroundColor),
      @(DELayerPortTag::Opacity),
      @(DELayerPortTag::Radius),
      @(DELayerPortTag::ContentMode),
      // Stroke
      @(DELayerPortTag::StrokeColor),
      @(DELayerPortTag::StrokeWidth),
      @(DELayerPortTag::StrokeStart),
      @(DELayerPortTag::StrokeEnd),
      @(DELayerPortTag::BorderPosition),
      @(DELayerPortTag::LineCap),
      @(DELayerPortTag::LineJoin),
      // Particle
      @(DELayerPortTag::ColorChange),
      // Gradient
      @(DELayerPortTag::Color1),
      @(DELayerPortTag::Color2),
      @(DELayerPortTag::StartPosition),
      @(DELayerPortTag::EndPosition),
      @(DELayerPortTag::GradientType),
      // Shadow
      @(DELayerPortTag::ShadowColor),
      @(DELayerPortTag::ShadowOpacity),
      @(DELayerPortTag::ShadowOffset),
      @(DELayerPortTag::ShadowRadius),
      // Blur
      @(DELayerPortTag::BlurRadius),
      @(DELayerPortTag::BlurSaturation),
      @(DELayerPortTag::BlurScale),
      // Text Attributes
      @(DELayerPortTag::FontName),
      @(DELayerPortTag::FontSize),
      @(DELayerPortTag::CharacterSpacing),
      @(DELayerPortTag::TextDecorator),
      @(DELayerPortTag::TextTransform),
      @(DELayerPortTag::DesignSystem),
      @(DELayerPortTag::DesignSystemTextStyle),
      @(DELayerPortTag::ParagraphSpacing),
      @(DELayerPortTag::ColorStyle),
      @(DELayerPortTag::LineHeight),
      // Filters & Effects
      @(DELayerPortTag::BlendMode),
      @(DELayerPortTag::ContentLayerEffects),
    ];
  });
  return identifiers;
}

- (NSDictionary<NSNumber *, DEValue *> *)styleValues
{
  return _styleValues;
}

NS_INLINE NSDictionary<NSNumber *, DEValue *> *stylePortValues(DEPatchInstance *patch,
                                                               NSDictionary<NSNumber *, DEValue *> *portValues)
{
  NSArray<NSNumber *> *portStyleTags = stylePortTags();
  NSMutableDictionary<NSNumber *, DEValue *> *styleValues = [NSMutableDictionary dictionary];
  portValues = overridePortValuesWithTextAttributes(patch, portValues);

  for (NSNumber *tag in portStyleTags) {
    DEValue *portValue = nil;
    DEPortModel *portModel = [patch findInputPortWithTag:tag.deIdentifierValue];
    if (portModel) {
      portValue = portValues[@(portModel.identifier)];
      styleValues[tag] = portValue ?: portModel.defaultValue;
    }
  }

  return styleValues;
}

/*
  Check if there is a text attribute defined, if there is then it will update the text related port's values
 */
NS_INLINE NSDictionary<NSNumber *, DEValue *> *
overridePortValuesWithTextAttributes(DEPatchInstance *patch, NSDictionary<NSNumber *, DEValue *> *portValues)
{
  DEPortModel *attributePort = [patch findInputPortWithTag:DELayerPortTag::TextAttributes];
  if (!attributePort) {
    return portValues;
  }

  DEValue *textAttributeValue = portValues[@(attributePort.identifier)];
  DETextAttributesModel *textAttributeModel = textAttributeValue.textAttributesValue;

  if (textAttributeModel.engineTextAttributes.length == 0) {
    // Do not override port values if there are no text attributes
    return portValues;
  }

  // We only want to only have the text attribyte of the first character, so we want to remove the rest of the text attributes
  textAttributeModel =
    [textAttributeModel attributesByUpdatingRange:NSMakeRange(1, textAttributeModel.engineTextAttributes.length - 1)
                                       withAction:DETextAttributeUpdateActionRemove];
  diamond::engine::TextAttributes textAttributes = textAttributeModel.engineTextAttributes;

  textAttributeModel = [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];

  // Once we remove all the character except for the first, we want to set the text attribute port with the cut version of it so it only takes the
  // attributes of the first character of the text layer
  NSMutableDictionary<NSNumber *, DEValue *> *newPortValues = [portValues mutableCopy];
  newPortValues[@(attributePort.identifier)] = [DEValue valueWithTextAttributes:textAttributeModel];

  // Here we want to get all the text attribute port configuration and apply it to the Text Layer main ports.
  // For example, we want to capture the font size of the text attribute and then set the font port on the text layer
  for (const auto tag : textAttributedPortTags()) {
    NSArray<DEValue *> *values = [textAttributeModel attributesValueForTag:tag
                                                                   onRange:NSMakeRange(0, 1)
                                                           shouldClipRange:YES];
    DEValue *val = values.firstObject;
    if (val) {
      DEPortModel *port = [patch findInputPortWithTag:tag];
      newPortValues[@(port.identifier)] = val;
    }
  }

  return [newPortValues copy];
}

NS_INLINE NSDictionary<NSNumber *, DEValue *> *styleValues(NSDictionary *serializedDictionary)
{
  NSMutableDictionary<NSNumber *, DEValue *> *styleValues =
    [NSMutableDictionary dictionaryWithCapacity:serializedDictionary.count];
  [serializedDictionary enumerateKeysAndObjectsUsingBlock:^(NSString *identifierString, NSData *valueData, BOOL *stop) {
    DEIdentifier portTag = strtoull([identifierString UTF8String], NULL, 0);
    styleValues[@(portTag)] = [DEValue valueFromPasteboardData:valueData];
  }];
  return styleValues;
}

+ (instancetype)layerStyle:(DEPatchInstance *)layerModel portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
{
  DELayerStyleModel *layerStyleInfo = [[self alloc] init];
  if (!layerStyleInfo) {
    return nil;
  }

  layerStyleInfo->_styleValues = stylePortValues(layerModel, portValues);

  return layerStyleInfo;
}

+ (instancetype)styleFromSerializedDictionary:(NSDictionary *)serializedDictionary
{
  DELayerStyleModel *layerStyleInfo = [[self alloc] init];
  if (!layerStyleInfo) {
    return nil;
  }

  layerStyleInfo->_styleValues = styleValues(serializedDictionary);

  return layerStyleInfo;
}

- (NSDictionary *)serializedStyleValues
{
  // Serialize the port values into data.
  NSMutableDictionary *serializedStyleValues = [NSMutableDictionary dictionaryWithCapacity:_styleValues.count];
  [_styleValues enumerateKeysAndObjectsUsingBlock:^(NSNumber *portTag, DEValue *portValue, BOOL *stop) {
    serializedStyleValues[portTag.stringValue] = [portValue serializedForPasteboard];
  }];
  return serializedStyleValues;
}

- (void)matchStylePropertiesToPatch:(DEPatchInstance *)layerModel
                   enumerationBlock:(void (^)(DEPortModel *port, DEValue *value))enumerationBlock
{
  [_styleValues enumerateKeysAndObjectsUsingBlock:^(NSNumber *portTag, DEValue *portVal, BOOL *stop) {
    DEPortModel *portModel = [layerModel findInputPortWithTag:portTag.deIdentifierValue];
    if (portModel) {
      enumerationBlock(portModel, portVal);
    }
  }];
}

- (NSUInteger)hash
{
  return _styleValues.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToLayerStyleInfo:object];
}

- (BOOL)isEqualToLayerStyleInfo:(DELayerStyleModel *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_styleValues == other->_styleValues || [_styleValues isEqualToDictionary:other->_styleValues]);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p \nstyleValues:%@\n>", self.class, self, _styleValues];
}

@end

NS_ASSUME_NONNULL_END
