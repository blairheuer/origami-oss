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

#import "DEPortValueViewController+Internal.h"

#import <EditorLib/DEExtendableTextField.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueFormatter.h>
#import <OrigamiStyles/DEColor.h>

@implementation DEPortValueViewController (Internal)

- (BOOL)locationIsPatch
{
  return self.location == DEPortValueLocationPatch || self.location == DEPortValueLocationSubport ||
    self.location == DEPortValueLocationExtendedSubport;
}

- (void)didSetIsExtended:(BOOL)isExtended withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  // No-op unless overridden
}

- (void)setStyleForExtendableTextField:(DEExtendableTextField *)valueTextField
                            isExtended:(BOOL)isExtended
                             baseStyle:(const DEPortValueComponentStylingAttributes &)baseStyle
{
  DEPortValueComponentStylingAttributes style = isExtended ? self.extendedStyle : baseStyle;
  [valueTextField
    setBackgroundColor:DEPreferences.patchGraphAppearanceHacks ? [NSColor clearColor] : style.parentBackground];
  [valueTextField
    setHoverBackgroundColor:DEPreferences.patchGraphAppearanceHacks ? [NSColor clearColor] : style.hoverBackground];
  [valueTextField setForegroundColor:style.fieldColor];
  [valueTextField setHoverForegroundColor:style.hoverForeground];
  NSColor *fadeoutColor = isExtended ? self.extendedViewBackgroundColor : style.parentBackground;
  [valueTextField setTextTruncationFadeoutColor:fadeoutColor];
}

+ (BOOL)supportsCustomSize
{
  return NO;
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  if (deColorEnabled() && self.isBordered) {
    // All that are bordered will have a corner radius with or without border.
    self.view.layer.cornerRadius = 4.;
    // TODO: For some reason, this isn't getting the right appearance and is stuck with
    // the first one ever used unless I use this method to set it. Investigate why and try to remove.
    [self.view.effectiveAppearance performAsCurrentDrawingAppearance:^{
      // We only show the border on bound, looped, or extended ports.
      if ((!DEPreferences.patchGraphAppearanceHacks && (style.bound || style.looped)) || self.isExtended) {
        self.view.layer.borderWidth = .5;
        self.view.layer.borderColor = [style.fieldColor colorWithAlphaComponent:0.5].CGColor;
      } else {
        self.view.layer.borderWidth = 0.;
        self.view.layer.borderColor = [NSColor clearColor].CGColor;
      }
    }];
  } else {
    // Not bordered or not in color modes, then clear the border.
    // We can probably remove this once color modes are fully shipped since isBordered
    // does not change at run time.
    self.view.layer.cornerRadius = 0.;
    self.view.layer.borderWidth = 0.;
    self.view.layer.borderColor = [NSColor clearColor].CGColor;
  }
}

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  // No-op unless overridden
}

+ (CGSize)defaultSizeSingleTextFieldForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  if (location == DEPortValueLocationLoopPopover || location == DEPortValueLocationValueInspectorPopover) {
    return {6 * style.font.pointSize, style.fieldHeight()};
  } else {
    return {3 * style.font.pointSize, style.fieldHeight()};
  }
}

+ (CGSize)defaultSizeVectorTextFieldForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  const NSUInteger labelLength = [DEValueFormatter labelLengthForTypeInfo:port.typeInfo];
  const CGFloat labelWidth = 1.5 * ((CGFloat)labelLength) * style.font.pointSize;
  const CGFloat valueWidth =
    ((location == DEPortValueLocationLoopPopover || location == DEPortValueLocationValueInspectorPopover) ? 4.5 : 3) *
    style.font.pointSize;
  int count = 2;
  if (port.typeInfo.type == DEValueType::VEC3) {
    count = 3;
  } else if (port.typeInfo.type == DEValueType::VEC4) {
    count = 4;
  }
  return CGSizeMake((labelWidth * count) + (valueWidth * count), style.fieldHeight());
}

+ (std::optional<CGSize>)vectorChildCustomSizeForCustomSize:(std::optional<CGSize>)customSize
                                                       port:(DEPortModel *)port
                                                   location:(DEPortValueLocation)location
                                                 components:(NSUInteger)components
{
  if (!customSize.has_value()) {
    return std::nullopt;
  }

  // Divide the non-label space by the number of components to get the space for each value.
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  const CGFloat labelLength = (CGFloat)[DEValueFormatter labelLengthForTypeInfo:port.typeInfo];
  const CGFloat labelWidth = 1.5 * labelLength * style.font.pointSize;
  return (CGSize) {
    .width = floor((customSize->width - labelWidth * components) / components),
    .height = customSize->height,
  };
}

- (void)valueDidUpdate
{
  // No-op unless overridden
}

@end
