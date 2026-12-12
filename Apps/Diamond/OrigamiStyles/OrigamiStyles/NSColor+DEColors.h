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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSColor (DEColors)

#pragma mark - Origami Core

+ (NSColor *)deCoreBlue; // Blue
+ (NSColor *)deCoreBlueDark; // Blue Dark
+ (NSColor *)deCoreBlueMedium; // Blue Medium
+ (NSColor *)deCoreBlueWash; // Blue Wash
+ (NSColor *)deCorePurple; // Purple
+ (NSColor *)deCorePurpleDark; // Purple Dark
+ (NSColor *)deCorePurpleMedium; // Purple Medium
+ (NSColor *)deCorePurpleWash; // Purple Wash
+ (NSColor *)deCoreGreen; // Green
+ (NSColor *)deCoreGreenMedium; // Green Medium
+ (NSColor *)deCoreGreenDarkWash; // Green Wash Dark
+ (NSColor *)deCoreGreenWash; // Green Wash
+ (NSColor *)deCoreRed; // Red
+ (NSColor *)deCoreGrey; // Grey
+ (NSColor *)deCoreGreyLightWash; // Light Wash
+ (NSColor *)deCoreGreyWash; // Wash
+ (NSColor *)deCoreGreyLighter; // Lighter Grey
+ (NSColor *)deCoreGreyLight; // Light Grey
+ (NSColor *)deCoreGreyMedium; // Medium Grey
+ (NSColor *)deCoreGreyDark; // Dark Grey
+ (NSColor *)deDarkWash; // Dark Wash
+ (NSColor *)deIconPrimary;
+ (NSColor *)deCheckboxUnselected;
+ (NSColor *)deSidebarCategory;
+ (NSColor *)deChevronHighlighted;
+ (NSColor *)deChevronUnhighlighted;
+ (NSColor *)dePopupButton;
+ (NSColor *)dePopupButtonBorder;
+ (NSColor *)deTextFieldBackground;
+ (NSColor *)deTextFieldPrefixAndUnits;
+ (NSColor *)deFormViewBackground;
+ (NSColor *)deAnchorViewOutline;
+ (NSColor *)deAnchorViewSelectedCircle;
+ (NSColor *)deDelegatedPrimary;
+ (NSColor *)deDelegatedBackground;
+ (NSColor *)deDelegatedPropertyText;

#pragma mark - Origami UI Black

+ (NSColor *)deUIBlack04; // 04 - Inset backgrounds in default light container
+ (NSColor *)deUIBlack05; // 05 - Light separators and highlights
+ (NSColor *)deUIBlack10; // 10 - Inspector-like sidebars header separators
+ (NSColor *)deUIBlack15; // 15 - Dark separators
+ (NSColor *)deUIBlack20; // 20
+ (NSColor *)deUIBlack25; // 25 - Placeholder text & inactive controls
+ (NSColor *)deUIBlack30; // 30 - Light text
+ (NSColor *)deUIBlack60; // 60 - Medium Text
+ (NSColor *)deUIBlack70; // 70
+ (NSColor *)deUIBlack85; // 85 - Dark Text
+ (NSColor *)deUIBlack100; // 100 - Black

#pragma mark - Origami UI White

+ (NSColor *)deUIWhite10; // 10 - Light overlay
+ (NSColor *)deUIWhite25; // 25 - Placeholder white text
+ (NSColor *)deUIWhite40; // 40 - Tertiary white text
+ (NSColor *)deUIWhite50; // 50 - Medium white
+ (NSColor *)deUIWhite75; // 75 - Secondary white text
+ (NSColor *)deUIWhite80; // 80
+ (NSColor *)deUIWhite100; // 100 - White

#pragma mark - Origami UI - Asset Manager
+ (NSColor *)deAssetManagerBackground;
+ (NSColor *)deAssetManagerFooter;
+ (NSColor *)deAssetManagerAlternateRow;
+ (NSColor *)deAssetManagerDisplaySizeNormal;
+ (NSColor *)deAssetManagerDisplaySizeNotice;
+ (NSColor *)deAssetManagerDisplaySizeWarning;
+ (NSColor *)deAssetManagerToastSuccess;
+ (NSColor *)deAssetManagerToastWarning;
+ (NSColor *)deAssetManagerToastError;

