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

#import "DECanvasComponentStyle.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DECanvasStateModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <diamond/utils/hash.h>
#import <diamond/utils/math.h>

// Amount of padding to put between the edge of the canvas and the overlay components
static CGFloat const kDECanvasOverlayPaddingFromState = 10;
static CGFloat const kDECanvasToolbarHeight = 30;

typedef NS_ENUM(NSUInteger, DECanvasStateColorLocation) {
  DECanvasStateColorLocationBackground,
  DECanvasStateColorLocationForeground,
  DECanvasStateColorLocationBorder,
};

static NSColor *colorForLocation(BOOL selected, BOOL focused, DECanvasStateColorLocation location)
{
  if (selected) {
    if (focused) {
      switch (location) {
        case DECanvasStateColorLocationForeground:
          return [NSColor deUIWhite100];
        case DECanvasStateColorLocationBackground:
        case DECanvasStateColorLocationBorder:
          return [NSColor fbeCanvasStateNameBackgroundActive];
        default:
          DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECanvasStateColorLocation, location);
      }
    } else {
      switch (location) {
        case DECanvasStateColorLocationForeground:
          return [NSColor deUIBlack100];
        case DECanvasStateColorLocationBackground:
          return [NSColor deUIBlack20];
        case DECanvasStateColorLocationBorder:
          return [NSColor colorWithDeviceWhite:.8 alpha:1.];
        default:
          DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECanvasStateColorLocation, location);
      }
    }
  } else {
    switch (location) {
      case DECanvasStateColorLocationForeground:
        return [NSColor fbeCanvasStateName];
      case DECanvasStateColorLocationBackground:
        return [NSColor clearColor];
      case DECanvasStateColorLocationBorder:
        return [NSColor colorWithDeviceWhite:.9 alpha:1.];
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECanvasStateColorLocation, location);
    }
  }
}

@interface DECanvasComponentStyle () {
  DEEditorFocusTarget _focusTarget;
  DEIdentifier _focusSelectedCanvasState;
  CGFloat _scale;
}
@end

@implementation DECanvasComponentStyle

- (instancetype)initWithFocus:(DEEditorFocus *)focus canvasState:(DEIdentifier)canvasState scale:(CGFloat)scale
{
  self = [super init];
  if (!self) {
    return nil;
  }

  // We only care if it is one of the canvas state targets, otherwise
  // all other targets are considered the same to us, so use none.
  if (focus.target == DEEditorFocusTargetCanvasState || focus.target == DEEditorFocusTargetCanvasStateTitle) {
    _focusTarget = focus.target;
  } else {
    _focusTarget = DEEditorFocusTargetNone;
  }
  _focusSelectedCanvasState = focus.selectedCanvasState;
  _canvasState = canvasState;
  _scale = scale;

  return self;
}

#pragma mark - Class Properties

+ (CGFloat)minZoomAmount
{
  return 0.05f;
}

+ (CGFloat)maxZoomAmount
{
  return 16.f;
}

#pragma mark - Style Methods

- (BOOL)titleFocusedInState:(DECanvasStateModel *)state
{
  return _focusTarget == DEEditorFocusTargetCanvasStateTitle && _focusSelectedCanvasState == state.stateID;
}

- (BOOL)stateSelected:(DECanvasStateModel *)state
{
  return _canvasState == state.stateID;
}

- (BOOL)stateFocused:(DECanvasStateModel *)state
{
  return _focusTarget == DEEditorFocusTargetCanvasState && _focusSelectedCanvasState == state.stateID;
}

- (NSColor *)backgroundColorForState:(DECanvasStateModel *)state
{
  return colorForLocation([self stateSelected:state], [self stateFocused:state], DECanvasStateColorLocationBackground);
}

- (NSColor *)borderColorForState:(DECanvasStateModel *)state
{
  return colorForLocation([self stateSelected:state], [self stateFocused:state], DECanvasStateColorLocationBorder);
}

- (NSColor *)foregroundColorForState:(DECanvasStateModel *)state
{
  return colorForLocation([self stateSelected:state], [self stateFocused:state], DECanvasStateColorLocationForeground);
}

static CGFloat stateTitlePointSize(const CGFloat scale)
{
  NSFont *const templateFont = [NSFont fbeLayerTitleFont];

  // We want to scale the title font slightly as we zoom out so that it fits better, but is still (somewhat) readable.
  // So we clamp between (fontSize / 1.5 and fontSize) based on our current zoom scale.
  // We multiply the zoom scale by 2 so that this change happens faster when zooming in/out
  // so that we minimize the state labels overlapping the actual states/renderer views

  const CGFloat minFontSize = templateFont.pointSize / 1.5f;
  const CGFloat maxFontSize = templateFont.pointSize;
  const CGFloat zoomMultiplier = 2.f;

  // Clamp the font size
  return ceilf(MIN(MAX(templateFont.pointSize * (scale * zoomMultiplier), minFontSize), maxFontSize));
}

- (NSFont *)stateTitleLabelFont
{
  // Return a font with the correct point size
  return [[NSFont fbeLayerTitleFont] fontWithSize:stateTitlePointSize(_scale)];
}

- (CGPoint)stateTitleOriginOffset
{
  const CGFloat xOffset =
    // Hacky visual shift to better align to left of states.
    2;
  const CGFloat yOffset =
    // Height of the state title.
    floorf(stateTitlePointSize(_scale) * 1.5)
    // Spacing between state and title.
    + roundf(5 * MIN(_scale, 1));

  return CGPointMake(-xOffset, -yOffset);
}

+ (CGFloat)overlayComponentPadding
{
  return kDECanvasOverlayPaddingFromState;
}

+ (CGFloat)canvasToolbarHeight
{
  return kDECanvasToolbarHeight;
}

- (CGFloat)zoomLevel
{
  return _scale;
}

#pragma mark - NSCopying

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  size_t hash = 0;
  diamond::hash_combine(hash, _focusTarget);
  diamond::hash_combine(hash, _focusSelectedCanvasState);
  diamond::hash_combine(hash, (NSUInteger)(_scale * 100.f));
  return static_cast<NSUInteger>(hash);
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToCanvasComponentStyle:object];
}

- (BOOL)isEqualToCanvasComponentStyle:(DECanvasComponentStyle *)other
{
  return other && _focusTarget == other->_focusTarget &&
    _focusSelectedCanvasState == other->_focusSelectedCanvasState &&
    diamond::math::FloatsEqual(_scale, other->_scale) && _canvasState == other->_canvasState;
}

@end
