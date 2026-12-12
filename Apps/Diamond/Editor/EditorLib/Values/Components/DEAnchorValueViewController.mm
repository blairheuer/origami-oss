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

#import "DEAnchorValueViewController.h"

#import <EditorLib/DEAnchorView.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DETextFieldValueViewController.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/DEColor.h>
#import <ViewUtils/DEMultiParameterAction.h>

// Layout constants
static const CGFloat kGridSize = 13.0;
static const CGFloat kGridFieldGap = 4.0;

@interface DEAnchorValueViewController () <DEAnchorViewDelegate, DETextFieldValueViewControllerDelegate>
@end

@implementation DEAnchorValueViewController {
  DEAnchorView *_anchorView;
  DETextFieldValueViewController *_xFieldController;
  DETextFieldValueViewController *_yFieldController;
}

- (instancetype)initWithPort:(DEPortModel *)model
                  identifier:(DEIdentifier)identifier
                     isInput:(BOOL)isInput
                    location:(DEPortValueLocation)location
                  customSize:(std::optional<CGSize>)customSize
                bindingModel:(DEPortBindingModel *)bindingModel
                       style:(const DEPortValueComponentStylingAttributes &)style
                   component:(NSUInteger)component
                     editing:(BOOL)editing
              editingSubport:(NSUInteger)editingSubport
          currentContainerID:(DEIdentifier)currentContainerID
             modelController:(DEModelController *)modelController
                        path:(DEComponentIndexPath *)path
             resourceManager:(DEResourceManager *)resourceManager
              valueFormatter:(DEValueFormatter *)valueFormatter
         overrideHiddenValue:(BOOL)overrideHiddenValue
         shouldOverrideValue:(BOOL)shouldOverrideValue
               overrideValue:(DEValue *)overrideValue
{
  self = [super initWithPort:model
                  identifier:identifier
                     isInput:isInput
                    location:location
                  customSize:customSize
                bindingModel:bindingModel
                       style:style
                   component:component
                     editing:editing
              editingSubport:editingSubport
          currentContainerID:currentContainerID
             modelController:modelController
                        path:path
             resourceManager:resourceManager
              valueFormatter:valueFormatter
         overrideHiddenValue:overrideHiddenValue
         shouldOverrideValue:shouldOverrideValue
               overrideValue:overrideValue];

  if (!self) {
    return nil;
  }

  // Create X field controller (component 0)
  _xFieldController = [[DETextFieldValueViewController alloc] initWithPort:model
                                                                identifier:identifier
                                                                   isInput:isInput
                                                                  location:DEPortValueLocationSubport
                                                                customSize:std::nullopt
                                                              bindingModel:bindingModel
                                                                     style:style
                                                                 component:0
                                                                   editing:editing
                                                            editingSubport:editingSubport
                                                        currentContainerID:currentContainerID
                                                           modelController:modelController
                                                                      path:path
                                                           resourceManager:resourceManager
                                                            valueFormatter:valueFormatter
                                                       overrideHiddenValue:overrideHiddenValue
                                                       shouldOverrideValue:shouldOverrideValue
                                                             overrideValue:overrideValue];
  _xFieldController.subportDelegate = self;

  // Create Y field controller (component 1)
  _yFieldController = [[DETextFieldValueViewController alloc] initWithPort:model
                                                                identifier:identifier
                                                                   isInput:isInput
                                                                  location:DEPortValueLocationSubport
                                                                customSize:std::nullopt
                                                              bindingModel:bindingModel
                                                                     style:style
                                                                 component:1
                                                                   editing:editing
                                                            editingSubport:editingSubport
                                                        currentContainerID:currentContainerID
                                                           modelController:modelController
                                                                      path:path
                                                           resourceManager:resourceManager
                                                            valueFormatter:valueFormatter
                                                       overrideHiddenValue:overrideHiddenValue
                                                       shouldOverrideValue:shouldOverrideValue
                                                             overrideValue:overrideValue];
  _yFieldController.subportDelegate = self;

  return self;
}

- (void)subclassConfigureLoadedView
{
  // Create the 13×13 grid anchor view
  _anchorView = [[DEAnchorView alloc] initWithFrame:CGRectMake(0, 0, kGridSize, kGridSize)];
  [_anchorView setEnabled:self.isEnabled];
  [_anchorView setValue:self.value];
  _anchorView.target = self;
  _anchorView.action = @selector(changeAnchor:);
  _anchorView.delegate = self;
  [self.view addSubview:_anchorView];

  // Add X and Y field views (they handle their own styling)
  _xFieldController.portValueViewControllerDelegate = self.portValueViewControllerDelegate;
  _yFieldController.portValueViewControllerDelegate = self.portValueViewControllerDelegate;

  [self.view addSubview:_xFieldController.view];
  [self.view addSubview:_yFieldController.view];

  [self layoutDisplayValue];
}

+ (BOOL)supportsSimplifiedStyling
{
  return NO;
}