#pragma mark - Origami UI - Component Store
+ (NSColor *)deSystemMakerCompletedGreen;

#pragma mark - Origami UI - Bottom HUD Status Bar
+ (NSColor *)deStatusBarBackground;
+ (NSColor *)deStatusBarBackgroundLightMode;
+ (NSColor *)deStatusBarBackgroundDarkMode;

#pragma mark - Usage Wash

+ (NSColor *)deWashLightest; // white
+ (NSColor *)deWashLightestLightMode;
+ (NSColor *)deWashLightestDarkMode;
+ (NSColor *)deWashLight;
+ (NSColor *)deWashLightLightMode;
+ (NSColor *)deWashLightDarkMode;
+ (NSColor *)deWash;
+ (NSColor *)deWashDark;

#pragma mark - deUIColors - Light/Dark mode

+ (NSColor *)deUIBlack15LightMode;
+ (NSColor *)deUIBlack15DarkMode;
+ (NSColor *)deUIBlack70LightMode;
+ (NSColor *)deUIBlack70DarkMode;
+ (NSColor *)deUIBlack85LightMode;
+ (NSColor *)deUIBlack85DarkMode;

+ (NSColor *)deUIWhite100LightMode;
+ (NSColor *)deUIWhite100DarkMode;

#pragma mark - Usage - Separators

+ (NSColor *)deSeparatorPrimary; // separators between primary panels

#pragma mark - Usage - Text

+ (NSColor *)deTextPrimary;
+ (NSColor *)deTextSecondary;
+ (NSColor *)deTextTertiary;
+ (NSColor *)deTextAccent; // selected blue state

+ (NSColor *)deGettingStartedSelection;
+ (NSColor *)dePillButtonBackground;

+ (NSColor *)fbeForeground;
+ (NSColor *)fbeForegroundDimmed;
+ (NSColor *)fbeAccentColor;
+ (NSColor *)fbeAccentColorLight;
+ (NSColor *)fbeBigSurBlueColor;
+ (NSColor *)fbePopoverBackground;
+ (NSColor *)fbeSelectionColor;

+ (NSColor *)fbeFocusColor;
+ (NSColor *)fbeSearchResultFocusColor;

+ (NSColor *)fbeTextFieldBorderColor;

+ (NSColor *)fbeDragSelectionColor;
+ (NSColor *)fbeInputDragHoveredColor;
+ (NSColor *)fbeInputDragColor;
+ (NSColor *)fbePortToolTipColor;

+ (NSColor *)fbeSecondaryAccentColor;

+ (NSColor *)fbeLoopColor;
+ (NSColor *)fbeLoopIndexColor;
+ (NSColor *)fbeLoopHighlightLightMode;
+ (NSColor *)fbeLoopHighlightDarkMode;

+ (NSColor *)fbeSolidBackground;

#pragma mark - Patches

+ (NSColor *)dePatchNormalTitle;
+ (NSColor *)dePatchNormalBackground;
+ (NSColor *)dePatchNormalBackgroundLowContrast;
+ (NSColor *)dePatchConsumerTitle;
+ (NSColor *)dePatchConsumerBackground;
+ (NSColor *)dePatchConsumerBackgroundLowContrast;
+ (NSColor *)dePatchConsumerPreview;
+ (NSColor *)dePatchConsumerDisabledTitle;
+ (NSColor *)dePatchConsumerDisabledBackground;
+ (NSColor *)dePatchConsumerDisabledBackgroundLowContrast;
+ (NSColor *)dePatchConsumerDisabledPreview;
+ (NSColor *)dePatchProducerTitle;
+ (NSColor *)dePatchProducerBackground;
+ (NSColor *)dePatchProducerBackgroundLowContrast;
+ (NSColor *)dePatchProducerPreview;
+ (NSColor *)dePatchLoopTitle;
+ (NSColor *)dePatchLoopBackground;
+ (NSColor *)dePatchLoopBackgroundLowContrast;
+ (NSColor *)dePatchDataTitle;
+ (NSColor *)dePatchDataBackground;
+ (NSColor *)dePatchDataBackgroundLowContrast;
+ (NSColor *)dePatchBuilderBackground;
+ (NSColor *)dePatchBuilderBackgroundLowContrast;

