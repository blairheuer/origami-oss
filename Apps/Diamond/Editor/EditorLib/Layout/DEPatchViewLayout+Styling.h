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
#import <EditorLib/DEPatchViewLayout.h>

NS_ASSUME_NONNULL_BEGIN

extern const CGFloat kPatchComponentSpacingAbovePorts;

/**
 * DEPatchViewLayout uses text measurements to measure bounds, which requires
 * text formatting. These styles are relevant to the text in patches, and should
 * only be relevant for DEPatchViewLayout.
 */
@interface DEPatchViewLayout (Styling)

+ (NSTextAlignment)commentTextFieldAlignment;
+ (NSLineBreakMode)commentTextFieldLineBreakMode;
+ (NSFont *)commentTextFieldFont;
+ (NSColor *)commentTextFieldTextColor;
+ (NSDictionary<NSAttributedStringKey, id> *)commentTextFieldAttributes;

+ (NSFont *)mediaAssetNameFont;
+ (NSColor *)mediaAssetNameTextColor;
+ (NSDictionary<NSAttributedStringKey, id> *)mediaAssetNameAttributes;

+ (NSFont *)debugTextFont;
+ (NSColor *)debugTextColor;
+ (NSDictionary<NSAttributedStringKey, id> *)debugTextAttributes;

+ (NSFont *)mediaAssetFileNameFont;
+ (NSColor *)mediaAssetFileNameColor;
+ (NSDictionary<NSAttributedStringKey, id> *)mediaAssetFileNameAttributes;

+ (NSTextAlignment)defaultTitleAlignment;
+ (NSLineBreakMode)defaultTitleLineBreakMode;
+ (NSFont *)defaultTitleFont;
+ (NSColor *)defaultTitleTextColor;
+ (NSDictionary<NSAttributedStringKey, id> *)defaultTitleAttributes;

+ (NSTextAlignment)defaultSubtitleAlignment;
+ (NSLineBreakMode)defaultSubtitleLineBreakMode;
+ (NSFont *)defaultSubtitleFont;
+ (NSColor *)defaultSubtitleTextColor;
+ (NSDictionary<NSAttributedStringKey, id> *)defaultSubtitleAttributes;

@end

NS_ASSUME_NONNULL_END
