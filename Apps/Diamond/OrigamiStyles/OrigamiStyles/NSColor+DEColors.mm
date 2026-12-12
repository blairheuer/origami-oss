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

#import "NSColor+DEColors.h"

#import <DEReportObjC/DEReportObjC.h>

#define CACHED_COLOR_INFO(__initializer__)                                                                             \
  ({                                                                                                                   \
    static NSColor *color;                                                                                             \
    static dispatch_once_t onceToken;                                                                                  \
    dispatch_once(&onceToken, ^{                                                                                       \
      color = __initializer__;                                                                                         \
    });                                                                                                                \
    color;                                                                                                             \
  })

/// Returns the color from the color asset and asserts it was found.
#define defineColorProperty(colorAssetName)                                                                            \
  +(NSColor *)colorAssetName                                                                                           \
  {                                                                                                                    \
    static NSColor *color;                                                                                             \
    static dispatch_once_t onceToken;                                                                                  \
    dispatch_once(&onceToken, ^{                                                                                       \
      color = [NSColor colorNamed:@ #colorAssetName];                                                                  \
      if (!color) {                                                                                                    \
        DECReportMustFix(@"Unable to load color for name \"%@\".", @ #colorAssetName);                                 \
        color = [NSColor redColor];                                                                                    \
      }                                                                                                                \
    });                                                                                                                \
    return color;                                                                                                      \
  }

@implementation NSColor (DEColors)

#pragma mark - Origami Core

// Dynamic values and selection states, property patch header
defineColorProperty(deCoreBlue)
  // Property patch previews
  defineColorProperty(deCoreBlueDark)
  // Property patch body
  defineColorProperty(deCoreBlueMedium)
  // Overlays for selection state well
  defineColorProperty(deCoreBlueWash)

  // Interaction patch and interface related to interaction and input
  defineColorProperty(deCorePurple)
  // Input patches previews
  defineColorProperty(deCorePurpleDark)
  // Input patches body
  defineColorProperty(deCorePurpleMedium)
  // Overlays for input interactions
  defineColorProperty(deCorePurpleWash)

  // Loop patch title and interface showing looped elements
  defineColorProperty(deCoreGreen)
  // Loop patch body
  defineColorProperty(deCoreGreenMedium)
  // Loop connections
  defineColorProperty(deCoreGreenDarkWash)
  // Overlays for loop selection
  defineColorProperty(deCoreGreenWash)

  // Red
  defineColorProperty(deCoreRed)

  // Patch background
  defineColorProperty(deCoreGrey)
  // Lightest wash - welcome window, inspector
  defineColorProperty(deCoreGreyLightWash)
  // Main Wash To be used on layer list
  defineColorProperty(deCoreGreyWash)
  // Canvas connections, selection highlights
  defineColorProperty(deCoreGreyLighter)
  // Layer list icon tint
  defineColorProperty(deCoreGreyLight)
  // Patches body color
  defineColorProperty(deCoreGreyMedium)
  // Patch Editor background
  defineColorProperty(deCoreGreyDark)
  // Path bar background
  defineColorProperty(deCoreGreyDarker)
  // Dark Wash used on the Asset Manager
  defineColorProperty(deDarkWash)

#pragma mark - Origami UI Black

  // Inset backgrounds in default light container
  defineColorProperty(deUIBlack04)
  // Separators between elements in a list view or in the same interface panel
  defineColorProperty(deUIBlack05)
  // ???
  defineColorProperty(deUIBlack10)
  // Separators between interface panels
  defineColorProperty(deUIBlack15)
  // Black 20%
  defineColorProperty(deUIBlack20)
  // Placeholder color in text fields
  defineColorProperty(deUIBlack25)
  // Light text, sidenotes and subheaders
  defineColorProperty(deUIBlack30)
  // Medium text and text paragraphs
  defineColorProperty(deUIBlack60)
  // Black 70%
  defineColorProperty(deUIBlack70)
  // Primary text - labels, headers, list items
  defineColorProperty(deUIBlack85)
  // Black
  defineColorProperty(deUIBlack100)

#pragma mark - Origami UI White

  // Port value hover overlays
  defineColorProperty(deUIWhite10)
  // White placeholder color and quaternary text color
  defineColorProperty(deUIWhite25)
  // Tertiary text color, port values
  defineColorProperty(deUIWhite40)
  // Port colors, patch subtitles
  defineColorProperty(deUIWhite50)
  // white control tint, secondary white text
  defineColorProperty(deUIWhite75)
  // ???
  defineColorProperty(deUIWhite80)
  // Primary white text, canvas background
  defineColorProperty(deUIWhite100)

#pragma mark - Origami Inspector

    defineColorProperty(deIconPrimary) defineColorProperty(deCheckboxUnselected) defineColorProperty(deSidebarCategory)
      defineColorProperty(deChevronHighlighted) defineColorProperty(deChevronUnhighlighted)
        defineColorProperty(dePopupButton) defineColorProperty(dePopupButtonBorder)
          defineColorProperty(deTextFieldBackground) defineColorProperty(deTextFieldPrefixAndUnits)
            defineColorProperty(deFormViewBackground) defineColorProperty(deAnchorViewOutline)
              defineColorProperty(deAnchorViewSelectedCircle) defineColorProperty(deGettingStartedSelection)
                defineColorProperty(dePillButtonBackground) defineColorProperty(deAboutWindowViewBackground)
                  defineColorProperty(deDelegatedPrimary) defineColorProperty(deDelegatedBackground)
                    defineColorProperty(deDelegatedPropertyText)

#pragma mark - Component Info Popover

                      defineColorProperty(deComponentInfoDetailsOutlineHeader)
                        defineColorProperty(deComponentInfoRowCircleFill)
                          defineColorProperty(deComponentInfoRowCircleSelectedFill)
                            defineColorProperty(deComponentInfoRowCircleStroke)
                              defineColorProperty(deComponentInfoRowText)

#pragma mark - Asset Manager
                                defineColorProperty(deAssetManagerBackground) defineColorProperty(deAssetManagerFooter)
                                  defineColorProperty(deAssetManagerAlternateRow)
                                    defineColorProperty(deAssetManagerDisplaySizeNormal)
                                      defineColorProperty(deAssetManagerDisplaySizeNotice)
                                        defineColorProperty(deAssetManagerDisplaySizeWarning)

#pragma mark - Search Field

                                          defineColorProperty(deSearchFieldBackground)
                                            defineColorProperty(deLayerSearchIcon)

#pragma mark - Pixelcloud
                                              defineColorProperty(dePxAddUserBtnBlueHover)
                                                defineColorProperty(dePxAddUserBtnBorderNormal)
                                                  defineColorProperty(dePxAddUserBtnBorderSelected)
                                                    defineColorProperty(dePxAddUserBtnDefaultState)
                                                      defineColorProperty(dePxAddUserBtnGrayHover)
                                                        defineColorProperty(dePxAddUserBtnNormalTint)
                                                          defineColorProperty(dePxAddUserBtnSelectedState)
                                                            defineColorProperty(dePxAddUserBtnSelectedTint)

                                                              defineColorProperty(dePxUserOutline)
                                                                defineColorProperty(dePxUserFillColor)
                                                                  defineColorProperty(dePxUserFontColor)
                                                                    defineColorProperty(dePxUserCellHighlight);

#pragma mark - Patches
defineColorProperty(dePatchNormalTitle);
defineColorProperty(dePatchNormalBackground);
defineColorProperty(dePatchNormalBackgroundLowContrast);
defineColorProperty(dePatchConsumerTitle);
defineColorProperty(dePatchConsumerBackground);
defineColorProperty(dePatchConsumerBackgroundLowContrast);
defineColorProperty(dePatchConsumerPreview);
defineColorProperty(dePatchConsumerDisabledTitle);
defineColorProperty(dePatchConsumerDisabledBackground);
defineColorProperty(dePatchConsumerDisabledBackgroundLowContrast);
defineColorProperty(dePatchConsumerDisabledPreview);
defineColorProperty(dePatchProducerTitle);
defineColorProperty(dePatchProducerBackground);
defineColorProperty(dePatchProducerBackgroundLowContrast);
defineColorProperty(dePatchProducerPreview);
defineColorProperty(dePatchLoopTitle);
defineColorProperty(dePatchLoopBackground);
defineColorProperty(dePatchLoopBackgroundLowContrast);
defineColorProperty(dePatchDataTitle);
defineColorProperty(dePatchDataBackground);
defineColorProperty(dePatchDataBackgroundLowContrast);
defineColorProperty(dePatchBuilderBackground);
defineColorProperty(dePatchBuilderBackgroundLowContrast);
defineColorProperty(dePatchPortTextColor);
defineColorProperty(dePatchValueForeground);
defineColorProperty(dePatchValueTextFieldColor);
defineColorProperty(dePatchValueForegroundHovered);
defineColorProperty(dePatchColorNormalTextTruncationShadowColor);
defineColorProperty(dePatchColorConsumerTextTruncationShadowColor);
defineColorProperty(dePatchColorProducerTextTruncationShadowColor);
defineColorProperty(dePatchColorLoopTextTruncationShadowColor);

+ (NSArray<NSColor *> *)deCopilotGradientColors
{
  static NSArray<NSColor *> *colors;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    colors = @[
      [NSColor colorWithRed:0 green:255.f / 255.f blue:243.f / 255.f alpha:1.f],
      [NSColor colorWithRed:169.f / 255.f green:0 blue:255.f / 255.f alpha:1.f],
      [NSColor colorWithRed:0 green:122.f / 255.f blue:255.f / 255.f alpha:1.f],
    ];
  });
  return colors;
}

