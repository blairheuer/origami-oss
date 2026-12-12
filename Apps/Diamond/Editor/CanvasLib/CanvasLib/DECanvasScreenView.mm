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

#import "DECanvasScreenView.h"

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DELayerUtils.h>

#import "DECanvasResponder.h"

@implementation DECanvasScreenView {
  CALayer *_borderLayer;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.wantsLayer = YES;
    self.layer.masksToBounds = NO;

    _borderLayer = [CALayer layer];
    [_borderLayer de_disableActions];
    [self.layer addSublayer:_borderLayer];

    self.layer.backgroundColor = [NSColor fbeTransparentCheckerboardColor].CGColor;
  }
  return self;
}

- (void)layout
{
  [super layout];

  // Render the border outside the frame so that it does not cover the state.
  _borderLayer.frame = DEEdgeInsetsInsetRect(self.bounds, DEEdgeInsetsMakeWithSameInset(-_borderWidth));
  _borderLayer.borderWidth = _borderWidth;
  _borderLayer.borderColor = _borderColor.CGColor;
}

- (void)setBorderColor:(NSColor *)borderColor
{
  DSetterReturnIfEqualObjects(_borderColor, borderColor);
  _borderColor = borderColor;
  [self setNeedsLayout];
}

- (void)setBorderWidth:(CGFloat)borderWidth
{
  DSetterReturnIfSameValue(_borderWidth, borderWidth);
  _borderWidth = borderWidth;
  [self setNeedsLayout];
}

+ (BOOL)acceptsDraggedImages
{
  return YES;
}

- (void)acceptDraggedImages:(NSArray *)filesToImport atPoint:(NSPoint)point
{
  [self.canvasResponder canvasState:self.stateIdentifier
                 addedResourceFiles:filesToImport
                               type:DEValueType::IMAGE
                           position:point];
}

+ (BOOL)acceptsDraggedVideos
{
  return YES;
}

- (void)acceptDraggedVideos:(NSArray *)filesToImport atPoint:(NSPoint)point
{
  [self.canvasResponder canvasState:self.stateIdentifier
                 addedResourceFiles:filesToImport
                               type:DEValueType::VIDEO
                           position:point];
}

+ (BOOL)acceptsDraggedSounds
{
  return YES;
}

- (void)acceptDraggedSounds:(NSArray *)filesToImport atPoint:(NSPoint)point
{
  [self.canvasResponder canvasState:self.stateIdentifier
                 addedResourceFiles:filesToImport
                               type:DEValueType::SOUND
                           position:point];
}

+ (BOOL)acceptsDraggedKeyframes
{
  return YES;
}

- (void)acceptDraggedKeyframes:(NSArray<NSString *> *)filesToImport atPoint:(NSPoint)point
{
  [self.canvasResponder canvasState:self.stateIdentifier
                 addedResourceFiles:filesToImport
                               type:DEValueType::KEYFRAMES
                           position:point];
}

+ (BOOL)acceptsDraggedLottieAnimations
{
  return YES;
}

- (void)acceptDraggedLottieAnimations:(NSArray<NSString *> *)filesToImport atPoint:(NSPoint)point
{
  [self.canvasResponder canvasState:self.stateIdentifier
                 addedResourceFiles:filesToImport
                               type:DEValueType::LOTTIE_ANIMATION
                           position:point];
}

@end
