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
#import <DYDesktop/DYContainerView.h>
#import <Model/DETextStyleConfigModel.h>
#import <RendererBase/DRImage.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEComparisonContentType) {
  DEComparisonContentPatch,
  DEComparisonContentLayer,
  DEComparisonContentStyle,
};

/**
 This view is used to visually compare the current component in the doc with the updated version that will replace it
*/
@interface DEPatchUpgradeComparisonView : DYContainerView

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

- (void)setBackgroundLayerForType:(DEComparisonContentType)type;
- (void)clearComparisonView;

// used to set an image of the current patch in the document on the left side of the comparison view
- (void)setCurrentImage:(nullable DRImage *)current;
// used to set an image of the updated patch on the right side of the comparison view
- (void)setUpdateImage:(nullable DRImage *)update;
// used to set an image of the current patch in the document on the left side of the comparison view
- (void)setCurrentPatch:(nullable NSImage *)current;
// used to set an image of the updated patch on the right side of the comparison view
- (void)setUpdatePatch:(nullable NSImage *)update;
// used to set a square with the specified color on the left side of the comparison view
- (void)setCurrentColor:(nullable NSColor *)color;
// used to set a square with the specified color on the right side of the comparison view
- (void)setUpdateColor:(nullable NSColor *)color;
// used to show a preview of the text style on the left side of the comparison view
- (void)setCurrentTextStyle:(nullable DETextStyleConfigModel *)textStyle;
// used to show a preview of the text style on the right side of the comparison view
- (void)setUpdateTextStyle:(nullable DETextStyleConfigModel *)textStyle;

@end

NS_ASSUME_NONNULL_END
