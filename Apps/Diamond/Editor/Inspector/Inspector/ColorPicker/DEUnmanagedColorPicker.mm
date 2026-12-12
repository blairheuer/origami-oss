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

#import "DEUnmanagedColorPicker.h"

#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYPopupButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <Inspector/DEColorPickerCommon.h>
#import <Inspector/DEColorSliderController.h>
#import <Inspector/DEEyeDropper.h>
#import <Inspector/DEHexColorFieldController.h>
#import <Inspector/DEInspectorTextField.h>
#import <Inspector/DERGBAFieldController.h>
#import <Inspector/DESaturationLuminanceController.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DECustomBackgroundLayer.h>
#import <ViewUtils/DYFormRowField.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEColorInputMode) {
  DEColorInputModeRGB = 0,
  DEColorInputModeHex = 1,
};

@interface DEUnmanagedColorPicker () <DERGBAChange>

@end

@implementation DEUnmanagedColorPicker {
  DYContainer *_root;
  DYView *_containerView;

  DESaturationLuminanceController *_satLumSlider;
  DEColorSliderController *_hueSlider;
  DEColorSliderController *_alphaSlider;
  DECustomBackgroundLayer *_previewColor;

  diamond::engine::hsva _hsvColor;

  DEHexColorFieldController *_hexFieldController;
  DERGBAFieldController *_rgbaFieldController;
  DEEyeDropper *_eyeDropperPanel;

  // Gradient mode UI elements
  DEColorInputMode _colorInputMode;
  DYPopupButton *_colorModeDropdown;
  DYContainer *_rgbaContainer;
  DYContainer *_hexContainer;
  DYContainer *_textFieldFormRow;
}

- (DYContainer *)_makeControlSection
{
  DYContainer *middleSection = [DYContainer newWithView:[DYView new]];
  middleSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  middleSection.direction = DYContainerDirectionVertical;
  middleSection.alignment = DYAlignmentTopLeft;
  middleSection.verticalSpacing = [DYSpacing Fixed:2];

  DYContainer *sliderSection = [DYContainer newWithView:[DYView new]];
  sliderSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  sliderSection.direction = DYContainerDirectionHorizontal;
  sliderSection.alignment = DYAlignmentLeft;
  sliderSection.horizontalSpacing = [DYSpacing Fixed:6];
  sliderSection.paddings = [DYEdgeInsets Horizontal:8];

  DYImageButton *eyeDropButton = [[DYImageButton alloc] initWithImage:[NSImage imageNamed:@"glyph-sample-lo"]];
  [eyeDropButton setTarget:self];
  [eyeDropButton setAction:@selector(openPanel:)];

  DYNode *eyeDropNode = [DYNode newWithView:eyeDropButton];
  eyeDropNode.size = [DYSize W:[DYDimension Fixed:40.] H:DYDimension.Auto];

  DYContainer *sliderGroup = [DYContainer newWithView:[DYView new]];
  sliderGroup.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  sliderGroup.direction = DYContainerDirectionVertical;
  sliderGroup.alignment = DYAlignmentLeft;
  sliderGroup.paddings = [DYEdgeInsets Vertical:4.];

  _hueSlider = [[DEColorSliderController alloc] initWithDelegate:self type:DEColorSliderTypeHue];

  DYNode *hueNode = [DYNode newWithView:_hueSlider.view];
  hueNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [sliderGroup addChild:hueNode];

  _alphaSlider = [[DEColorSliderController alloc] initWithDelegate:self type:DEColorSliderTypeAlpha];
  DYNode *alphaNode = [DYNode newWithView:_alphaSlider.view];
  alphaNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [sliderGroup addChild:alphaNode];

  _previewColor = [DECustomBackgroundLayer colorAlphaSolid];

  DYView *colorBox = [DYView new];
  [colorBox.layer addSublayer:_previewColor.layer];
  colorBox.layer.cornerRadius = 2.;
  colorBox.layer.masksToBounds = YES;
  colorBox.layer.borderColor = [NSColor deColorPickerBorder].CGColor;
  colorBox.layer.borderWidth = 1.;
  DYNode *colorBoxNode = [DYNode newWithView:colorBox];
  colorBoxNode.size = [DYSize Same:[DYDimension Fixed:24.]];

  [sliderSection addChild:eyeDropNode];
  [sliderSection addChild:sliderGroup];
  [sliderSection addChild:colorBoxNode];

  [middleSection addChild:sliderSection];

  auto textFieldSection = [self _makeTextFieldSection];

  [middleSection addChild:textFieldSection];

  return middleSection;
}

