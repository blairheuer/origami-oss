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

#import "NSFont+DEFonts.h"

#if __MAC_OS_X_VERSION_MAX_ALLOWED >= 101100

#define DEFontWeightUltraLight NSFontWeightUltraLight
#define DEFontWeightThin NSFontWeightThin
#define DEFontWeightLight NSFontWeightLight
#define DEFontWeightRegular NSFontWeightRegular
#define DEFontWeightMedium NSFontWeightMedium
#define DEFontWeightSemibold NSFontWeightSemibold
#define DEFontWeightBold NSFontWeightBold
#define DEFontWeightHeavy NSFontWeightHeavy
#define DEFontWeightBlack NSFontWeightBlack

#else

// This API is actually there and works on earlier version of OS X, but isn't available yet.

const CGFloat DEFontWeightUltraLight = -0.80000001192092896;
const CGFloat DEFontWeightThin = -0.60000002384185791;
const CGFloat DEFontWeightLight = -0.40000000596046448;
const CGFloat DEFontWeightRegular = 0;
const CGFloat DEFontWeightMedium = 0.23000000417232513;
const CGFloat DEFontWeightSemibold = 0.30000001192092896;
const CGFloat DEFontWeightBold = 0.40000000596046448;
const CGFloat DEFontWeightHeavy = 0.56000000238418579;
const CGFloat DEFontWeightBlack = 0.62000000476837158;

@interface NSFont (DEFonts_10_11_Compatibility)

+ (NSFont *)systemFontOfSize:(CGFloat)fontSize weight:(CGFloat)weight;

@end

#endif

@implementation NSFont (DEFonts)

+ (NSFont *)de_fontOfSize:(CGFloat)size weight:(CGFloat)weight
{
  return [self systemFontOfSize:size weight:weight];
}

+ (NSFont *)de_lightFontOfSize:(CGFloat)size
{
  return [self de_fontOfSize:size weight:DEFontWeightLight];
  // return [self fontWithName:@"HelveticaNeue-Light" size: size];
}

+ (NSFont *)de_regularFontOfSize:(CGFloat)size
{
  return [self de_fontOfSize:size weight:DEFontWeightRegular];
  // return [self fontWithName:@"HelveticaNeue" size: size];
}

+ (NSFont *)de_mediumFontOfSize:(CGFloat)size
{
  return [self de_fontOfSize:size weight:DEFontWeightMedium];
  // return [self fontWithName:@"HelveticaNeue-Medium" size: size];
}

+ (NSFont *)de_boldFontOfSize:(CGFloat)size
{
  return [self de_fontOfSize:size weight:DEFontWeightBold];
  // return [self fontWithName:@"HelveticaNeue-Bold" size: size];
}

#pragma mark - Specifics

+ (NSFont *)fbeNodeTitleFont
{
  return [self de_boldFontOfSize:10];
}

+ (NSFont *)fbeGraphCommentFont
{
  return [self de_lightFontOfSize:10];
}

+ (NSFont *)fbeNodeSubtitleFont
{
  return [self de_boldFontOfSize:9];
}

+ (NSFont *)fbePatchPortFont
{
  return [self de_mediumFontOfSize:9];
}

+ (NSFont *)fbePatchFileNameFont
{
  return [self de_lightFontOfSize:6];
}

+ (NSFont *)fbeNativePatchPortFont
{
  return [self de_fontOfSize:9 weight:NSFontWeightSemibold];
}

+ (NSFont *)fbeLayerTitleFont
{
  return [self de_regularFontOfSize:13];
}

+ (NSFont *)fbeLayerDebugFont
{
  return [self de_mediumFontOfSize:12];
}

+ (NSFont *)fbeLayerPortFont
{
  return [NSFont de_regularFontOfSize:12];
}

+ (NSFont *)fbeLayerInteractionButtonFont
{
  return [self de_boldFontOfSize:9];
}

+ (NSFont *)fbeLayerNavigationBarTitleFont
{
  return [NSFont systemFontOfSize:13 weight:DEFontWeightSemibold];
}

+ (NSFont *)fbePathBarFont
{
  return [self de_mediumFontOfSize:14.5];
}

+ (NSFont *)fbeTextFieldView
{
  return [NSFont de_regularFontOfSize:15];
}

+ (NSFont *)fbePatchPickerPopoverSearchFieldFont
{
  return [self de_lightFontOfSize:16.0];
}

+ (NSFont *)fbePatchPickerPopoverItemFont
{
  return [self de_regularFontOfSize:12.0];
}

+ (NSFont *)fbePatchPickerPopoverSidebarItemHeaderFont
{
  return [self de_mediumFontOfSize:11.0];
}

+ (NSFont *)fbePatchPickerPopoverSidebarItemCategoryFont
{
  return [self de_boldFontOfSize:11.0];
}

+ (NSFont *)fbePatchPickerPopoverSidebarItemMessageFont
{
  return [self de_regularFontOfSize:12.0];
}

+ (NSFont *)fbePatchPickerPopoverSidebarItemShortcutFont
{
  return [self de_mediumFontOfSize:12.0];
}

