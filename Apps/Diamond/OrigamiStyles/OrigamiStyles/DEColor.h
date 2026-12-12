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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Helper to know when the new colors are enabled, so you can based other changes on it.
BOOL deColorEnabled(void);

/// Helper to choose the new color or the old color using the preference.
NSColor *deColorOr(NSColor *const deColor, NSColor *const legacyColor);

/// Helper to tint an image with the new color or the old color (or no color if nil) using the preference.
NSImage *deColorTint(NSImage *const image, NSColor *const deColor, NSColor *_Nullable const legacyColor);

/// Macro to define class color property for color asset name.
#define defineColorProperty(colorAssetName) @property (class, readonly, strong) NSColor *colorAssetName;

D_FINAL_CLASS
@interface DEColor : NSObject

D_INIT_AND_NEW_UNAVAILABLE

#pragma mark - Background/ColorAccent

defineColorProperty(backgroundAccentBlue) defineColorProperty(backgroundAccentBrown) defineColorProperty(backgroundAccentCyan) defineColorProperty(
  backgroundAccentGray) defineColorProperty(backgroundAccentGreen) defineColorProperty(backgroundAccentIndigo)
  defineColorProperty(backgroundAccentMint) defineColorProperty(backgroundAccentOrange) defineColorProperty(backgroundAccentPink) defineColorProperty(
    backgroundAccentPurple) defineColorProperty(backgroundAccentRed) defineColorProperty(backgroundAccentTeal) defineColorProperty(backgroundAccentYellow)

#pragma mark - Background/ColorHighlight

    defineColorProperty(backgroundHighlightBlue) defineColorProperty(backgroundHighlightBlueSecondary) defineColorProperty(
      backgroundHighlightBrown) defineColorProperty(backgroundHighlightBrownSecondary) defineColorProperty(backgroundHighlightCyan)
      defineColorProperty(backgroundHighlightCyanSecondary) defineColorProperty(backgroundHighlightGreen) defineColorProperty(
        backgroundHighlightGreenSecondary) defineColorProperty(backgroundHighlightIndigo) defineColorProperty(backgroundHighlightIndigoSecondary)
        defineColorProperty(backgroundHighlightMint) defineColorProperty(backgroundHighlightMintSecondary) defineColorProperty(
          backgroundHighlightOrange) defineColorProperty(backgroundHighlightOrangeSecondary) defineColorProperty(backgroundHighlightPink)
          defineColorProperty(backgroundHighlightPinkSecondary) defineColorProperty(backgroundHighlightPurple) defineColorProperty(
            backgroundHighlightPurpleSecondary) defineColorProperty(backgroundHighlightRed) defineColorProperty(backgroundHighlightRedSecondary)
            defineColorProperty(backgroundHighlightTeal) defineColorProperty(backgroundHighlightTealSecondary) defineColorProperty(
              backgroundHighlightYellow) defineColorProperty(backgroundHighlightYellowSecondary)

#pragma mark - Background/Darken

              defineColorProperty(backgroundDarkenPrimary) defineColorProperty(backgroundDarkenPrimaryAllModes) defineColorProperty(
                backgroundDarkenQuaternary) defineColorProperty(backgroundDarkenQuaternaryAllModes)
                defineColorProperty(backgroundDarkenQuinary) defineColorProperty(
                  backgroundDarkenQuinaryAllModes) defineColorProperty(backgroundDarkenSecondary)
                  defineColorProperty(backgroundDarkenSecondaryAllModes) defineColorProperty(
                    backgroundDarkenTertiary) defineColorProperty(backgroundDarkenTertiaryAllModes)

#pragma mark - Background/Lighten

                    defineColorProperty(
                      backgroundLightenPrimary) defineColorProperty(backgroundLightenPrimaryAllModes)
                      defineColorProperty(backgroundLightenQuaternary) defineColorProperty(backgroundLightenQuaternaryAllModes) defineColorProperty(
                        backgroundLightenQuinary) defineColorProperty(backgroundLightenQuinaryAllModes)
                        defineColorProperty(
                          backgroundLightenSecondary) defineColorProperty(backgroundLightenSecondaryAllModes)
                          defineColorProperty(backgroundLightenTertiary) defineColorProperty(
                            backgroundLightenTertiaryAllModes)

