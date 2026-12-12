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

#import "DEPatchUpgradeStylesOperation.h"

#import <Common/DRColor+MainColorSpace.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEColorKitModel.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEColorUsageStyle.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortModel.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeKitModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <diamond/foundation/layer_defaults.h>

@implementation DEPatchUpgradeStylesOperation
+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  return [patch isStylableWithDesignSystem];
}

+ (DEPatchUpgradeResult *)performUpgradeOnPatch:(DEPatchInstance *)patch
                                  identifierMap:(DEIdentifierMap)identifierMap
                                  originalPatch:(DEPatchInstance *)original
                                      container:(nullable DEPatchContainer *)parentPatch
                 currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                           baseStaticPortValues:(DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
{
  NSMutableDictionary<NSNumber *, DEValue *> *newValues = [currentContainerInsertionModel.values mutableCopy];
  auto readValueNoDefault = ^DEValue *(DEIdentifier portID) {
    return newValues[@(portID)] ?: baseStaticPortValues[portID];
  };
  auto addValueIfChanged = ^(DEIdentifier portID, DEValue *newValue) {
    DEValue *oldValue = readValueNoDefault(portID);
    if (!oldValue || ![oldValue isEqual:newValue]) {
      newValues[@(portID)] = newValue;
    }
  };

  DEPortModel *designPort = [original findInputPortWithTag:DELayerPortTag::DesignSystem];
  DEValue *designSystemValue = readValueNoDefault(designPort.identifier);
  NSString *designSytemIdentifier = designSystemValue.stringValue;
  if (designSytemIdentifier.length > 0 && styles[designSytemIdentifier]) {
    DEPortModel *platformPort = [original findInputPortWithTag:DELayerPortTag::DesignSystemPlatform];
    DEValue *platformValue = readValueNoDefault(platformPort.identifier);
    NSString *platformString = platformValue.stringValue ?: @"";

    DEPortModel *textStylePort = [original findInputPortWithTag:DELayerPortTag::DesignSystemTextStyle];
    DEValue *textStyleValue = readValueNoDefault(textStylePort.identifier);
    NSString *textStyleString = [textStyleValue stringValue] ?: @"";

    DEStyledSystemInfo *systemStyle = styles[designSytemIdentifier];
    DETextStyleModel *textStyleModel = systemStyle.typeKitModel.textStyles[textStyleString];
    NSDictionary<NSNumber *, DEValue *> *textValues = [self upgradeTextPatchValues:original
                                                                     withTextStyle:textStyleModel
                                                                      withPlatform:platformString
                                                                      withColorKit:systemStyle.colorKitModel
                                                                 changedPortValues:newValues
                                                              baseStaticPortValues:baseStaticPortValues];
    for (NSNumber *portID in textValues) {
      addValueIfChanged(portID.deIdentifierValue, textValues[portID]);
    }

    DEPortModel *textAttribute = [original findInputPortWithTag:DELayerPortTag::TextAttributes];
    if (textAttribute) {
      DEValue *textAttributeValue = [self upgradeTextAttributeValue:readValueNoDefault(textAttribute.identifier)
                                                   withDesignSystem:systemStyle
                                                        forPlatform:platformString];
      addValueIfChanged(textAttribute.identifier, textAttributeValue);
    }
  }

  if (![newValues isEqualTo:currentContainerInsertionModel.values]) {
    // Upgrade patch is nil, to indicate that a patch hasn't upgrade, but the style has.
    // So the upgrade prompt will show only the style has changed rather than Text Layer and Style.
    return [[DEPatchUpgradeResult alloc]
                           initWithUpgradedPatch:nil
      currentContainerInsertionModelWithUpgrades:[currentContainerInsertionModel insertionModelWithValues:newValues]];
  } else {
    return nil;
  }
}

+ (DEValue *)upgradeTextAttributeValue:(DEValue *)textAttributeValue
                      withDesignSystem:(DEStyledSystemInfo *)styleInfo
                           forPlatform:(NSString *)platform
{
  DETextAttributesModel *model = [textAttributeValue textAttributesValue];

  using namespace diamond;
  using namespace diamond::engine;

  TextAttributes engineTextAttributes = model.engineTextAttributes;
  DETextAttributesModel *result = [model copy];

  std::vector<TextAttribute> attributes(engineTextAttributes.attributes);
  for (auto &attr : attributes) {
    NSString *textStyleId = toNSString(attr.textStyleIdentifier) ?: @"";
    DETextStyleModel *textStyle = styleInfo.typeKitModel.textStyles[textStyleId];
    DETextStyleConfigModel *textConfigStyle = textStyle.platformStyles[platform];

    if (textConfigStyle) {
      NSString *fontName = [NSString stringWithFormat:@"%@-%@", textConfigStyle.fontName, textConfigStyle.weight];
      CGFloat fontSize = textConfigStyle.fontSize;
      CGFloat characterSpacing = textConfigStyle.characterSpacing;
      CGFloat lineSpacing = textConfigStyle.lineSpacing;

      diamond::engine::GradientColor foregroundColorRaw = diamond::engine::LayerDefaults::TEXT_COLOR;
      if (attr.foregroundColor.has_value()) {
        foregroundColorRaw = *attr.foregroundColor;
      }

      NSColor *foregroundColor = [NSColor colorWithRed:foregroundColorRaw.getFirstColor().x
                                                 green:foregroundColorRaw.getFirstColor().y
                                                  blue:foregroundColorRaw.getFirstColor().z
                                                 alpha:foregroundColorRaw.getFirstColor().w];

      NSArray<NSString *> *supportedColors = [textConfigStyle overrideSupportedColors];
      if (supportedColors.count == 0) {
        supportedColors = textStyle.supportedColors;
      }

      NSString *colorIdentifier = toNSString(attr.colorStyleIdentifier) ?: @"";
      if ([supportedColors containsObject:colorIdentifier]) {
        DEColorKitModel *colorKit = styleInfo.colorKitModel;
        DEColorUsageStyle *colorUsageStyle = colorKit.colorUsages[colorIdentifier];
        DEColorStyleModel *colorStyle = colorKit.colors[colorUsageStyle.colorIdentifier];
        if (colorStyle) {
          foregroundColor = [NSColor colorWithRed:colorStyle.redColor
                                            green:colorStyle.greenColor
                                             blue:colorStyle.blueColor
                                            alpha:colorStyle.alpha];
        }
      }

      NSDictionary<NSNumber *, DEValue *> *values = @{
        @(DELayerPortTag::FontName) : [DEValue valueWithString:fontName],
        @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:fontSize],
        @(DELayerPortTag::CharacterSpacing) : [DEValue valueWithFloat:characterSpacing],
        @(DELayerPortTag::LineHeight) : [DEValue valueWithFloat:lineSpacing],
        @(DELayerPortTag::ForegroundColor) : [DEValue valueWithColor:foregroundColor],
      };
      for (NSNumber *tag in values) {
        result = [result attributesByAddingTextAttribute:values[tag]
                                                  forTag:tag.deIdentifierValue
                                                 onRange:NSMakeRange(attr.range.location, attr.range.length)];
      }
    }
  }

  return [DEValue valueWithTextAttributes:result];
}

