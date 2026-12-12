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

#import "DECanvasDeviceIconView.h"

#import <Utils/DSetterDefines.h>

inline void drawPhone(NSColor *const mainColor, NSColor *const decorationColor)
{
  // Phone Shape
  NSBezierPath *phonePath = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(6, 4, 8, 13) xRadius:1 yRadius:1];
  [mainColor setStroke];
  [phonePath setLineWidth:1];
  [phonePath stroke];

  // Home Button
  NSBezierPath *buttonPath = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(9, 6, 2, 2)];
  [decorationColor setFill];
  [buttonPath fill];
}

inline void drawTablet(NSColor *const mainColor, NSColor *const decorationColor)
{
  // Outside Tablet
  NSBezierPath *tabletPath = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(3, 6, 14, 10) xRadius:1 yRadius:1];
  [mainColor setStroke];
  [tabletPath setLineWidth:1];
  [tabletPath stroke];

  // Inside Decoration
  NSBezierPath *decorationPath = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(4.5, 7.5, 11, 7)
                                                                 xRadius:1
                                                                 yRadius:1];
  [decorationColor setStroke];
  [decorationPath setLineWidth:1];
  [decorationPath stroke];
}

inline void drawWatch(NSColor *const mainColor, NSColor *const decorationColor)
{
  // Watch Face
  NSBezierPath *watchPath = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(5, 5, 10, 10) xRadius:1 yRadius:1];
  [mainColor setStroke];
  [watchPath setLineWidth:1];
  [watchPath stroke];

  // Strap 1
  NSBezierPath *strapPath1 = [NSBezierPath bezierPathWithRect:NSMakeRect(7.5, 14.5, 5, 10)];
  [decorationColor setStroke];
  [strapPath1 setLineWidth:1];
  [strapPath1 stroke];

  // Strap 2
  NSBezierPath *strapPath2 = [NSBezierPath bezierPathWithRect:NSMakeRect(7.5, -4.5, 5, 10)];
  [decorationColor setStroke];
  [strapPath2 setLineWidth:1];
  [strapPath2 stroke];
}

inline void drawComputer(NSColor *const mainColor)
{
  // Monitor
  NSBezierPath *monitorPath = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(4, 7, 14, 9) xRadius:1 yRadius:1];
  [mainColor setStroke];
  [monitorPath setLineWidth:1];
  [monitorPath stroke];

  // Keyboard
  NSBezierPath *KeyboardPath = [NSBezierPath bezierPath];
  [KeyboardPath moveToPoint:NSMakePoint(4.5, 7.5)];
  [KeyboardPath lineToPoint:NSMakePoint(2.5, 2.5)];
  [KeyboardPath lineToPoint:NSMakePoint(15.5, 2.5)];
  [KeyboardPath lineToPoint:NSMakePoint(17.5, 6.5)];
  [mainColor setStroke];
  [KeyboardPath setLineWidth:1];
  [KeyboardPath stroke];
}

inline void
drawAppropiateIcon(const DEContainerGuideType &deviceType, NSColor *const mainColor, NSColor *const decorationColor)
{
  switch (deviceType) {
    case kDEContainerGuideTypePhone:
      drawPhone(mainColor, decorationColor);
      break;
    case kDEContainerGuideTypeTablet:
      drawTablet(mainColor, decorationColor);
      break;
    case kDEContainerGuideTypeWatch:
      drawWatch(mainColor, decorationColor);
      break;
    case kDEContainerGuideTypeComputer:
    case kDEContainerGuideTypeTv:
    case kDEContainerGuideTypeComponent:
    case kDEContainerGuideTypeUnknown:
    default:
      drawComputer(mainColor);
  }
}

@implementation DECanvasDeviceIconView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.userInteractionEnabled = NO;
  }
  return self;
}

#pragma mark - Setters

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(color, _color);
  _color = [color copy];
  [self setNeedsDisplay:YES];
}

- (void)setDeviceType:(DEContainerGuideType)deviceType
{
  DSetterReturnIfSameValue(deviceType, _deviceType);
  _deviceType = deviceType;
  [self setNeedsDisplay:YES];
}

#pragma mark - Color setup

- (NSColor *)decorationColor
{
  return [self.color colorWithAlphaComponent:0.6];
}

#pragma mark - UI Drawing

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  [[NSColor clearColor] set];
  NSRectFill(dirtyRect);

  drawAppropiateIcon(self.deviceType, self.color, self.decorationColor);
}

@end