#pragma mark - Patches

                            defineColorProperty(backgroundPatchConsumer) defineColorProperty(
                              backgroundPatchConsumerDisabled) defineColorProperty(backgroundPatchBuilder)
                              defineColorProperty(backgroundPatchData) defineColorProperty(backgroundPatchGraph) defineColorProperty(
                                backgroundPatchLoop) defineColorProperty(backgroundPatchPorts) defineColorProperty(backgroundPatchProcessor)
                                defineColorProperty(backgroundPatchProducer) defineColorProperty(
                                  backgroundPatchProducerDisabled)

#pragma mark - Patches/Connections

                                  defineColorProperty(strokePatchConnection) defineColorProperty(
                                    strokePatchConnectionLoop)

#pragma mark - Stroke

                                    defineColorProperty(strokeBlue)
                                      defineColorProperty(strokeBlueSecondary) defineColorProperty(
                                        strokeBlueTertiary) defineColorProperty(strokeBorder)
                                        defineColorProperty(strokeBrown) defineColorProperty(strokeBrownSecondary) defineColorProperty(
                                          strokeBrownTertiary) defineColorProperty(strokeGreen) defineColorProperty(strokeGreenSecondary)
                                          defineColorProperty(strokeGreenTertiary) defineColorProperty(strokeIndigo) defineColorProperty(
                                            strokeIndigoSecondary) defineColorProperty(strokeIndigoTertiary) defineColorProperty(strokeMint)
                                            defineColorProperty(strokeMintSecondary) defineColorProperty(
                                              strokeMintTertiary) defineColorProperty(strokeOrange)
                                              defineColorProperty(strokeOrangeSecondary) defineColorProperty(
                                                strokeOrangeTertiary) defineColorProperty(strokePink)
                                                defineColorProperty(strokePinkSecondary) defineColorProperty(
                                                  strokePinkTertiary) defineColorProperty(strokePurple)
                                                  defineColorProperty(strokePurpleSecondary) defineColorProperty(
                                                    strokePurpleTertiary)
                                                    defineColorProperty(strokeRed) defineColorProperty(strokeRedSecondary) defineColorProperty(
                                                      strokeRedTertiary) defineColorProperty(strokeTeal)
                                                      defineColorProperty(strokeTealSecondary) defineColorProperty(
                                                        strokeTealTertiary) defineColorProperty(strokeYellow)
                                                        defineColorProperty(strokeYellowSecondary) defineColorProperty(
                                                          strokeYellowTertiary)

#pragma mark - Text

                                                          defineColorProperty(textBlack) defineColorProperty(textBlackAllModes) defineColorProperty(
                                                            textBlackPrimary) defineColorProperty(textBlackPrimaryAllModes)
                                                            defineColorProperty(
                                                              textBlackSecondary) defineColorProperty(textBlackSecondaryAllModes)
                                                              defineColorProperty(textBlackTertiary) defineColorProperty(
                                                                textBlackTertiaryAllModes) defineColorProperty(textBlue)
                                                                defineColorProperty(
                                                                  textBlueSecondary) defineColorProperty(textBlueTertiary)
                                                                  defineColorProperty(textBrown) defineColorProperty(textBrownSecondary) defineColorProperty(
                                                                    textBrownTertiary) defineColorProperty(textCyan)
                                                                    defineColorProperty(
                                                                      textCyanSecondary) defineColorProperty(textCyanTertiary)
                                                                      defineColorProperty(textGreen) defineColorProperty(
                                                                        textGreenSecondary) defineColorProperty(textGreenTertiary)
                                                                        defineColorProperty(
                                                                          textIndigo) defineColorProperty(textIndigoSecondary)
                                                                          defineColorProperty(
                                                                            textIndigoTertiary) defineColorProperty(textMint)
                                                                            defineColorProperty(textMintSecondary) defineColorProperty(
                                                                              textMintTertiary) defineColorProperty(textOrange)
                                                                              defineColorProperty(textOrangeSecondary) defineColorProperty(
                                                                                textOrangeTertiary) defineColorProperty(textPink)
                                                                                defineColorProperty(textPinkSecondary) defineColorProperty(
                                                                                  textPinkTertiary) defineColorProperty(textPurple)
                                                                                  defineColorProperty(textPurpleSecondary) defineColorProperty(
                                                                                    textPurpleTertiary)
                                                                                    defineColorProperty(
                                                                                      textRed) defineColorProperty(textRedSecondary)
                                                                                      defineColorProperty(textRedTertiary) defineColorProperty(
                                                                                        textTeal) defineColorProperty(textTealSecondary)
                                                                                        defineColorProperty(
                                                                                          textTealTertiary)
                                                                                          defineColorProperty(textWhite) defineColorProperty(
                                                                                            textWhiteAllModes)
                                                                                            defineColorProperty(
                                                                                              textWhitePrimary)
                                                                                              defineColorProperty(
                                                                                                textWhitePrimaryAllModes)
                                                                                                defineColorProperty(
                                                                                                  textWhiteSecondary)
                                                                                                  defineColorProperty(
                                                                                                    textWhiteSecondaryAllModes)
                                                                                                    defineColorProperty(
                                                                                                      textWhiteTertiary)
                                                                                                      defineColorProperty(
                                                                                                        textWhiteTertiaryAllModes)
                                                                                                        defineColorProperty(
                                                                                                          textYellow)
                                                                                                          defineColorProperty(
                                                                                                            textYellowSecondary)
                                                                                                            defineColorProperty(
                                                                                                              textYellowTertiary)