+ (NSDictionary<NSNumber *, DEValue *> *)upgradeTextPatchValues:(DEPatchInstance *)patch
                                                  withTextStyle:(DETextStyleModel *)textStyle
                                                   withPlatform:(NSString *)platform
                                                   withColorKit:(DEColorKitModel *)colorKit
                                              changedPortValues:(NSDictionary<NSNumber *, DEValue *> *)changedPortValues
                                           baseStaticPortValues:(DIdentifierDictionary<DEValue *> *)baseStaticPortValues
{
  NSMutableDictionary<NSNumber *, DEValue *> *resultValues = [@{} mutableCopy];

  DETextStyleConfigModel *textStyleConfigModel = textStyle.platformStyles[platform];
  if (textStyleConfigModel) {
    NSString *fontName =
      [NSString stringWithFormat:@"%@-%@", textStyleConfigModel.fontName, textStyleConfigModel.weight];
    NSDictionary<NSNumber *, DEValue *> *portTagsToValue = @{
      @(DELayerPortTag::FontName) : [DEValue valueWithString:fontName],
      @(DELayerPortTag::FontSize) : [DEValue valueWithFloat:textStyleConfigModel.fontSize],
      @(DELayerPortTag::LineHeight) : [DEValue valueWithFloat:textStyleConfigModel.lineSpacing],
      @(DELayerPortTag::CharacterSpacing) : [DEValue valueWithFloat:textStyleConfigModel.characterSpacing],
    };

    NSDictionary<NSNumber *, DEPortModel *> *portMaps =
      [patch findPortsWithTags:[NSSet setWithArray:portTagsToValue.allKeys]
                    portSource:DEPatchModelConnectionTypeInbound];

    for (NSNumber *tag in portMaps) {
      DEPortModel *port = portMaps[tag];
      resultValues[@(port.identifier)] = portTagsToValue[tag];
    }

    NSArray<NSString *> *supportedColors = [textStyleConfigModel overrideSupportedColors];
    if (supportedColors.count == 0) {
      supportedColors = textStyle.supportedColors;
    }

    DEPortModel *colorStylePort = [patch findInputPortWithTag:DELayerPortTag::ColorStyle];
    DEValue *colorStyleValue =
      changedPortValues[@(colorStylePort.identifier)] ?: baseStaticPortValues[colorStylePort.identifier];
    NSString *colorStyleString = [colorStyleValue stringValue] ?: @"";
    if ([supportedColors containsObject:colorStyleString]) {
      DEColorUsageStyle *colorUsageStyle = colorKit.colorUsages[colorStyleString];
      DEColorStyleModel *colorStyle = colorKit.colors[colorUsageStyle.colorIdentifier];
      DEPortModel *fontColor = [patch findInputPortWithTag:DELayerPortTag::ForegroundColor];
      resultValues[@(fontColor.identifier)] = [DEValue valueWithColorSRGBComponents:DEFloatVec4 {colorStyle.redColor,
                                                                                                 colorStyle.blueColor,
                                                                                                 colorStyle.greenColor,
                                                                                                 colorStyle.alpha}];
    }
  }
  return resultValues;
}

@end