- (DYContainer *)_makeTextFieldSection
{
  DYContainer *textFieldSection = [DYContainer newWithView:[DYView new]];
  textFieldSection.verticalSpacing = [DYSpacing Fixed:6.];
  textFieldSection.direction = DYContainerDirectionVertical;
  textFieldSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  textFieldSection.paddings = [DYEdgeInsets Horizontal:8.];

  _colorModeDropdown = [DYPopupButton new];
  [_colorModeDropdown addItemsWithTitles:@[ @"RGB", @"Hex" ]];
  [_colorModeDropdown selectItemAtIndex:_colorInputMode];
  _colorModeDropdown.target = self;
  _colorModeDropdown.action = @selector(_colorModeChanged:);

  // Create RGB fields container
  DYContainer *rgbaSection = [DYContainer newWithView:[DYView new]];
  rgbaSection.horizontalSpacing = [DYSpacing Fixed:6];
  rgbaSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  rgbaSection.direction = DYContainerDirectionHorizontal;
  rgbaSection.alignment = DYAlignmentCenter;

  DEInspectorTextField *redField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  redField.prefix = @"R";
  DYNode *redFieldNode = [DYNode newWithView:(id<DYViewProtocol>)redField];
  redFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:22]];

  DEInspectorTextField *greenField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  greenField.prefix = @"G";
  DYNode *greenFieldNode = [DYNode newWithView:(id<DYViewProtocol>)greenField];
  greenFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:22]];

  DEInspectorTextField *blueField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  blueField.prefix = @"B";
  DYNode *blueFieldNode = [DYNode newWithView:(id<DYViewProtocol>)blueField];
  blueFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:22]];

  DEInspectorTextField *alphaField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  alphaField.prefix = @"A";
  DYNode *alphaFieldNode = [DYNode newWithView:(id<DYViewProtocol>)alphaField];
  alphaFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:22]];

  [rgbaSection addChild:redFieldNode];
  [rgbaSection addChild:greenFieldNode];
  [rgbaSection addChild:blueFieldNode];
  [rgbaSection addChild:alphaFieldNode];

  _rgbaFieldController = [[DERGBAFieldController alloc] initWithDelegate:self
                                                            redTextField:redField
                                                          greenTextField:greenField
                                                           blueTextField:blueField
                                                          alphaTextField:alphaField];

  DEInspectorTextField *hexField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  hexField.prefix = @"#";
  DYNode *const hexFieldNode = [DYNode newWithView:(id<DYViewProtocol>)hexField];
  hexFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:22]];

  DEInspectorTextField *hexAlphaField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  hexAlphaField.prefix = @"A";
  DYNode *hexAlphaFieldNode = [DYNode newWithView:(id<DYViewProtocol>)hexAlphaField];
  hexAlphaFieldNode.size = [DYSize W:[DYDimension Fixed:50] H:[DYDimension Fixed:22]];

  DYContainer *hexSection = [DYContainer newWithView:[DYView new]];
  hexSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  hexSection.direction = DYContainerDirectionHorizontal;
  hexSection.alignment = DYAlignmentCenter;
  hexSection.horizontalSpacing = [DYSpacing Fixed:6];
  [hexSection addChild:hexFieldNode];
  [hexSection addChild:hexAlphaFieldNode];

  _hexFieldController = [[DEHexColorFieldController alloc] initWithDelegate:self
                                                                  textField:hexField
                                                                 alphaField:hexAlphaField];

  _rgbaContainer = rgbaSection;
  _hexContainer = hexSection;

  DYNode *dropdownNode = [DYNode newWithView:_colorModeDropdown];
  dropdownNode.size = [DYSize W:[DYDimension Fixed:70] H:[DYDimension Fixed:22]];

  // Create a horizontal container for dropdown + fields
  DYContainer *formRowContent = [DYContainer newWithView:[DYView new]];
  formRowContent.direction = DYContainerDirectionHorizontal;
  formRowContent.horizontalSpacing = [DYSpacing Fixed:8];
  formRowContent.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  formRowContent.alignment = DYAlignmentCenter;

  [formRowContent addChild:dropdownNode];
  [formRowContent addChild:_rgbaContainer];
  [formRowContent addChild:_hexContainer];

  // Default visibility based on initial mode
  _rgbaContainer.enable = (_colorInputMode != DEColorInputModeHex);
  _hexContainer.enable = (_colorInputMode == DEColorInputModeHex);

  _textFieldFormRow = formRowContent;
  [textFieldSection addChild:formRowContent];

  redField.viewForKeyViewLoop.nextKeyView = greenField.viewForKeyViewLoop;
  greenField.viewForKeyViewLoop.nextKeyView = blueField.viewForKeyViewLoop;
  blueField.viewForKeyViewLoop.nextKeyView = alphaField.viewForKeyViewLoop;
  alphaField.viewForKeyViewLoop.nextKeyView = redField.viewForKeyViewLoop;
  hexAlphaField.viewForKeyViewLoop.nextKeyView = hexField.viewForKeyViewLoop;
  hexField.viewForKeyViewLoop.nextKeyView = hexAlphaField.viewForKeyViewLoop;

  return textFieldSection;
}