#pragma mark - Icon

                                                                                                              defineColorProperty(
                                                                                                                iconBlack)
                                                                                                                defineColorProperty(
                                                                                                                  iconBlackAllModes) defineColorProperty(iconBlackPrimary) defineColorProperty(iconBlackPrimaryAllModes) defineColorProperty(iconBlackSecondary) defineColorProperty(iconBlackSecondaryAllModes) defineColorProperty(iconBlackTertiary) defineColorProperty(iconBlackTertiaryAllModes) defineColorProperty(iconBlue) defineColorProperty(iconBlueSecondary) defineColorProperty(iconBlueTertiary) defineColorProperty(iconBrown) defineColorProperty(iconBrownSecondary) defineColorProperty(iconBrownTertiary) defineColorProperty(iconGreen) defineColorProperty(iconGreenSecondary) defineColorProperty(iconGreenTertiary) defineColorProperty(iconIndigo) defineColorProperty(iconIndigoSecondary) defineColorProperty(iconIndigoTertiary) defineColorProperty(iconMint) defineColorProperty(iconMintSecondary) defineColorProperty(iconMintTertiary) defineColorProperty(iconOrange) defineColorProperty(iconOrangeSecondary) defineColorProperty(iconOrangeTertiary) defineColorProperty(iconPink) defineColorProperty(iconPinkSecondary) defineColorProperty(iconPinkTertiary) defineColorProperty(iconPurple) defineColorProperty(iconPurpleSecondary)
                                                                                                                  defineColorProperty(iconPurpleTertiary) defineColorProperty(
                                                                                                                    iconRed) defineColorProperty(iconRedSecondary)
                                                                                                                    defineColorProperty(iconRedTertiary) defineColorProperty(
                                                                                                                      iconTeal) defineColorProperty(iconTealSecondary)
                                                                                                                      defineColorProperty(
                                                                                                                        iconTealTertiary)
                                                                                                                        defineColorProperty(
                                                                                                                          iconWhite)
                                                                                                                          defineColorProperty(
                                                                                                                            iconWhiteAllModes)
                                                                                                                            defineColorProperty(
                                                                                                                              iconWhitePrimary)
                                                                                                                              defineColorProperty(
                                                                                                                                iconWhitePrimaryAllModes)
                                                                                                                                defineColorProperty(
                                                                                                                                  iconWhiteSecondary)
                                                                                                                                  defineColorProperty(
                                                                                                                                    iconWhiteSecondaryAllModes)
                                                                                                                                    defineColorProperty(
                                                                                                                                      iconWhiteTertiary)
                                                                                                                                      defineColorProperty(
                                                                                                                                        iconWhiteTertiaryAllModes)
                                                                                                                                        defineColorProperty(
                                                                                                                                          iconYellow)
                                                                                                                                          defineColorProperty(
                                                                                                                                            iconYellowSecondary)
                                                                                                                                            defineColorProperty(
                                                                                                                                              iconYellowTertiary)

                                                                                                                                              @end

NS_ASSUME_NONNULL_END
