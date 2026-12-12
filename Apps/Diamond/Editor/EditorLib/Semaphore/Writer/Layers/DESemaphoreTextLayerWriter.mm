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

#import "DESemaphoreTextLayerWriter.h"

#import <Common/DPlatforms.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/text/DTParseFont.h>
#import <diamond/text/DTTextBuilder.h>

@implementation DESemaphoreTextLayerWriter

+ (NSArray<NSString *> *)supportedPrototypes
{
  return @[ DEPatchPrototypeTextLayer ];
}

- (NSString *)semaphoreLayerType
{
  return kDESemaphoreLayerTypeText;
}

- (NSDictionary *)customAttributes
{
  const auto &text = self.renderLayer.text;
  if (!text.has_value()) {
    return nil; // TODO(blair): Error? Can this actually happen?
  }

  NSString *fullFontName = [self _semaphoreFontName:*text];

  NSDictionary *attributes = @{
    kDESemaphoreKeyTextValue : deSemaphoreWriteString(text->text),
    kDESemaphoreKeyTextFontName : fullFontName,
    kDESemaphoreKeyTextFontSize : @(text->fontSize * self.maxScaleFactor),
    kDESemaphoreKeyTextFontWeight : [self _semaphoreFontWeight:fullFontName],
    kDESemaphoreKeyTextFontFamily : DTFontFamilyFromFontName(fullFontName) ?: fullFontName,
    kDESemaphoreKeyTextColor : deSemaphoreWriterColor(self.renderLayer.foregroundColor.getFirstColor()),
    kDESemaphoreKeyTextLineSpacing : @(text->lineHeight * self.maxScaleFactor),
    kDESemaphoreKeyTextParagraphSpacing : @(text->paragraphSpacing * self.maxScaleFactor),
    kDESemaphoreKeyTextAlignment : [self _semaphoreAlignment],
  };

  if (text->characterSpacing != kDTTextAutoCharacterSpacingSentinelValue) {
    NSMutableDictionary *attributesMutable = [attributes mutableCopy];
    attributesMutable[kDESemaphoreKeyTextCharacterSpacing] = @(text->characterSpacing * self.maxScaleFactor);
    attributes = [attributesMutable copy];
  }

  return attributes;
}

- (CGPoint)frameOrigin
{
  CGPoint origin = super.frameOrigin;

  // If text is not top-aligned, then we need to shift it vertically.
  if (self.renderLayer.relativeTo.y >= 1.0 / 3) {
    const auto &text = self.renderLayer.text;
    if (text.has_value()) {
      DTTextBuilder *textBuilder = [DTTextBuilder new];
      textBuilder.text = text->text;
      textBuilder.characterSpacing = text->characterSpacing;
      textBuilder.lineHeight = text->lineHeight;
      textBuilder.paragraphSpacing = text->paragraphSpacing;
      textBuilder.fontName = diamond::toNSString(text->fontName);
      textBuilder.fontSize = text->fontSize;
      textBuilder.platformName = DNativePlatform();
      textBuilder.alignment = [self _textAlignment];

      CGSize specifiedSize = self.frameSize;
      specifiedSize = CGSizeMake(specifiedSize.width / self.scaleFactor.dx, specifiedSize.height / self.scaleFactor.dy);
      CGSize computedSize = [textBuilder boundingRectWithSize:specifiedSize].size;

      if (self.renderLayer.relativeTo.y < 1.0 / 3) {
        // Top - no adjustment, shouldn't get here.
      } else if (self.renderLayer.relativeTo.y > 2.0 / 3) {
        // Bottom
        origin.y += (specifiedSize.height - computedSize.height) * self.scaleFactor.dy;
      } else {
        // Center
        origin.y += (specifiedSize.height / 2 - computedSize.height / 2) * self.scaleFactor.dy;
      }
    }
  }

  return origin;
}

- (NSString *)_semaphoreAlignment
{
  if (self.renderLayer.relativeTo.x < 1.0 / 3) {
    return kDESemaphoreTextAlignmentLeft;
  } else if (self.renderLayer.relativeTo.x > 2.0 / 3) {
    return kDESemaphoreTextAlignmentRight;
  } else {
    return kDESemaphoreTextAlignmentCenter;
  }
}

- (NSTextAlignment)_textAlignment
{
  if (self.renderLayer.relativeTo.x < 1.0 / 3) {
    return NSTextAlignmentLeft;
  } else if (self.renderLayer.relativeTo.x > 2.0 / 3) {
    return NSTextAlignmentRight;
  } else {
    return NSTextAlignmentCenter;
  }
}

- (NSString *)_semaphoreFontName:(const diamond::engine::TextSettings &)text
{
  NSString *platformName = DNativePlatform();
  NSString *desiredFontName = diamond::toNSString(text.fontName);

  // We need to map System fonts to their actual fonts here for proper export.
  NSString *systemPrefix = @"System";
  if ([desiredFontName hasPrefix:systemPrefix]) {
    NSString *desiredSystemFontPrefix;
    if ([platformName isEqualToString:DRPlatformAndroid]) {
      // NOTE: The platform is going to always be Mac here, since we do it based on the build, not based on the
      // actual targetted platform. But if we ever correct that, then on Android we should map System to Roboto.
      desiredSystemFontPrefix = @"Roboto";
    } else {
      // Apple uses Text for below size 20.0 and Display for sizes 20.0 and above.
      desiredSystemFontPrefix = text.fontSize >= 20.0 ? @"SFUIDisplay" : @"SFUIText";
    }
    desiredFontName =
      [desiredSystemFontPrefix stringByAppendingString:[desiredFontName substringFromIndex:systemPrefix.length]];
  }

  NSFont *font = DTParseFont(desiredFontName, text.fontSize, platformName);
  return font.fontName;
}

+ (NSDictionary<NSNumber *, NSNumber *> *)_drFontWeightToCSSWeightMap
{
  static NSDictionary<NSNumber *, NSNumber *> *map = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    map = @{
      @(DRFontWeightUltraLight) : @100,
      @(DRFontWeightThin) : @200,
      @(DRFontWeightLight) : @300,
      @(DRFontWeightRegular) : @400,
      @(DRFontWeightMedium) : @500,
      @(DRFontWeightSemibold) : @600,
      @(DRFontWeightBold) : @700,
      @(DRFontWeightHeavy) : @800,
      @(DRFontWeightBlack) : @900,
    };
  });
  return map;
}

- (NSNumber *)_semaphoreFontWeight:(NSString *)fontName
{
  auto fontTraits = DTFontTraitsFromFontName(fontName);

  auto fontWeightMap = [self.class _drFontWeightToCSSWeightMap];

  auto cssFontWeight = fontWeightMap[@(fontTraits.weight)];

  if (!cssFontWeight) {
    DEReportMustFix(@"fontWeightMap should map all possible CoreText weights with CSS weights");
    // Return standard weight if we cannot find the correct weight.
    cssFontWeight = @400;
  }

  return cssFontWeight;
}

@end
