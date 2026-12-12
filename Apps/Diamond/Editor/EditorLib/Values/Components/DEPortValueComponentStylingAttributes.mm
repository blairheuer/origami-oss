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

#import "DEPortValueComponentStylingAttributes.h"

#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>

CGFloat DEPortValueComponentStylingAttributes::fieldHeight(void) const
{
  // Magical height to leave space around the text in the port.
  return font.pointSize * 1.5;
}

DEPortValueComponentStylingAttributes getStyling(const DEPortValueComponentStyleConfig &config)
{
  DEPortValueComponentStylingAttributes style {
    .bound = config.bound,
    .looped = config.looped,
  };

  // TODO(13554726): For now always assume enabled, because it's hard to pass that parameter down into here :(
  const DEPatchColors patchColorsForStyling = patchColors(config.patchColor, YES);
  style.font = [NSFont fbePatchPortFont];
  if (deColorEnabled()) {
    NSColor *const textColor = [NSColor labelColor];
    NSColor *const backgroundColor = [DEColor backgroundDarkenQuaternary];
    style.fieldColor = textColor;
    style.parentLabelTextColor = textColor;
    style.hoverForeground = textColor;
    style.parentBackground = backgroundColor;
    style.hoverBackground = backgroundColor;
    style.fieldPrimaryColor = [NSColor controlTextColor];
    style.fieldSecondaryColor = [NSColor tertiaryLabelColor];
    style.fieldBackgroundAccentColor = [DEColor backgroundAccentGray];
    style.fieldStrokeColor = [DEColor strokeBorder];

    // We override/clear some values when in the popover.
    if (config.location == DEPortValueLocationLoopPopover ||
        config.location == DEPortValueLocationValueInspectorPopover) {
      style.font = [NSFont fbeLoopValuesPopoverItemFont];
      // If the config supports simplified styling then we clear some colors.
      if (config.supportsSimplifiedStyling) {
        style.parentBackground = [NSColor clearColor];
      }
    }
  } else {
    if (config.location == DEPortValueLocationLoopPopover ||
        config.location == DEPortValueLocationValueInspectorPopover) {
      // No bound color for the loop popoover
      style.font = [NSFont fbeLoopValuesPopoverItemFont];
      style.fieldColor = [NSColor deUIBlack100];
      style.parentBackground = [NSColor clearColor];
      style.parentLabelTextColor = [NSColor deUIBlack100];
    } else {
      style.fieldStrokeColor = [NSColor dePatchValueForeground];
      style.parentBackground = patchColorsForStyling.background;
      style.parentLabelTextColor = [NSColor dePatchPortTextColor];
      style.fieldColor = [NSColor dePatchValueTextFieldColor];
      style.hoverForeground = [NSColor dePatchValueTextFieldColor];
      style.hoverBackground = [NSColor dePatchValueForegroundHovered];
    }
  }
  style.textTruncationShadowColor = patchColorsForStyling.textTruncationShadowColor;

  return style;
};