+ (NSArray<NSColor *> *)deOrigamiAIGradientColorsWithAlpha:(CGFloat)alpha
{
  return @[
    [NSColor colorWithRed:135.f / 255.f green:57.f / 255.f blue:240.f / 255.f alpha:alpha],
    [NSColor colorWithRed:84.f / 255.f green:184.f / 255.f blue:247.f / 255.f alpha:alpha],
  ];
}

+ (NSColor *)deNormalPatchOutlineBorderColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1 alpha:0.6f]);
}

#pragma mark - Comments
defineColorProperty(deGrayCommentColor);
defineColorProperty(deBlueCommentColor);
defineColorProperty(deGreenCommentColor);
defineColorProperty(deOrangeCommentColor);
defineColorProperty(deYellowCommentColor);
defineColorProperty(dePurpleCommentColor);
defineColorProperty(deRedCommentColor);

#pragma mark - Usage - Wash

+ (NSColor *)deWashLightest // white
{
  return [self deUIWhite100];
}

+ (NSColor *)deWashLightestLightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1 alpha:1]);
}

+ (NSColor *)deWashLightestDarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:33. / 255 alpha:1]);
}

+ (NSColor *)deWashLight
{
  return [self deCoreGreyLightWash];
}

+ (NSColor *)deWashLightLightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:246. / 255 alpha:1]);
}

