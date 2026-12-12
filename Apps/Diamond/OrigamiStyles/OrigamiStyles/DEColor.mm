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

#import "DEColor.h"

#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <DiamondPreferences/DEPreferences.h>

NS_ASSUME_NONNULL_BEGIN

BOOL deColorEnabled(void)
{
  // We don't want to import EditorLib here just for the type that will go away, so just cast to
  // an NSUInteger and compare against what we know is the "off" value.
  return (static_cast<NSUInteger>(DEPreferences.patchGraphAppearance) != 3);
}

NSColor *deColorOr(NSColor *const deColor, NSColor *const legacyColor)
{
  return deColorEnabled() ? deColor : legacyColor;
}

NSImage *deColorTint(NSImage *const image, NSColor *const deColor, NSColor *_Nullable const legacyColor)
{
  if (deColorEnabled()) {
    return [image tintWithColor:deColor];
  } else if (legacyColor) {
    return [image tintWithColor:legacyColor];
  } else {
    return image;
  }
}

/// Macro to implement class color property for color asset name.
#define implementColorProperty(colorAssetName)                                                                         \
  +(NSColor *)colorAssetName                                                                                           \
  {                                                                                                                    \
    static NSColor *color;                                                                                             \
    static dispatch_once_t onceToken;                                                                                  \
    dispatch_once(&onceToken, ^{                                                                                       \
      color = [NSColor colorNamed:@ #colorAssetName] ?: [DEColor fallbackColor:@ #colorAssetName];                     \
    });                                                                                                                \
    return color;                                                                                                      \
  }

@implementation DEColor

#pragma mark - Background/ColorAccent

implementColorProperty(backgroundAccentBlue) implementColorProperty(backgroundAccentBrown) implementColorProperty(backgroundAccentCyan) implementColorProperty(
  backgroundAccentGray) implementColorProperty(backgroundAccentGreen) implementColorProperty(backgroundAccentIndigo) implementColorProperty(backgroundAccentMint)
    implementColorProperty(backgroundAccentOrange) implementColorProperty(backgroundAccentPink) implementColorProperty(
      backgroundAccentPurple) implementColorProperty(backgroundAccentRed) implementColorProperty(backgroundAccentTeal) implementColorProperty(backgroundAccentYellow)

#pragma mark - Background/ColorHighlight

      implementColorProperty(
        backgroundHighlightBlue) implementColorProperty(backgroundHighlightBlueSecondary) implementColorProperty(backgroundHighlightBrown) implementColorProperty(backgroundHighlightBrownSecondary) implementColorProperty(backgroundHighlightCyan) implementColorProperty(backgroundHighlightCyanSecondary) implementColorProperty(backgroundHighlightGreen) implementColorProperty(backgroundHighlightGreenSecondary) implementColorProperty(backgroundHighlightIndigo) implementColorProperty(backgroundHighlightIndigoSecondary) implementColorProperty(backgroundHighlightMint) implementColorProperty(backgroundHighlightMintSecondary) implementColorProperty(backgroundHighlightOrange) implementColorProperty(backgroundHighlightOrangeSecondary) implementColorProperty(backgroundHighlightPink)
        implementColorProperty(backgroundHighlightPinkSecondary) implementColorProperty(backgroundHighlightPurple) implementColorProperty(backgroundHighlightPurpleSecondary) implementColorProperty(
          backgroundHighlightRed) implementColorProperty(backgroundHighlightRedSecondary) implementColorProperty(backgroundHighlightTeal) implementColorProperty(backgroundHighlightTealSecondary) implementColorProperty(backgroundHighlightYellow) implementColorProperty(backgroundHighlightYellowSecondary)

#pragma mark - Background/Darken

          implementColorProperty(
            backgroundDarkenPrimary) implementColorProperty(backgroundDarkenPrimaryAllModes)
            implementColorProperty(backgroundDarkenQuaternary) implementColorProperty(backgroundDarkenQuaternaryAllModes) implementColorProperty(backgroundDarkenQuinary) implementColorProperty(backgroundDarkenQuinaryAllModes) implementColorProperty(backgroundDarkenSecondary) implementColorProperty(backgroundDarkenSecondaryAllModes) implementColorProperty(backgroundDarkenTertiary) implementColorProperty(
              backgroundDarkenTertiaryAllModes)

#pragma mark - Background/Lighten

              implementColorProperty(backgroundLightenPrimary) implementColorProperty(backgroundLightenPrimaryAllModes) implementColorProperty(
                backgroundLightenQuaternary) implementColorProperty(backgroundLightenQuaternaryAllModes)
                implementColorProperty(backgroundLightenQuinary) implementColorProperty(backgroundLightenQuinaryAllModes) implementColorProperty(backgroundLightenSecondary) implementColorProperty(
                  backgroundLightenSecondaryAllModes) implementColorProperty(backgroundLightenTertiary) implementColorProperty(backgroundLightenTertiaryAllModes)

#pragma mark - Patches

                  implementColorProperty(
                    backgroundPatchConsumer) implementColorProperty(backgroundPatchConsumerDisabled)
                    implementColorProperty(backgroundPatchData)
                      implementColorProperty(backgroundPatchGraph) implementColorProperty(backgroundPatchLoop) implementColorProperty(backgroundPatchPorts) implementColorProperty(
                        backgroundPatchProcessor) implementColorProperty(backgroundPatchProducer) implementColorProperty(backgroundPatchProducerDisabled) implementColorProperty(backgroundPatchBuilder)

#pragma mark - Patches/Connections

                        implementColorProperty(
                          strokePatchConnection) implementColorProperty(strokePatchConnectionLoop)

#pragma mark - Stroke

                          implementColorProperty(strokeBlue) implementColorProperty(strokeBlueSecondary) implementColorProperty(
                            strokeBlueTertiary) implementColorProperty(strokeBorder) implementColorProperty(strokeBrown)
                            implementColorProperty(strokeBrownSecondary) implementColorProperty(strokeBrownTertiary) implementColorProperty(strokeGreen) implementColorProperty(
                              strokeGreenSecondary) implementColorProperty(strokeGreenTertiary) implementColorProperty(strokeIndigo) implementColorProperty(strokeIndigoSecondary) implementColorProperty(strokeIndigoTertiary) implementColorProperty(strokeMint) implementColorProperty(strokeMintSecondary) implementColorProperty(strokeMintTertiary) implementColorProperty(strokeOrange) implementColorProperty(strokeOrangeSecondary) implementColorProperty(strokeOrangeTertiary) implementColorProperty(strokePink) implementColorProperty(strokePinkSecondary) implementColorProperty(strokePinkTertiary)
                              implementColorProperty(strokePurple) implementColorProperty(strokePurpleSecondary) implementColorProperty(
                                strokePurpleTertiary) implementColorProperty(strokeRed) implementColorProperty(strokeRedSecondary) implementColorProperty(strokeRedTertiary)
                                implementColorProperty(strokeTeal) implementColorProperty(strokeTealSecondary) implementColorProperty(strokeTealTertiary) implementColorProperty(
                                  strokeYellow) implementColorProperty(strokeYellowSecondary) implementColorProperty(strokeYellowTertiary)

#pragma mark - Text

                                  implementColorProperty(
                                    textBlack) implementColorProperty(textBlackAllModes)
                                    implementColorProperty(textBlackPrimary) implementColorProperty(
                                      textBlackPrimaryAllModes) implementColorProperty(textBlackSecondary)
                                      implementColorProperty(textBlackSecondaryAllModes) implementColorProperty(
                                        textBlackTertiary) implementColorProperty(textBlackTertiaryAllModes)
                                        implementColorProperty(textBlue) implementColorProperty(textBlueSecondary) implementColorProperty(
                                          textBlueTertiary) implementColorProperty(textBrown) implementColorProperty(textBrownSecondary) implementColorProperty(textBrownTertiary)
                                          implementColorProperty(textCyan) implementColorProperty(textCyanSecondary) implementColorProperty(
                                            textCyanTertiary) implementColorProperty(textGreen)
                                            implementColorProperty(textGreenSecondary) implementColorProperty(textGreenTertiary) implementColorProperty(
                                              textIndigo) implementColorProperty(textIndigoSecondary) implementColorProperty(textIndigoTertiary)
                                              implementColorProperty(textMint) implementColorProperty(textMintSecondary) implementColorProperty(
                                                textMintTertiary) implementColorProperty(textOrange) implementColorProperty(textOrangeSecondary)
                                                implementColorProperty(textOrangeTertiary) implementColorProperty(
                                                  textPink) implementColorProperty(textPinkSecondary) implementColorProperty(textPinkTertiary)
                                                  implementColorProperty(textPurple) implementColorProperty(textPurpleSecondary) implementColorProperty(
                                                    textPurpleTertiary) implementColorProperty(textRed)
                                                    implementColorProperty(textRedSecondary) implementColorProperty(textRedTertiary) implementColorProperty(
                                                      textTeal) implementColorProperty(textTealSecondary)
                                                      implementColorProperty(textTealTertiary) implementColorProperty(
                                                        textWhite) implementColorProperty(textWhiteAllModes)
                                                        implementColorProperty(textWhitePrimary) implementColorProperty(
                                                          textWhitePrimaryAllModes) implementColorProperty(textWhiteSecondary)
                                                          implementColorProperty(textWhiteSecondaryAllModes) implementColorProperty(
                                                            textWhiteTertiary) implementColorProperty(textWhiteTertiaryAllModes)
                                                            implementColorProperty(textYellow) implementColorProperty(
                                                              textYellowSecondary) implementColorProperty(textYellowTertiary)

#pragma mark - Icon

                                                              implementColorProperty(
                                                                iconBlack) implementColorProperty(iconBlackAllModes)
                                                                implementColorProperty(iconBlackPrimary) implementColorProperty(
                                                                  iconBlackPrimaryAllModes) implementColorProperty(iconBlackSecondary)
                                                                  implementColorProperty(iconBlackSecondaryAllModes) implementColorProperty(
                                                                    iconBlackTertiary) implementColorProperty(iconBlackTertiaryAllModes)
                                                                    implementColorProperty(iconBlue) implementColorProperty(iconBlueSecondary) implementColorProperty(
                                                                      iconBlueTertiary) implementColorProperty(iconBrown)
                                                                      implementColorProperty(iconBrownSecondary) implementColorProperty(
                                                                        iconBrownTertiary) implementColorProperty(iconGreen)
                                                                        implementColorProperty(iconGreenSecondary) implementColorProperty(
                                                                          iconGreenTertiary) implementColorProperty(iconIndigo)
                                                                          implementColorProperty(iconIndigoSecondary) implementColorProperty(
                                                                            iconIndigoTertiary) implementColorProperty(iconMint)
                                                                            implementColorProperty(
                                                                              iconMintSecondary) implementColorProperty(iconMintTertiary)
                                                                              implementColorProperty(
                                                                                iconOrange) implementColorProperty(iconOrangeSecondary)
                                                                                implementColorProperty(iconOrangeTertiary) implementColorProperty(
                                                                                  iconPink) implementColorProperty(iconPinkSecondary)
                                                                                  implementColorProperty(iconPinkTertiary) implementColorProperty(
                                                                                    iconPurple) implementColorProperty(iconPurpleSecondary)
                                                                                    implementColorProperty(iconPurpleTertiary) implementColorProperty(
                                                                                      iconRed) implementColorProperty(iconRedSecondary)
                                                                                      implementColorProperty(
                                                                                        iconRedTertiary)
                                                                                        implementColorProperty(
                                                                                          iconTeal) implementColorProperty(iconTealSecondary)
                                                                                          implementColorProperty(
                                                                                            iconTealTertiary)
                                                                                            implementColorProperty(
                                                                                              iconWhite)
                                                                                              implementColorProperty(
                                                                                                iconWhiteAllModes)
                                                                                                implementColorProperty(
                                                                                                  iconWhitePrimary)
                                                                                                  implementColorProperty(
                                                                                                    iconWhitePrimaryAllModes)
                                                                                                    implementColorProperty(
                                                                                                      iconWhiteSecondary)
                                                                                                      implementColorProperty(
                                                                                                        iconWhiteSecondaryAllModes)
                                                                                                        implementColorProperty(
                                                                                                          iconWhiteTertiary)
                                                                                                          implementColorProperty(
                                                                                                            iconWhiteTertiaryAllModes)
                                                                                                            implementColorProperty(
                                                                                                              iconYellow)
                                                                                                              implementColorProperty(
                                                                                                                iconYellowSecondary)
                                                                                                                implementColorProperty(
                                                                                                                  iconYellowTertiary)

#pragma mark - Helpers

  + (NSColor *)fallbackColor : (NSString *)colorAssetName
{
  DEReportMustFix(@"Unable to load color for name \"%@\".", colorAssetName);
  // If we do not find the color, return red so that it is hopefully obviously bad, too.
  return [NSColor redColor];
}

@end

NS_ASSUME_NONNULL_END
