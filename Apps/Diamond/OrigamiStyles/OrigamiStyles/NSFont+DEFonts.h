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

@interface NSFont (DEFonts)

+ (NSFont *)fbeNodeTitleFont;
+ (NSFont *)fbeNodeSubtitleFont;
+ (NSFont *)fbePatchPortFont;
+ (NSFont *)fbePatchFileNameFont;
+ (NSFont *)fbeNativePatchPortFont;
+ (NSFont *)fbeGraphCommentFont;

+ (NSFont *)fbeMenuTitleFont;

+ (NSFont *)fbeLayerTitleFont;
+ (NSFont *)fbeLayerDebugFont;
+ (NSFont *)fbeLayerPortFont;
+ (NSFont *)fbeLayerInteractionButtonFont;
+ (NSFont *)fbeLayerNavigationBarTitleFont;

+ (NSFont *)fbePathBarFont;

+ (NSFont *)fbePatchPickerPopoverSearchFieldFont;
+ (NSFont *)fbePatchPickerPopoverItemFont;
+ (NSFont *)fbePatchPickerPopoverSidebarItemHeaderFont;
+ (NSFont *)fbePatchPickerPopoverSidebarItemCategoryFont;
+ (NSFont *)fbePatchPickerPopoverSidebarItemMessageFont;
+ (NSFont *)fbePatchPickerPopoverSidebarItemShortcutFont;
+ (NSFont *)fbePatchPickerPopoverRecentItemHeaderFont;
+ (NSFont *)fbePatchPickerPopoverComponentStoreFont;
+ (NSFont *)fbePatchPickerPopoverToggleButtonTextFont;
+ (NSFont *)fbePatchPickerPopoverToggleButtonCircleTextSmallFont;
+ (NSFont *)fbePatchPickerPopoverToggleButtonCircleTextLargeFont;

+ (NSFont *)fbeLoopValuesPopoverTitleFont;
+ (NSFont *)fbeLoopValuesPopoverItemFont;

+ (NSFont *)fbeCanvasOverlayFont;
+ (NSFont *)fbeCanvasOverlayValueFont;
+ (NSFont *)fbeCanvasGuideFont;

+ (NSFont *)fbeRegularSystemControlFont;
+ (NSFont *)fbeBoldRegularSystemControlFont;
+ (NSFont *)fbeSmallSystemControlFont;

+ (NSFont *)fbeWelcomeWindowRecentTitleFont;
+ (NSFont *)fbeWelcomeWindowOpenFileFont;
+ (NSFont *)fbeWelcomeWindowRecentSubtitleFont;

// new welcome window
+ (NSFont *)fbeWelcomeWindowAppNameFont;
+ (NSFont *)fbeWelcomeWindowVersionFont;
+ (NSFont *)fbeWelcomeWindowSidebarSectionHeadingFont;
+ (NSFont *)fbeWelcomeWindowTabHeaderFont;
+ (NSFont *)fbeWelcomeWindowTemplatesTitleFont;
+ (NSFont *)fbeWelcomeWindowTemplatesDetailsFont;
+ (NSFont *)fbeWelcomeWindowInstallButtonFont;
+ (NSFont *)fbeWelcomeWindowComponentTitleFont;
+ (NSFont *)fbeWelcomeWindowComponentDetailsTitleFont;
+ (NSFont *)fbeWelcomeWindowComponentDetailsFont;

+ (NSFont *)fbePreferencesWindowTitleFont;

+ (NSFont *)fbeAboutWindowVersionNumberFont;
+ (NSFont *)fbeAboutWindowFooterTextFont;

+ (NSFont *)fbeRecordingSettingsFont;
+ (NSFont *)fbeRecordingAdvancedSettingsFont;
+ (NSFont *)fbeRecordingCountdownNumberFont;
+ (NSFont *)fbeRecordingCountdownMessageFont;
+ (NSFont *)fbeRecordingCountdownKeyFont;
+ (NSFont *)fbeRecordingReviewButtonFont;

+ (NSFont *)fbeEditorStatusMessageFont;

+ (NSFont *)fbeMonospaceJSONFont;
+ (NSFont *)fbeValuePopoverIndexFont;

+ (NSFont *)fbeComponentCreationTitleFont;
+ (NSFont *)fbeComponentCreationDefaultTextFont;
+ (NSFont *)fbeComponentCreationErrorTextFont;

+ (NSFont *)fbeDeviceHeaderFont;
+ (NSFont *)fbeDeviceInfoHeaderFont;

+ (NSFont *)fbeSummaryUpdateTitleRow;

+ (NSFont *)fbePillButtonFont;