+ (NSColor *)deWashLightDarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:9. / 255 alpha:1]);
}

+ (NSColor *)deWash
{
  return [self deCoreGreyWash];
}

+ (NSColor *)deWashDark
{
  return [self deWashDark];
}

#pragma mark - deUIColors - Light/Dark mode

+ (NSColor *)deUIBlack15LightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0 alpha:0.15]);
}

+ (NSColor *)deUIBlack15DarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1 alpha:0.15]);
}

+ (NSColor *)deUIBlack70LightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0 alpha:0.7]);
}

+ (NSColor *)deUIBlack70DarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1 alpha:0.7]);
}

+ (NSColor *)deUIBlack85LightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0 alpha:0.85]);
}

+ (NSColor *)deUIBlack85DarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1 alpha:0.85]);
}

+ (NSColor *)deUIWhite100LightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1 alpha:1]);
}

+ (NSColor *)deUIWhite100DarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0 alpha:1]);
}

#pragma mark - Usage - Separators

+ (NSColor *)deSeparatorPrimary // separators between primary panels
{
  return [self deUIBlack15];
}

#pragma mark - Usage - Text

+ (NSColor *)deTextPrimary
{
  return [self deUIBlack85];
}

+ (NSColor *)deTextSecondary
{
  return [self deUIBlack60];
}

+ (NSColor *)deTextTertiary
{
  return [self deUIBlack30];
}

+ (NSColor *)deTextAccent // selected blue state
{
  return [self deCoreBlue];
}

+ (NSColor *)fbeForeground
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceWhite:1. alpha:1.]);
}

+ (NSColor *)fbeForegroundDimmed
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceWhite:1. alpha:0.4]);
}

+ (NSColor *)fbeAccentColor
{
  return [NSColor controlAccentColor];
}

+ (NSColor *)fbeAccentColorLight
{
  return [[NSColor controlAccentColor] colorWithAlphaComponent:0.2];
}

+ (NSColor *)fbeSelectionColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceRed:69. / 255. green:148. / 255. blue:222. / 255. alpha:1.]);
}

+ (NSColor *)fbeBigSurBlueColor
{
  return [self deCoreBlue];
}

+ (NSColor *)fbeFocusColor
{
  return [self fbeAccentColor];
}

