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

#import "DETextFormatterHelper.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <diamond/text/DTParseFont.h>

#import "DEEditorAttributedTextValueHelpers.h"

NS_INLINE NSArray<DEValue *> *
_allFontNamesFromTextLayerPortOnRange(const DEPortModel *port,
                                      const DEPatchInstance *textLayer,
                                      const NSRange &range,
                                      const NSDictionary<NSNumber *, DEValue *> *portValues)
{
  if (port.editorData.hasReference && port.tag != DELayerPortTag::Text) {
    DEPortModel *attributesPort = [textLayer findInputPortWithTag:port.editorData.referencePortTag];
    if (attributesPort) {
      DEValue *attributeValue = portValues[@(attributesPort.identifier)];
      if (attributeValue) {
        // We clip the range here, to always at least get the last attribute
        NSArray<DEValue *> *values = [attributeValue.textAttributesValue attributesValueForTag:port.tag
                                                                                       onRange:range
                                                                               shouldClipRange:YES];
        if (values && values.count) {
          return values;
        }
      }
    }
  }
  return @[ portValues[@(port.identifier)] ?: port.defaultValue ];
}

BOOL isTextPortOnForAllValues(const DEPatchInstance *textLayer,
                              const DEPortModel *port,
                              const NSRange &range,
                              const NSDictionary<NSNumber *, DEValue *> *portValues,
                              BOOL (^validatorBlock)(DEValue *val))
{
  NSCParameterAssert(validatorBlock);

  NSArray<DEValue *> *propertyValues = _allFontNamesFromTextLayerPortOnRange(port, textLayer, range, portValues);

  BOOL isPropertyOn = YES;
  for (DEValue *value in propertyValues) {
    isPropertyOn = isPropertyOn && validatorBlock(value);
  }

  return isPropertyOn;
}

NS_INLINE NSString *_newFontWithTraits(NSString *fontName, FontTraits (^fontTraitsBlock)(FontTraits fontTraits))
{
  NSString *fontFamily = DTFontFamilyFromFontName(fontName);
  FontTraits ft = DTFontTraitsFromFontName(fontName);
  ft = fontTraitsBlock(ft);
  return DTFontNameWithFontFamilyAndFontTraits(fontFamily, ft);
}

std::pair<DEValue *, DEPortModel *>
valueAndPortByApplyingTextTraitsOnTextLayer(const DEPatchInstance *textLayer,
                                            const DEPortModel *port,
                                            const NSRange &range,
                                            const NSDictionary<NSNumber *, DEValue *> *portValues,
                                            FontTraits (^fontTraitsBlock)(FontTraits fontTraits))
{
  NSCParameterAssert(fontTraitsBlock);

  if (port.editorData.hasReference && port.tag != DELayerPortTag::Text) {
    DEPortModel *attributesPort = [textLayer findInputPortWithTag:port.editorData.referencePortTag];
    DEValue *attributeValue = portValues[@(attributesPort.identifier)] ?: attributesPort.defaultValue;

    diamond::engine::TextAttributes workingAttributes = attributeValue.textAttributesValue.engineTextAttributes;
    if (workingAttributes.isEmpty()) {
      DETextAttributesModel *attributes = [DETextAttributesModel
        modelWithTextAttributesValuesByPort:currentTextAttributesMap(textLayer, portValues, nil)];

      workingAttributes = attributes.engineTextAttributes;
    }
    diamond::engine::TextAttributes newAttributes = workingAttributes;

    NSRange finalRange = range;
    if (NSEqualRanges(range, DEMaxRange)) {
      finalRange = NSMakeRange(range.location, workingAttributes.length);
    }

    diamond::Range r = diamond::Range(finalRange.location, finalRange.length);

    auto matchedAttributes = workingAttributes.attributesInRange(r);
    for (const auto &attribute : matchedAttributes) {
      diamond::engine::TextAttribute newAttribute = attribute;
      newAttribute.range = intersectionRange(attribute.range, r);
      NSString *newFont = _newFontWithTraits(diamond::toNSString(attribute.fontName), fontTraitsBlock);
      newAttribute.fontName = diamond::fromNSString(newFont);
      newAttributes.pushAttribute(newAttribute);
    }

    DEValue *updated =
      [DEValue valueWithTextAttributes:[DETextAttributesModel modelWithEngineTextAttributes:newAttributes]];
    std::pair<DEValue *, DEPortModel *> p(updated, attributesPort);
    return p;
  } else {
    DEValue *fontNameValue = portValues[@(port.identifier)] ?: port.defaultValue;
    NSString *newFont = _newFontWithTraits(fontNameValue.stringValue, fontTraitsBlock);
    DEValue *updated = [DEValue valueWithString:newFont];
    std::pair<DEValue *, DEPortModel *> p(updated, const_cast<DEPortModel *>(port));
    return p;
  }
}

std::pair<DEValue *, DEPortModel *>
valueAndPortByApplyingTextFormat(const DEPatchInstance *textLayer,
                                 const NSRange &range,
                                 const NSDictionary<NSNumber *, DEValue *> *portValues,
                                 const DETextFormatAction formatAction)
{
  DEIdentifier portTag = DELayerPortTag::FontName;

  if (DETextFormatActionUnderline == formatAction) {
    portTag = DELayerPortTag::TextDecorator;
  }

  DEPortModel *port = [textLayer findInputPortWithTag:portTag];
  NSCAssert(port, @"Port should not be nil");

  BOOL (^isPropertyOnBlock)(DEValue *val);
  FontTraits (^fontTraitSetterBlock)(FontTraits fontTraits);

  __block BOOL isPropertyOn = NO;

  if (DETextFormatActionBold == formatAction) {
    isPropertyOnBlock = ^BOOL(DEValue *val) {
      FontTraits ft = DTFontTraitsFromFontName(val.stringValue);
      return (ft.weight == DRFontWeightBold);
    };
    fontTraitSetterBlock = ^FontTraits(FontTraits fontTraits) {
      if (!isPropertyOn) {
        fontTraits.weight = DRFontWeightBold;
      } else {
        fontTraits.weight = DRFontWeightRegular;
      }
      return fontTraits;
    };
  } else if (DETextFormatActionItalics == formatAction) {
    isPropertyOnBlock = ^BOOL(DEValue *val) {
      FontTraits ft = DTFontTraitsFromFontName(val.stringValue);
      return ft.italic;
    };
    fontTraitSetterBlock = ^FontTraits(FontTraits fontTraits) {
      fontTraits.italic = (!isPropertyOn);
      return fontTraits;
    };
  } else {
    isPropertyOnBlock = ^BOOL(DEValue *val) {
      return (static_cast<diamond::engine::TextDecoratorStyle>(val.integerValue) ==
              diamond::engine::TextDecoratorStyle::UnderlineSingle);
    };
  }

  isPropertyOn = isTextPortOnForAllValues(textLayer, port, range, portValues, isPropertyOnBlock);

  if (DETextFormatActionUnderline == formatAction) {
    diamond::engine::TextDecoratorStyle newStyle =
      !isPropertyOn ? diamond::engine::TextDecoratorStyle::UnderlineSingle : diamond::engine::TextDecoratorStyle::None;
    std::pair<DEValue *, DEPortModel *> p([DEValue valueWithInteger:static_cast<DEInteger>(newStyle)],
                                          const_cast<DEPortModel *>(port));
    return p;
  } else {
    return valueAndPortByApplyingTextTraitsOnTextLayer(textLayer, port, range, portValues, fontTraitSetterBlock);
  }
}
