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

#import <EditorLib/DEStyle.h>

struct DEPortValueComponentStylingAttributes {
  NSFont *font;
  NSColor *parentBackground;
  NSColor *parentLabelTextColor;
  NSColor *fieldColor;
  NSColor *fieldPrimaryColor;
  NSColor *fieldSecondaryColor;
  NSColor *fieldBackgroundAccentColor;
  NSColor *fieldStrokeColor;
  NSColor *hoverForeground;
  NSColor *hoverBackground;
  NSColor *textTruncationShadowColor;

  // Most of the time controls can just use the colors directly and they
  // will reflect these states. Certain cases may need to know this directly.
  BOOL bound = NO;
  BOOL looped = NO;

  /// Returns the height to use for the port.
  CGFloat fieldHeight(void) const;
};

typedef NS_ENUM(uint8_t, DEPortValueLocation) {
  DEPortValueLocationPatch, // Shown in the patch graph
  DEPortValueLocationLoopPopover, // A loop popover
  DEPortValueLocationSubport, // When the port is part of a Vec, like X,Y,Z
  DEPortValueLocationExtendedSubport, // In a patch, when you hover over a value it extends to show more precision
  DEPortValueLocationValueInspectorPopover, // A single value shown in the popover. Not looped.
};

struct DEPortValueComponentStyleConfig {
  DEPortValueLocation location = DEPortValueLocationPatch;
  DEPatchColor patchColor = DEPatchColorNormal;
  BOOL looped = NO;
  BOOL bound = NO;

  /// Whether this location supports simplified styling which can be used when the
  /// location is one that shouldn't display as much such as the popover. Assumed
  /// to be true, but should be set in cases where it matters.
  BOOL supportsSimplifiedStyling = YES;
};

DEPortValueComponentStylingAttributes getStyling(const DEPortValueComponentStyleConfig &config);
