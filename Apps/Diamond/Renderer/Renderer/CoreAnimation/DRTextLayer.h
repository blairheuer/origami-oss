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
#import <QuartzCore/QuartzCore.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Common/DPlatformDefines.h>
#import <Renderer/DRCALayer.h>
#import <diamond/foundation/render_layer.h>

typedef NS_ENUM(NSUInteger, DRTextVerticalAlignment) {
  DRTextVerticalAlignmentTop,
  DRTextVerticalAlignmentMiddle,
  DRTextVerticalAlignmentBottom,
};

@interface DRTextLayer : DRCALayer

@property (nonatomic, readwrite, assign) diamond::engine::TextSettings textSettings;

// Inputs without using textSettings / textAttributes
- (void)setText:(const std::string &)text;
@property (nonatomic, readwrite, copy) NSString *fontName;
@property (nonatomic, readwrite, assign) CGFloat fontSize;
@property (nonatomic, readwrite, assign) CGFloat characterSpacing;
@property (nonatomic, readwrite, assign) CGFloat lineHeight;

@property (nonatomic, readwrite, copy) NSString *platformName;

@property (nonatomic, readwrite, strong) DRColor *color;
@property (nonatomic, readwrite, strong) DRColor *bgColor;
@property (nonatomic, readwrite, strong) DRColor *strokeColor;
@property (nonatomic, readwrite, assign) CGFloat strokeWidth;

/// When YES, all text rendering is handled by gradient sublayers (background, fill, stroke)
/// instead of drawInContext. This is enabled when ANY of the three text properties
/// (foreground, stroke, background) uses a gradient.
@property (nonatomic, readwrite, assign) BOOL gradientMode;

@property (nonatomic, readwrite, strong) CALayer<DRCALayerStorageProtocol> *dr_backgroundLayer;
@property (nonatomic, readwrite, strong) CALayer<DRCALayerStorageProtocol> *dr_fillLayer;
@property (nonatomic, readwrite, strong) CALayer<DRCALayerStorageProtocol> *dr_strokeLayer;

@property (nonatomic, readwrite, assign) NSTextAlignment alignment;
@property (nonatomic, readwrite, assign) DRTextVerticalAlignment verticalAlignment;

- (CGRect)boundingRectWithSize:(CGSize)size;

- (DEEdgeInsets)insetsToCapHeightAndBaseline;

// Gradient text bitmap creation methods
- (CGImageRef)createTextMaskImageWithSize:(CGSize)size scale:(CGFloat)scale CF_RETURNS_RETAINED;
- (CGImageRef)createTextFillImageWithSize:(CGSize)size scale:(CGFloat)scale CF_RETURNS_RETAINED;
- (CGImageRef)createTextStrokeImageWithSize:(CGSize)size scale:(CGFloat)scale CF_RETURNS_RETAINED;
- (CGImageRef)createTextStrokeMaskImageWithSize:(CGSize)size scale:(CGFloat)scale CF_RETURNS_RETAINED;

@end