// Component Details View
+ (NSFont *)fbeWelcomeWindowComponentDetailsInfoTitleFont;
+ (NSFont *)fbeWelcomeWindowComponentDetailsInfoKeyFont;
+ (NSFont *)fbeWelcomeWindowComponentDetailsInfoValueFont;
+ (NSFont *)fbeWelcomeWindowComponentDetailsReleaseNotes;

// HTML
+ (NSFont *)fbeHTMLH1Font;
+ (NSFont *)fbeHTMLH2Font;
+ (NSFont *)fbeHTMLH3Font;

// Package Preferences
+ (NSFont *)fbePackageRowNameFont;
+ (NSFont *)fbePackageRowSubtextFont;

- (CGFloat)originOffsetToPositionBaseline;
- (CGFloat)originOffsetToCenterTextXHeight;
- (CGFloat)originOffsetToCenterTextCapHeight;

// Component Info Popover
+ (NSFont *)fbeComponentInfoDetachedTitle;

// Asset Manager
+ (NSFont *)fbeAssetManagerTotalDocumentSizeText;
+ (NSFont *)fbeAssetManagerFooterInfoText;
+ (NSFont *)fbeAssetManagerListing;
+ (NSFont *)fbeAssetManagerListingTitle;
+ (NSFont *)fbeAssetManagerDetailsTitle;
+ (NSFont *)fbeAssetManagerDetailsSectionTitle;
+ (NSFont *)fbeAssetManagerDetailsFileItem;
+ (NSFont *)fbeAssetManagerToast;

// Component Store
+ (NSFont *)fbeSystemMakerField;
+ (NSFont *)fbeComponentStoreHeaderFont;
+ (NSFont *)fbeComponentStoreSubHeaderFont;

// Component Unlink Banner
+ (NSFont *)fbeComponentUnlinkBanner;
+ (NSFont *)fbeComponentUnlinkBannerBold;

// DETextFieldViewController
+ (NSFont *)fbeTextFieldView;

@end

#define CACHED_FONT_INFO(__initializer__)                                                                              \
  static CGFloat originOffsetToPositionBaseline;                                                                       \
  static CGRect boundingRect;                                                                                          \
  static dispatch_once_t onceToken;                                                                                    \
  dispatch_once(&onceToken, ^{                                                                                         \
    NSFont *f = __initializer__;                                                                                       \
    boundingRect = f.boundingRectForFont;                                                                              \
    originOffsetToPositionBaseline = f.originOffsetToPositionBaseline;                                                 \
  });

// This version takes the slow things as parameters
inline static CGRect frameToPlaceTextBaselineAtPointFast(CGFloat originOffsetToPositionBaseline,
                                                         CGRect boundingRect,
                                                         CGPoint origin,
                                                         CGFloat width)
{
  return (CGRect) {
    .origin.x = floor(origin.x),
    .origin.y = floor(origin.y + originOffsetToPositionBaseline),
    .size.width = ceil(width),
    .size.height = ceil(boundingRect.size.height),
  };
}

inline static CGRect frameToPlacePortTextBaselineAtPoint(CGPoint origin, CGFloat width)
{
  CACHED_FONT_INFO([NSFont fbePatchPortFont]);
  return frameToPlaceTextBaselineAtPointFast(originOffsetToPositionBaseline, boundingRect, origin, width);
}

inline static CGRect frameToPlaceLayerPortTextBaselineAtPoint(CGPoint origin, CGFloat width)
{
  CACHED_FONT_INFO([NSFont fbeLayerPortFont]);
  return frameToPlaceTextBaselineAtPointFast(originOffsetToPositionBaseline, boundingRect, origin, width);
}

inline static CGRect frameToPlacePatchTitleTextBaselineAtPoint(CGPoint origin, CGFloat width)
{
  CACHED_FONT_INFO([NSFont fbeNodeTitleFont]);
  return frameToPlaceTextBaselineAtPointFast(originOffsetToPositionBaseline, boundingRect, origin, width);
}

inline static CGRect frameToPlacePatchSubtitleTextBaselineAtPoint(CGPoint origin, CGFloat width)
{
  CACHED_FONT_INFO([NSFont fbeNodeSubtitleFont]);
  return frameToPlaceTextBaselineAtPointFast(originOffsetToPositionBaseline, boundingRect, origin, width);
}

inline static CGRect frameToPlaceLayerTitleTextBaselineAtPoint(CGPoint origin, CGFloat width)
{
  CACHED_FONT_INFO([NSFont fbeLayerTitleFont]);
  return frameToPlaceTextBaselineAtPointFast(originOffsetToPositionBaseline, boundingRect, origin, width);
}

inline static CGRect frameToPlaceTextBaselineAtPointSlowDoNotUse(NSFont *f, CGPoint origin, CGFloat width)
{
  return frameToPlaceTextBaselineAtPointFast(f.originOffsetToPositionBaseline, f.boundingRectForFont, origin, width);
}

NS_ASSUME_NONNULL_END