+ (NSColor *)fbeSearchResultFocusColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:229. / 255. green:167. / 255. blue:67. / 255. alpha:0.8]);
}

+ (NSColor *)fbePopoverBackground
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeTextFieldBorderColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:217. / 255. alpha:1.]);
}

+ (NSColor *)fbeDragSelectionColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1. alpha:0.4]);
}

+ (NSColor *)fbeSecondaryAccentColor
{
  return [NSColor redColor];
}

+ (NSColor *)fbeLoopColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:128. / 255. green:222. / 255. blue:17. / 255. alpha:1.]);
}

+ (NSColor *)fbeLoopIndexColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:102. / 255. green:182. / 255. blue:46. / 255. alpha:1.]);
}

+ (NSColor *)fbeLoopHighlightLightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:213. / 255. green:241. / 255. blue:181. / 255. alpha:1.]);
}

+ (NSColor *)fbeLoopHighlightDarkMode
{
  return [NSColor deCoreGreenDarkWash];
}

+ (NSColor *)fbeSolidBackground
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:53. / 255. alpha:1.]);
}

+ (NSColor *)fbeNodeSubtitleTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1. alpha:0.5]);
}

+ (NSColor *)fbeNodePortValueTextColor
{
  return [self fbeForegroundDimmed];
}

+ (NSColor *)fbeNodePortValueHoverBackground
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1. alpha:0.1]);
}

+ (NSColor *)fbeNodePortValueEditingColor
{
  return [NSColor blackColor];
}

+ (NSColor *)fbeNodePortValueEditingBackground
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeNodeShadow
{
  return [NSColor colorWithDeviceWhite:0. alpha:0.1];
}

+ (NSColor *)fbeGraphCommentTextColor
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeGraphCommentEditingForegroundColor
{
  return [NSColor blackColor];
}

+ (NSColor *)fbeGraphCommentEditingBackgroundColor
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeInputDragHoveredColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:128. / 255. green:128. / 255. blue:128. / 255. alpha:1.]);
}

+ (NSColor *)fbeInputDragColor
{
  return [self dePatchNormalBackground];
}

+ (NSColor *)fbePortToolTipColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0. alpha:0.6]);
}

#pragma mark - Connections

defineColorProperty(deConnection);
defineColorProperty(deConnectionDragging);
defineColorProperty(deConnectionDraggingValid);
defineColorProperty(deConnectionSelected);

+ (NSColor *)fbeConnectionLoopColor
{
  return CACHED_COLOR_INFO([[self fbeLoopColor] colorWithAlphaComponent:0.4]);
}

+ (NSColor *)fbeConnectionLoopSelected
{
  return [self fbeLoopColor];
}

+ (NSColor *)fbeConnectionError
{
  return [self fbeSecondaryAccentColor];
}

+ (NSColor *)fbeSidebarBorderColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0. alpha:0.06]);
}

+ (NSColor *)fbeSidebarTextColor
{
  return [NSColor labelColor];
}

+ (NSColor *)fbeSidebarAccentColor
{
  return [self fbeAccentColor];
}

+ (NSColor *)fbeSidebarSelectionColor
{
  return [self fbeAccentColor];
}

+ (NSColor *)fbeSidebarShadowSelectionColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:0. / 255. green:0. / 255. blue:0. / 255. alpha:0.1]);
}

+ (NSColor *)fbeSidebarSelectionIconColor
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeSidebarTextHighlighColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:0. / 255. green:142. / 255. blue:244. / 255. alpha:0.15]);
}

#pragma mark - Icon Tints

+ (NSColor *)fbeMenuIconTintColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0.2 alpha:1.]);
}

+ (NSColor *)fbeSidebarIconPreviewTintColor
{
  return [self deUIBlack85];
}

+ (NSColor *)fbePatchIconPreviewTintColor
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeExternalSystemPatchIconPreviewTintColor
{
  return [self deUIBlack100];
}

+ (NSColor *)fbeInsertLayerIconPreviewTintColor
{
  return [self deUIBlack85];
}

+ (NSColor *)fbeInsertLayerIconPreviewSelectedTintColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0.2 alpha:1.]);
}

#pragma mark - Path Bar

+ (NSColor *)fbePathBarBackground
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:43. / 255. alpha:1.]);
}

+ (NSColor *)fbePathBarTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1. alpha:0.56]);
}

#pragma mark - Patch Picker Popover