- (void)_colorModeChanged:(DYPopupButton *)sender
{
  DEColorInputMode newMode = static_cast<DEColorInputMode>(sender.indexOfSelectedItem);
  if (_colorInputMode == newMode) {
    return;
  }

  _colorInputMode = newMode;

  if (newMode == DEColorInputModeHex) {
    _rgbaContainer.enable = NO;
    _hexContainer.enable = YES;
  } else {
    _rgbaContainer.enable = YES;
    _hexContainer.enable = NO;
  }

  [_textFieldFormRow setNeedsLayout];
  [_root setNeedsLayout];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  // Default to RGB mode
  _colorInputMode = DEColorInputModeRGB;

  // The UI is separated in two main sections organized vertically:
  // At the top lies the main Canvas to control Saturaion and Luminance
  // The "control section" contains all other sliders, buttons and text inputs.

  _containerView = [DYView new];
  _root = [DYContainer newWithView:_containerView];
  _root.size = [DYSize fromCGSize:frameRect.size];

  _root.direction = DYContainerDirectionVertical;
  _root.alignment = DYAlignmentCenter;
  _root.paddings = [DYEdgeInsets Vertical:8.];
  [self addSubview:_containerView];

  _satLumSlider = [[DESaturationLuminanceController alloc] initWithDelegate:self];

  DYNode *satLumNode = [DYNode newWithView:_satLumSlider.view];
  satLumNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:150.]];
  satLumNode.margins = [DYEdgeInsets T:0 R:8. B:8. L:8.];
  [_root addChild:satLumNode];

  // Starting point let's say is red.
  [self _updateColorModel:{0., 1., 1., 1.}];

  [_root addChild:[self _makeControlSection]];

  _eyeDropperPanel = [DEEyeDropper eyeDropper];
  _eyeDropperPanel.delegate = self;

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

- (void)_updateUI:(diamond::engine::hsva)color
{
  _previewColor.color = colorFromHSVA(color, NO);

  _hueSlider.color = color;
  _satLumSlider.color = color;
  _alphaSlider.color = color;
  _rgbaFieldController.color = color;
  _hexFieldController.color = color;
}

- (BOOL)_updateColorModel:(diamond::engine::hsva)color
{
  if (color == _hsvColor) {
    return NO;
  }

  _hsvColor = color;
  [self _updateUI:color];
  return YES;
}

- (void)setColor:(DEValue *)color
{
  const auto colorV4 = color.gradientColorValue.getFirstColor();
  const diamond::engine::hsva hsvColor = diamond::engine::RGBATOHSVA({colorV4.x, colorV4.y, colorV4.z, colorV4.w});
  [self _updateColorModel:hsvColor];
}

- (DEValue *)color
{
  const diamond::engine::rgba rgbaColor = diamond::engine::HSVATORGBA(_hsvColor);
  return [DEValue valueWithColorSRGBComponents:{rgbaColor.r, rgbaColor.g, rgbaColor.b, rgbaColor.a}];
}

- (void)colorChanged:(diamond::engine::hsva)color
{
  if (![self _updateColorModel:color]) {
    return;
  }

  const diamond::engine::rgba rgbaColor = diamond::engine::HSVATORGBA(color);
  DEValue *value = [DEValue valueWithColorSRGBComponents:{rgbaColor.r, rgbaColor.g, rgbaColor.b, rgbaColor.a}];
  [_delegate colorChanged:self value:value];
}

- (void)openPanel:(id)sender
{
  [_eyeDropperPanel open];
}

- (void)layout
{
  // Make sure to try to update the UI after the layout pass.
  // This also comes handy if we have a pending value when the bounds were invalid.
  [super layout];
  [self _updateUI:_hsvColor];
}

@end

NS_ASSUME_NONNULL_END