#pragma mark - Ports and Values

+ (NSColor *)dePatchPortTextColor;
+ (NSColor *)dePatchValueForeground;
+ (NSColor *)dePatchValueForegroundHovered;
+ (NSColor *)dePatchValueTextFieldColor;

+ (NSColor *)fbeNodeSubtitleTextColor;
+ (NSColor *)fbeNodeShadow;

+ (NSColor *)fbeGraphCommentTextColor;
+ (NSColor *)fbeGraphCommentEditingForegroundColor;
+ (NSColor *)fbeGraphCommentEditingBackgroundColor;

#pragma mark - Patch Editor UI

// Represents colors that are used to define AI/copilot content
+ (NSArray<NSColor *> *)deCopilotGradientColors;
+ (NSArray<NSColor *> *)deOrigamiAIGradientColorsWithAlpha:(CGFloat)alpha;
+ (NSColor *)deNormalPatchOutlineBorderColor;

#pragma mark - Patch Comments

+ (NSColor *)deGrayCommentColor;
+ (NSColor *)deBlueCommentColor;
+ (NSColor *)deGreenCommentColor;
+ (NSColor *)deOrangeCommentColor;
+ (NSColor *)deYellowCommentColor;
+ (NSColor *)dePurpleCommentColor;
+ (NSColor *)deRedCommentColor;

+ (NSColor *)fbeNodePortValueTextColor;
+ (NSColor *)fbeNodePortValueHoverBackground;
+ (NSColor *)fbeNodePortValueEditingColor;
+ (NSColor *)fbeNodePortValueEditingBackground;

#pragma mark - Connections

+ (NSColor *)deConnection;
+ (NSColor *)deConnectionDragging;
+ (NSColor *)deConnectionDraggingValid;
+ (NSColor *)deConnectionSelected;
+ (NSColor *)fbeConnectionLoopColor;
+ (NSColor *)fbeConnectionLoopSelected;
+ (NSColor *)fbeConnectionError;

+ (NSColor *)fbeSidebarBorderColor;
+ (NSColor *)fbeSidebarTextColor;

+ (NSColor *)fbeSidebarAccentColor;
+ (NSColor *)fbeSidebarSelectionColor;
+ (NSColor *)fbeSidebarShadowSelectionColor;
+ (NSColor *)fbeSidebarSelectionIconColor;
+ (NSColor *)fbeSidebarTextHighlighColor;

+ (NSColor *)fbeMenuIconTintColor;
+ (NSColor *)fbeSidebarIconPreviewTintColor;
+ (NSColor *)fbePatchIconPreviewTintColor;
+ (NSColor *)fbeExternalSystemPatchIconPreviewTintColor;
+ (NSColor *)fbeInsertLayerIconPreviewTintColor;

+ (NSColor *)fbePathBarBackground;
+ (NSColor *)fbePathBarTextColor;

// Patch Picker
+ (NSColor *)fbePatchPickerPopoverDivider;
+ (NSColor *)fbePatchPickerPopoverSearchInsertionColor;
+ (NSColor *)fbePatchPickerPopoverSidebarItemSelectedTextColor;
+ (NSColor *)fbePatchPickerPopoverOpenInDocsTextColor;

// Patch upgrade
+ (NSColor *)fbePatchUpgradeGrayLayerBackground;
+ (NSColor *)fbePatchUpgradeGrayLayerDividerColor;
+ (NSColor *)fbePatchUpgradeCurrentLabelColor;
+ (NSColor *)fbePatchUpgradeCurrentLabelTextColor;
+ (NSColor *)fbePatchUpgradeUpdateLabelColor;
+ (NSColor *)fbePatchUpgradeUpdateLabelTextColor;

+ (NSColor *)fbePortConfigurationPopoverTitleColor;
+ (NSColor *)fbePortConfigurationPopoverSubtitleColor;