+ (NSColor *)fbePatchPickerPopoverDivider
{
  return [self deUIBlack05];
}

+ (NSColor *)fbePatchPickerPopoverSearchInsertionColor
{
  return [self fbeAccentColor];
}

+ (NSColor *)fbePatchPickerPopoverSidebarItemSelectedTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1. alpha:0.85]);
}

+ (NSColor *)fbePatchPickerPopoverOpenInDocsTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:115. / 255. alpha:1.]);
}

+ (NSColor *)fbePatchUpgradeGrayLayerBackground
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:50. / 255. green:50. / 255. blue:51. / 255. alpha:1]);
}

+ (NSColor *)fbePatchUpgradeGrayLayerDividerColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:1 green:1 blue:1 alpha:0.2]);
}

+ (NSColor *)fbePatchUpgradeCurrentLabelColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:252. / 255. green:215. / 255. blue:222. / 255. alpha:1]);
}

+ (NSColor *)fbePatchUpgradeCurrentLabelTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:255. / 255. green:45. / 255. blue:85. / 255. alpha:1]);
}

+ (NSColor *)fbePatchUpgradeUpdateLabelColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:205. / 255. green:250. / 255. blue:216. / 255. alpha:1]);
}

+ (NSColor *)fbePatchUpgradeUpdateLabelTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:52. / 255. green:199. / 255. blue:89. / 255. alpha:1]);
}

+ (NSColor *)fbePortConfigurationPopoverTitleColor
{
  return [NSColor blackColor];
}

+ (NSColor *)fbePortConfigurationPopoverSubtitleColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceWhite:0.58 alpha:1.]);
}

+ (NSColor *)fbeCanvasDragSelectionColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0. alpha:0.1]);
}

+ (NSColor *)fbeCanvasGuideColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceRed:237. / 255. green:201. / 255. blue:45. / 255. alpha:1.]);
}

+ (NSColor *)fbeCanvasLayerBorderColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceRed:69. / 255. green:148. / 255. blue:222. / 255. alpha:1.]);
}

+ (NSColor *)fbeCanvasFocusedLayerBorderColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceWhite:0. alpha:0.1]);
}

+ (NSColor *)fbeCanvasOverlayTextColor
{
  return [NSColor whiteColor];
}

+ (NSColor *)fbeCanvasOverlayBackgroundColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0. alpha:0.6]);
}

+ (NSColor *)fbeCanvasOverlayStateConnectionLineColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:165. / 255. alpha:1.]);
}

+ (NSColor *)fbeCanvasMeasurementsColor
{
  return [NSColor redColor];
}

+ (NSColor *)fbeCanvasStateName
{
  return [self deUIBlack60];
}

+ (NSColor *)fbeCanvasStateNameBackgroundActive
{
  return [self fbeAccentColor];
}

#pragma mark - Shared Window Colors

+ (NSColor *)fbeSharedGrayWindowBackgroundColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceRed:245. / 255. green:247. / 255. blue:249. / 255. alpha:1.]);
}

+ (NSColor *)fbeSharedGrayTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceRed:136. / 255. green:145. / 255. blue:152. / 255. alpha:1.]);
}

#pragma mark - Welcome Window

+ (NSColor *)fbeWelcomeWindowVersionTextColor
{
  return [self fbeSharedGrayTextColor];
}

+ (NSColor *)fbeWelcomeWindowTemplateCellBorderColor
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:0. alpha:.1]);
}

+ (NSColor *)fbeWelcomeWindowTemplateCellDetailsTextColor
{
  return [self deUIBlack60];
}

+ (NSColor *)fbeWelcomeWindowInstallButtonBackgroundLightMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:236. / 255. alpha:1.]);
}

+ (NSColor *)fbeWelcomeWindowInstallButtonBackgroundDarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:51. / 255. green:52. / 255. blue:54. / 255. alpha:1.]);
}

+ (NSColor *)fbeWelcomeWindowComponentCellTitleColor
{
  return [self deUIBlack85];
}

+ (NSColor *)fbeWelcomeWindowComponentCellDetailsColor
{
  return [self deUIBlack60];
}

+ (NSColor *)fbeWelcomeWindowComponentCellSeparatorColor
{
  return [self deUIBlack05];
}

#pragma mark - About Window
+ (NSColor *)fbeAboutWindowBackgroundColor
{
  return [self deAboutWindowViewBackground];
}