- (void)updateStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super updateStyle:style];
  [_xFieldController updateStyle:style];
  [_yFieldController updateStyle:style];
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  // Grid styling - uses same color scheme as labels/fields
  [_anchorView setMarkColor:style.parentLabelTextColor];
  [_anchorView setIndicatorColor:style.fieldColor];

  // Child controllers handle their own styling
  [_xFieldController applyStyle:style];
  [_yFieldController applyStyle:style];

  [self _layoutSubviewsWithStyle:style];
}

- (void)_layoutSubviewsWithStyle:(const DEPortValueComponentStylingAttributes &)style
{
  CGRect bounds = self.view.bounds;
  CGFloat fieldHeight = style.fieldHeight();

  // Grid vertically centered on left
  CGFloat gridY = (bounds.size.height - kGridSize) / 2;
  _anchorView.frame = CGRectMake(0, gridY, kGridSize, kGridSize);

  // Horizontal layout: [Grid] [X field] [Y field]
  CGFloat fieldsStartX = kGridSize + kGridFieldGap;
  CGFloat availableWidth = bounds.size.width - fieldsStartX;
  // Two fields side by side with gap between them
  CGFloat fieldWidth = (availableWidth - kGridFieldGap) / 2;

  // Vertically center the single row of fields
  CGFloat fieldY = (bounds.size.height - fieldHeight) / 2;

  // X field
  [_xFieldController updateViewOrigin:CGPointMake(fieldsStartX, fieldY)];
  [_xFieldController viewSizeDidUpdate:CGSizeMake(fieldWidth, fieldHeight) withStyle:style];

  // Y field (to the right of X)
  CGFloat yStartX = fieldsStartX + fieldWidth + kGridFieldGap;
  [_yFieldController updateViewOrigin:CGPointMake(yStartX, fieldY)];
  [_yFieldController viewSizeDidUpdate:CGSizeMake(fieldWidth, fieldHeight) withStyle:style];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  CGFloat fieldWidth = 3 * style.font.pointSize;
  CGFloat fieldHeight = style.fieldHeight();
  // Horizontal: grid + gap + field + gap + field
  return (CGSize) {kGridSize + kGridFieldGap + fieldWidth * 2 + kGridFieldGap, fieldHeight};
}

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [self _layoutSubviewsWithStyle:style];
}

- (void)layoutDisplayValue
{
  if (_anchorView) {
    [_anchorView setValue:self.value];

    // Pass full VEC2 to children - they use componentIndex to extract their component
    _xFieldController.value = self.value;
    _yFieldController.value = self.value;
  }
}

- (void)changeAnchor:(id)sender
{
  DEAnchorView *view = (DEAnchorView *)sender;
  DEValue *v = view.value;

  // Update child field displays with full VEC2
  _xFieldController.value = v;
  _yFieldController.value = v;

  [[self.view de_sendAction] valueChanged:v patch:self.path.patch port:self.port.identifier];
}

#pragma mark - DEAnchorViewDelegate

- (void)anchorViewDidBeginEditing:(DEAnchorView *)anchorView
{
  [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];
}

- (void)anchorViewDidEndEditing:(DEAnchorView *)anchorView
{
  [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
}

#pragma mark - DETextFieldValueViewControllerDelegate

- (void)updateSubportValue:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEValue *newValue = [self _valueByUpdatingComponent:subport withValue:subportValue];

  // Update grid to match
  [_anchorView setValue:newValue];

  [[self.view de_sendAction] valueChanged:newValue patch:self.path.patch port:self.path.port];
}

- (void)updateSubportValueFromScrub:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEValue *newValue = [self _valueByUpdatingComponent:subport withValue:subportValue];

  // Update grid to match
  [_anchorView setValue:newValue];

  [[self.view de_sendAction] valueChangedFromScrub:newValue patch:self.path.patch port:self.path.port];
}

- (DEValue *)_valueByUpdatingComponent:(NSUInteger)component withValue:(DEValue *)componentValue
{
  DEFloatVec2 v = [self.value floatVec2Value];
  if (component == 0) {
    v.x = [componentValue floatValue];
  } else {
    v.y = [componentValue floatValue];
  }
  return [DEValue valueWithFloatVec2:v];
}

- (void)addExtendedViewController:(DETextFieldValueViewController *)viewController
{
  // Not supporting extended mode for anchor fields
}

- (void)removeExtendedViewController
{
  // Not supporting extended mode for anchor fields
}

- (void)setEditing:(BOOL)isEditing withSubport:(NSUInteger)subport
{
  if (isEditing && subport != NSNotFound) {
    if (subport == 0) {
      [_xFieldController setEditing:YES withSubport:subport];
      [_yFieldController setEditing:NO withSubport:subport];
    } else if (subport == 1) {
      [_xFieldController setEditing:NO withSubport:subport];
      [_yFieldController setEditing:YES withSubport:subport];
    }
  }
}

@end