// Canvas
+ (NSColor *)fbeCanvasDragSelectionColor;
+ (NSColor *)fbeCanvasGuideColor;
+ (NSColor *)fbeCanvasOverlayTextColor;
+ (NSColor *)fbeCanvasOverlayBackgroundColor;
+ (NSColor *)fbeCanvasOverlayStateConnectionLineColor;
+ (NSColor *)fbeCanvasLayerBorderColor;
+ (NSColor *)fbeCanvasFocusedLayerBorderColor;
+ (NSColor *)fbeCanvasMeasurementsColor;
+ (NSColor *)fbeCanvasStateName;
+ (NSColor *)fbeCanvasStateNameBackgroundActive;

// Welcome Window
+ (NSColor *)fbeWelcomeWindowVersionTextColor;

+ (NSColor *)fbeWelcomeWindowTemplateCellBorderColor;
+ (NSColor *)fbeWelcomeWindowTemplateCellDetailsTextColor;
+ (NSColor *)fbeWelcomeWindowComponentCellTitleColor;
+ (NSColor *)fbeWelcomeWindowComponentCellDetailsColor;
+ (NSColor *)fbeWelcomeWindowComponentCellSeparatorColor;

+ (NSColor *)fbeWelcomeWindowInstallButtonBackgroundLightMode;
+ (NSColor *)fbeWelcomeWindowInstallButtonBackgroundDarkMode;

// About Window
+ (NSColor *)fbeAboutWindowBackgroundColor;
+ (NSColor *)fbeAboutWindowGrayTextColor;
+ (NSColor *)fbeAboutWindowLinkTextColor;

// Systems Preference Pane
+ (NSColor *)fbeCategorySelectorBackingBoxColorLightMode;
+ (NSColor *)fbeCategorySelectorBackingBoxColorDarkMode;

+ (NSColor *)fbeCanvasGuideMainColor;

+ (NSColor *)fbeTransparentCheckerboardColor;

+ (NSColor *)fbeLocalComponentIconColor;

+ (NSColor *)fbeAlertColor;

+ (NSColor *)deSearchFieldBackground;
+ (NSColor *)deLayerSearchIcon;

// Component Info Popover
+ (NSColor *)deComponentInfoDetailsOutlineHeader;
+ (NSColor *)deComponentInfoRowCircleFill;
+ (NSColor *)deComponentInfoRowCircleSelectedFill;
+ (NSColor *)deComponentInfoRowCircleStroke;
+ (NSColor *)deComponentInfoRowCircleSelectedStroke;
+ (NSColor *)deComponentInfoRowText;

+ (NSColor *)dePatchColorNormalTextTruncationShadowColor;
+ (NSColor *)dePatchColorConsumerTextTruncationShadowColor;
+ (NSColor *)dePatchColorProducerTextTruncationShadowColor;
+ (NSColor *)dePatchColorLoopTextTruncationShadowColor;

#pragma mark - Pixelcloud

+ (NSColor *)dePxAddUserBtnBlueHover;
+ (NSColor *)dePxAddUserBtnBorderNormal;
+ (NSColor *)dePxAddUserBtnBorderSelected;
+ (NSColor *)dePxAddUserBtnDefaultState;
+ (NSColor *)dePxAddUserBtnGrayHover;
+ (NSColor *)dePxAddUserBtnNormalTint;
+ (NSColor *)dePxAddUserBtnSelectedState;
+ (NSColor *)dePxAddUserBtnSelectedTint;

+ (NSColor *)dePxUserOutline;
+ (NSColor *)dePxUserFillColor;
+ (NSColor *)dePxUserFontColor;
+ (NSColor *)dePxUserCellHighlight;

#pragma mark - Origami Color Picker

+ (NSColor *)deColorPickerKnobBorder;
+ (NSColor *)deColorPickerKnobShadow;
+ (NSColor *)deColorPickerBorder;

+ (NSColor *)deColorPickerEyeDropBorder;
+ (NSColor *)deColorPickerEyeDropGrid;
+ (NSColor *)deColorPickerEyeDropLabelBg;

+ (NSColor *)deColorPickerBgColor;

#pragma mark - Loop Indicator

+ (NSColor *)deLoopIndicatorBackgroundColor;
+ (NSColor *)deLoopIndicatorBorderColor;

#pragma mark - Dark mode helper

+ (BOOL)deIsDarkMode;

@end

NS_ASSUME_NONNULL_END
