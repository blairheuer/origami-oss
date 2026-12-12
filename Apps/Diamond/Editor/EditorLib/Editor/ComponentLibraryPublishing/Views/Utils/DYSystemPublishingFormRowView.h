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

#import <Foundation/Foundation.h>

#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYLabel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DDefines.h>

typedef NS_ENUM(NSUInteger, DYSystemPublishingFormRowViewType) {
  DYSystemPublishingFormRowViewTypeTextField,
  DYSystemPublishingFormRowViewTypeTextView,
  DYSystemPublishingFormRowViewTypeImagePicker,
  DYSystemPublishingFormRowViewTypeDropdown,
};

static const CGFloat kDYSystemPublishingFormRowTitleWidth = 178.;
static const CGFloat kDYSystemPublishingFormRowTitleHeight = 16.;
static const CGFloat kDYSystemPublishingFormRowViewTitleToFieldSpacerWidth = 14.;
static const CGFloat kDYSystemPublishingFormRowTextViewViewHeight = 46.;
static const CGFloat kDYSystemPublishingFormRowTextViewViewHeightExternal = 189.;
static const CGFloat kDYSystemPublishingFormRowImagePickerViewSize = 44.;

static const CGFloat kDYFieldWidth = 374.;
static const CGFloat kDYFieldHeight = 28.;
static const CGFloat kDYTextFieldViewHeight = 32.;
static const CGFloat kDYTextViewTitleLabelTop = 3.;
static const CGFloat kDYImagePickerTitleLabelTop = 6.;
static const CGFloat kDYImageUploadViewWidth = 160.;
static const CGFloat kDYRecommendedSizeHeight = 16.;

NS_ASSUME_NONNULL_BEGIN

/**
 * This view will hold each individual form row including label, spacer and field
 */
@interface DYSystemPublishingFormRowView : DYContainerView <DYAutoSizableView>
- (instancetype)initWithLabel:(NSString *)label type:(DYSystemPublishingFormRowViewType)type NS_DESIGNATED_INITIALIZER;

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, assign) DYSystemPublishingFormRowViewType type;
- (void)setLabelSize:(CGSize)size;
- (void)setTextAlignment:(NSTextAlignment)alignment;

@end

NS_ASSUME_NONNULL_END
