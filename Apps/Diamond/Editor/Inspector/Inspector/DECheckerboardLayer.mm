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

#import "DECheckerboardLayer.h"

#import <Utils/DSetterDefines.h>

struct DECheckerboardPatternInfo {
  CGFloat componentSize = 0.0;
  NSColor *primaryColor = nil;
};

@implementation DECheckerboardLayer {
  CGPatternRef _pattern;
  DECheckerboardPatternInfo _drawInfo;
  CGColorSpaceRef _patternColorSpace;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  self.needsDisplayOnBoundsChange = YES; // The patter is a function of the bounds.
  self.masksToBounds = YES;
  _componentSize = 4;
  _primaryColor = [NSColor blackColor];
  _secondaryColor = [NSColor whiteColor];
  _patternColorSpace = CGColorSpaceCreatePattern(NULL);
  return self;
}

- (void)dealloc
{
  CGColorSpaceRelease(_patternColorSpace);
}

- (void)setComponentSize:(CGFloat)componentSize
{
  DSetterReturnIfSameValue(_componentSize, componentSize);
  _componentSize = componentSize;
  [self setNeedsDisplay];
}

- (void)setPrimaryColor:(NSColor *)primaryColor
{
  if (_primaryColor != primaryColor) {
    _primaryColor = [primaryColor copy];
    [self setNeedsDisplay];
  }
}

- (void)setSecondaryColor:(NSColor *)secondaryColor
{
  if (_secondaryColor != secondaryColor) {
    _secondaryColor = [secondaryColor copy];
    [self setNeedsDisplay];
  }
}

static void _drawPattern(void *__nullable i, CGContextRef cg_nullable context)
{
  const DECheckerboardPatternInfo *info = (const DECheckerboardPatternInfo *)i;
  const CGFloat componentSize = info->componentSize;
  CGContextSetFillColorWithColor(context, info->primaryColor.CGColor);
  CGContextFillRect(context, CGRectMake(0, 0, componentSize, componentSize));
  CGContextFillRect(context, CGRectMake(componentSize, componentSize, componentSize, componentSize));
}

- (void)drawInContext:(CGContextRef)context
{
  const CGPatternCallbacks callbacks = {
    .version = 0,
    .drawPattern = _drawPattern,
    .releaseInfo = NULL,
  };
  const CGRect bounds = CGContextGetClipBoundingBox(context);
  CGContextSetFillColorWithColor(context, _secondaryColor.CGColor);
  CGContextFillRect(context, bounds);

  _drawInfo = {
    .componentSize = _componentSize,
    .primaryColor = _primaryColor,
  };

  CGContextSetFillColorSpace(context, _patternColorSpace);
  CGPatternRef pattern = CGPatternCreate(&_drawInfo,
                                         bounds,
                                         CGAffineTransformIdentity,
                                         _componentSize * 2,
                                         _componentSize * 2,
                                         kCGPatternTilingConstantSpacing,
                                         true,
                                         &callbacks);
  const CGFloat alpha = 1;
  CGContextSetFillPattern(context, pattern, &alpha);
  CGPatternRelease(pattern);
  CGContextFillRect(context, bounds);
}

@end