+ (NSFont *)fbePatchPickerPopoverRecentItemHeaderFont
{
  return [self de_regularFontOfSize:12.0];
}

+ (NSFont *)fbePatchPickerPopoverComponentStoreFont
{
  return [self de_mediumFontOfSize:12.0];
}

+ (NSFont *)fbePatchPickerPopoverToggleButtonTextFont
{
  return [self de_regularFontOfSize:11.0];
}

+ (NSFont *)fbePatchPickerPopoverToggleButtonCircleTextSmallFont
{
  return [self de_regularFontOfSize:7.0];
}

+ (NSFont *)fbePatchPickerPopoverToggleButtonCircleTextLargeFont
{
  return [self de_regularFontOfSize:9.0];
}

+ (NSFont *)fbeLoopValuesPopoverTitleFont
{
  return [self de_lightFontOfSize:12.0];
}

+ (NSFont *)fbeLoopValuesPopoverItemFont
{
  return [self de_regularFontOfSize:12.0];
}

+ (NSFont *)fbeCanvasOverlayFont
{
  return [self de_regularFontOfSize:11.0];
}

+ (NSFont *)fbeCanvasOverlayValueFont
{
  return [self de_boldFontOfSize:11.0];
}

+ (NSFont *)fbeCanvasGuideFont
{
  return [self de_regularFontOfSize:12.0];
}

+ (NSFont *)fbeRegularSystemControlFont
{
  return [self systemFontOfSize:[self systemFontSizeForControlSize:NSControlSizeRegular]];
}

+ (NSFont *)fbeBoldRegularSystemControlFont
{
  return [self boldSystemFontOfSize:[self systemFontSizeForControlSize:NSControlSizeRegular]];
}

+ (NSFont *)fbeSmallSystemControlFont
{
  return [self systemFontOfSize:[self systemFontSizeForControlSize:NSControlSizeSmall]];
}

+ (NSFont *)fbeMenuTitleFont
{
  return [self de_regularFontOfSize:12];
}

