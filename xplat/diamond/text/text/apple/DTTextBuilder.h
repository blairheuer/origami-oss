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

#include <string>

#include <CoreGraphics/CoreGraphics.h>
#include <Foundation/Foundation.h>

#include <Common/DPlatformDefines.h>
#include <diamond/foundation/text_attributes.h>
#include <diamond/foundation/text_settings.h>

#include "DTAttributes.h"

extern const CGFloat kDTTextAutoCharacterSpacingSentinelValue;

// We need to use a custom strikethrough attribute key name because from
// iOS15+, strikethrough are supported. But we cannot use the native
// strikethrough because we manipulate the text position, which causes the
// strikethrough to be misaligned.
extern NSAttributedStringKey const DEStrikethroughStyleAttributeName;

@protocol DTTextBuilderDelegate;

using DTTextSizingResult = struct {
  CGRect boundingRect = CGRectZero;
  id coreTextFrame = nil;
  CGRect inputRectUsedForSizing = CGRectZero;
  CGFloat renderingTopOffset = 0.0;
  CGFloat insetFromTopToCapHeight = 0.0;
  CGFloat insetFromTopToBaseline = 0.0;
};

using DTTextMeasurement = struct {
  CGFloat width = 0.0;
  CGFloat height = 0.0;
  CGFloat paddingNeededAboveCapHeight = 0.0;
  CGFloat paddingNeededBelowBaseline = 0.0;
};

@interface DTTextBuilder : NSObject

// Applies the text settings
- (void)applyTextSettings:(const diamond::engine::TextSettings&)textSettings;

// Inputs
- (void)setText:(const std::string&)text;
- (void)setTextAttributes:
    (const diamond::engine::TextAttributes&)textAttributes;

@property(nonatomic, readwrite, copy) NSString* fontName;
@property(nonatomic, readwrite, copy) NSString* platformName;
@property(nonatomic, readwrite, assign) CGFloat fontSize;
@property(nonatomic, readwrite, strong) DRColor* color;
@property(nonatomic, readwrite, strong) DRColor* bgColor;
@property(nonatomic, readwrite, strong) DRColor* strokeColor;
@property(nonatomic, readwrite, assign) CGFloat strokeWidth;
@property(nonatomic, readwrite, assign) NSTextAlignment alignment;
@property(nonatomic, readwrite, assign) NSLineBreakMode lineBreakMode;
@property(nonatomic, readwrite, assign) CGFloat characterSpacing;
@property(nonatomic, readwrite, assign) CGFloat lineHeight;
@property(nonatomic, readwrite, assign) CGFloat paragraphSpacing;
@property(nonatomic, readwrite, assign) NSUnderlineStyle underlineStyle;
@property(nonatomic, readwrite, assign) NSUnderlineStyle strikeThroughStyle;
@property(nonatomic, readwrite, assign) DTTextTransform textTransformation;
@property(nonatomic, readwrite, assign) BOOL skipTextTransform;

// Outputs
@property(nonatomic, readonly, strong) NSAttributedString* attributedString;
@property(nonatomic, readonly, assign)
    CGFloat defaultLineHeight; // Device-agnostic line height
@property(nonatomic, readonly, assign)
    CGFloat naturalLineHeight; // Device-specific line height
@property(nonatomic, readonly, assign)
    CGFloat capHeight; // Device-specific cap height
@property(nonatomic, readwrite, weak) id<DTTextBuilderDelegate> delegate;

- (CGRect)boundingRectWithSize:(CGSize)size;

- (DTTextMeasurement)measureFromCapHeightToBaselineWithSize:(CGSize)size;

- (DTTextSizingResult)layoutWithSize:(CGSize)size;

+ (DTTextSizingResult)layoutAttributedString:(NSAttributedString*)string
                                    withSize:(CGSize)size
                                  lineHeight:(CGFloat)lineHeight
                           defaultLineHeight:(CGFloat)defaultLineHeight
                           naturalLineHeight:(CGFloat)naturalLineHeight
                                   capHeight:(CGFloat)capHeight
               shouldHalveVerticalAdjustment:(BOOL)shouldHalveVerticalAdjustment
                          cachedSizingResult:
                              (DTTextSizingResult)cachedSizingResult;

@end

@protocol DTTextBuilderDelegate<NSObject>
- (void)textBuilderDidInvalidate:(DTTextBuilder*)textBuilder;
@end