+ (NSColor *)fbeAboutWindowGrayTextColor
{
  return [self fbeSharedGrayTextColor];
}

+ (NSColor *)fbeAboutWindowLinkTextColor
{
  return CACHED_COLOR_INFO([NSColor colorWithDeviceRed:2. / 255. green:136. / 255. blue:246. / 255. alpha:1.]);
}

#pragma mark - Systems Preference Pane

+ (NSColor *)fbeCategorySelectorBackingBoxColorLightMode
{
  return [self deWash];
}

+ (NSColor *)fbeCategorySelectorBackingBoxColorDarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:29. / 255. green:30. / 255. blue:31. / 255. alpha:1.]);
}

+ (NSColor *)fbeCanvasGuideMainColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:78. / 255. green:192. / 255. blue:55. / 255. alpha:1.]);
}

+ (NSColor *)fbeTransparentCheckerboardColor
{
  return CACHED_COLOR_INFO([NSColor colorWithPatternImage:[NSImage imageNamed:@"TransparentColorBackground"]]);
}

+ (NSColor *)fbeLocalComponentIconColor
{
  return [self deCorePurple];
}

+ (NSColor *)fbeAlertColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:240. / 255. green:112. / 255. blue:26. / 255. alpha:1.]);
}

#pragma mark - Component Info Popover

+ (NSColor *)deComponentInfoRowCircleSelectedStroke
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:1. alpha:0.7]);
}

#pragma mark - Origami Color Picker

+ (NSColor *)deColorPickerKnobBorder
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:190. / 255. green:195. / 255. blue:201. / 255. alpha:1.]);
}

+ (NSColor *)deColorPickerKnobShadow
{
  return CACHED_COLOR_INFO([[NSColor blackColor] colorWithAlphaComponent:0.5]);
}

+ (NSColor *)deColorPickerBorder
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:145. / 255. alpha:1.]);
}

+ (NSColor *)deColorPickerEyeDropBorder
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:55. / 255. alpha:1.]);
}

+ (NSColor *)deColorPickerEyeDropGrid
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:180. / 255. alpha:.5]);
}

+ (NSColor *)deColorPickerEyeDropLabelBg
{
  return CACHED_COLOR_INFO([[NSColor blackColor] colorWithAlphaComponent:0.8]);
}

+ (NSColor *)deColorPickerBgColor
{
  return CACHED_COLOR_INFO([NSColor deWashLightest]);
}

#pragma mark - Dark mode helper

+ (BOOL)deIsDarkMode
{
  NSAppearance *appearance = [NSApp appearance];
  return !(appearance.name == NSAppearanceNameAqua || appearance.name == NSAppearanceNameVibrantLight ||
           appearance.name == NSAppearanceNameAccessibilityHighContrastAqua ||
           appearance.name == NSAppearanceNameAccessibilityHighContrastVibrantLight);
}

#pragma mark - Origami UI - Asset Manager

+ (NSColor *)deAssetManagerToastSuccess
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:49. / 255. green:162. / 255. blue:76. / 255. alpha:1.]);
}

+ (NSColor *)deAssetManagerToastWarning
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:101. / 255. green:103. / 255. blue:107. / 255. alpha:1.]);
}

+ (NSColor *)deAssetManagerToastError
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:252. / 255. green:87. / 255. blue:118. / 255. alpha:1.]);
}

#pragma mark - Origami UI - Component Store

+ (NSColor *)deSystemMakerCompletedGreen
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:102. / 255. green:182. / 255. blue:46. / 255. alpha:1.]);
}

#pragma mark - Origami UI - Status Bar

+ (NSColor *)deStatusBarBackground
{
  return [self deIsDarkMode] ? [self deStatusBarBackgroundDarkMode] : [self deStatusBarBackgroundLightMode];
}

+ (NSColor *)deStatusBarBackgroundLightMode
{
  return [self deWashLightLightMode];
}

+ (NSColor *)deStatusBarBackgroundDarkMode
{
  return CACHED_COLOR_INFO([NSColor colorWithWhite:43. / 255. alpha:1.]);
}

#pragma mark - Loop Indicator

+ (NSColor *)deLoopIndicatorBackgroundColor
{
  return CACHED_COLOR_INFO([NSColor colorWithRed:0. green:170. / 255. blue:0. alpha:1.]);
}

+ (NSColor *)deLoopIndicatorBorderColor
{
  return CACHED_COLOR_INFO([[NSColor blackColor] colorWithAlphaComponent:0.15]);
}

@end