+ (NSFont *)fbeWelcomeWindowRecentTitleFont
{
  return [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
}

+ (NSFont *)fbeWelcomeWindowOpenFileFont
{
  return [NSFont systemFontOfSize:13 weight:NSFontWeightBold];
}

+ (NSFont *)fbeWelcomeWindowRecentSubtitleFont
{
  return [NSFont systemFontOfSize:12];
}

+ (NSFont *)fbeWelcomeWindowAppNameFont
{
  return [self systemFontOfSize:24 weight:NSFontWeightSemibold];
}

+ (NSFont *)fbeWelcomeWindowVersionFont
{
  return [self systemFontOfSize:12 weight:NSFontWeightRegular];
}

+ (NSFont *)fbeWelcomeWindowSidebarSectionHeadingFont
{
  return [self systemFontOfSize:12 weight:NSFontWeightMedium];
}

+ (NSFont *)fbeWelcomeWindowTabHeaderFont
{
  return [NSFont systemFontOfSize:26 weight:NSFontWeightBold];
}

+ (NSFont *)fbeWelcomeWindowTemplatesTitleFont
{
  return [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
}

+ (NSFont *)fbeWelcomeWindowTemplatesDetailsFont
{
  return [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
}

+ (nonnull NSFont *)fbeWelcomeWindowInstallButtonFont
{
  return [NSFont systemFontOfSize:11 weight:NSFontWeightBold];
}

+ (NSFont *)fbeWelcomeWindowComponentTitleFont
{
  return [NSFont systemFontOfSize:14 weight:NSFontWeightRegular];
}

+ (NSFont *)fbeWelcomeWindowComponentDetailsTitleFont
{
  return [NSFont systemFontOfSize:17 weight:NSFontWeightBold];
}

+ (NSFont *)fbeWelcomeWindowComponentDetailsFont
{
  return [NSFont systemFontOfSize:13 weight:NSFontWeightRegular];
}

+ (NSFont *)fbePreferencesWindowTitleFont
{
  return [self systemFontOfSize:12];
}

+ (NSFont *)fbeAboutWindowVersionNumberFont
{
  return [self systemFontOfSize:14 weight:NSFontWeightLight];
}

+ (NSFont *)fbeAboutWindowFooterTextFont
{
  return [self systemFontOfSize:11 weight:NSFontWeightLight];
}

+ (NSFont *)fbeRecordingSettingsFont
{
  return [self systemFontOfSize:13];
}

+ (NSFont *)fbeRecordingAdvancedSettingsFont
{
  return [self systemFontOfSize:10];
}

+ (NSFont *)fbeRecordingCountdownNumberFont
{
  return [self systemFontOfSize:60 weight:NSFontWeightLight];
}

+ (NSFont *)fbeRecordingCountdownMessageFont
{
  return [NSFont systemFontOfSize:22 weight:NSFontWeightLight];
}

+ (NSFont *)fbeRecordingCountdownKeyFont
{
  return [NSFont systemFontOfSize:22 weight:NSFontWeightMedium];
}

+ (NSFont *)fbeRecordingReviewButtonFont
{
  return [NSFont systemFontOfSize:13];
}

+ (NSFont *)fbeEditorStatusMessageFont
{
  return [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
}

+ (NSFont *)fbeMonospaceJSONFont
{
  return [NSFont fontWithName:@"Menlo Regular" size:12.] ?: [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
}

+ (NSFont *)fbeValuePopoverIndexFont
{
  return [NSFont monospacedSystemFontOfSize:12. weight:NSFontWeightRegular];
}

#pragma mark - Create Component Dialog

+ (NSFont *)fbeComponentCreationTitleFont
{
  return [NSFont systemFontOfSize:16.0 weight:DEFontWeightBold];
}

+ (NSFont *)fbeComponentCreationDefaultTextFont
{
  return [NSFont systemFontOfSize:12.0 weight:DEFontWeightRegular];
}

+ (NSFont *)fbeComponentCreationErrorTextFont
{
  return [NSFont systemFontOfSize:10.0 weight:DEFontWeightRegular];
}

+ (NSFont *)fbePillButtonFont
{
  return [NSFont systemFontOfSize:13 weight:DEFontWeightSemibold];
}

#pragma mark - Device Header

+ (NSFont *)fbeDeviceHeaderFont
{
  return [self de_boldFontOfSize:12];
}

+ (NSFont *)fbeDeviceInfoHeaderFont
{
  return [self de_lightFontOfSize:12];
}

#pragma mark - Component Details View

+ (NSFont *)fbeWelcomeWindowComponentDetailsInfoTitleFont
{
  return [self de_boldFontOfSize:15];
}

+ (NSFont *)fbeWelcomeWindowComponentDetailsInfoKeyFont
{
  return [self de_regularFontOfSize:11];
}

+ (NSFont *)fbeWelcomeWindowComponentDetailsInfoValueFont
{
  return [self de_boldFontOfSize:11];
}

+ (NSFont *)fbeWelcomeWindowComponentDetailsReleaseNotes
{
  return [self de_regularFontOfSize:12];
}

#pragma mark - HTML Modificaitons

+ (NSFont *)fbeHTMLH1Font
{
  return [self de_boldFontOfSize:17];
}

+ (NSFont *)fbeHTMLH2Font
{
  return [self de_boldFontOfSize:13];
}

+ (NSFont *)fbeHTMLH3Font
{
  return [self de_mediumFontOfSize:13];
}

#pragma mark - Packages Preference View

+ (NSFont *)fbePackageRowNameFont
{
  return [self de_mediumFontOfSize:13];
}

+ (NSFont *)fbePackageRowSubtextFont
{
  return [self de_lightFontOfSize:11];
}

#pragma mark - Offsets

- (CGFloat)originOffsetToCenterTextXHeight
{
  return -self.descender - CGRectGetMaxY(self.boundingRectForFont) + self.xHeight / 2;
}

- (CGFloat)originOffsetToCenterTextCapHeight
{
  return -self.descender - CGRectGetMaxY(self.boundingRectForFont) + self.capHeight / 2;
}

- (CGFloat)originOffsetToPositionBaseline
{
  return -self.descender - CGRectGetMaxY(self.boundingRectForFont);
}

#pragma mark - System Maker Upgrade Summary

+ (NSFont *)fbeSummaryUpdateTitleRow
{
  return [self de_regularFontOfSize:13];
}

#pragma mark - Component Info Popover

+ (NSFont *)fbeComponentInfoDetachedTitle
{
  return [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
}

#pragma mark - Asset Manager

+ (NSFont *)fbeAssetManagerTotalDocumentSizeText
{
  return [NSFont de_boldFontOfSize:17];
}

+ (NSFont *)fbeAssetManagerFooterInfoText
{
  return [self de_regularFontOfSize:11.0];
}

+ (NSFont *)fbeAssetManagerListing
{
  return [self de_regularFontOfSize:12];
}

+ (NSFont *)fbeAssetManagerListingTitle
{
  return [self de_fontOfSize:10 weight:NSFontWeightSemibold];
}

+ (NSFont *)fbeAssetManagerDetailsTitle
{
  return [self de_fontOfSize:13 weight:NSFontWeightBold];
}

+ (NSFont *)fbeAssetManagerDetailsSectionTitle
{
  return [self de_fontOfSize:11 weight:NSFontWeightSemibold];
}

+ (NSFont *)fbeAssetManagerDetailsFileItem
{
  return [self de_fontOfSize:10 weight:NSFontWeightMedium];
}

+ (NSFont *)fbeAssetManagerToast
{
  return [self de_fontOfSize:11 weight:NSFontWeightMedium];
}

+ (NSFont *)fbeSystemMakerField
{
  return [self de_fontOfSize:12 weight:NSFontWeightRegular];
}

+ (NSFont *)fbeComponentUnlinkBanner
{
  return [NSFont de_regularFontOfSize:12];
}

+ (NSFont *)fbeComponentUnlinkBannerBold
{
  return [NSFont de_boldFontOfSize:12];
}

+ (NSFont *)fbeComponentStoreHeaderFont
{
  return [NSFont de_boldFontOfSize:26];
}

+ (NSFont *)fbeComponentStoreSubHeaderFont
{
  return [NSFont de_lightFontOfSize:12];
}

@end
