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

#import "DEAutocompleteVectorValueViewController.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEAutocompleteValueViewController.h>
#import <EditorLib/DEDimensionEditingHelpers.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DETextField.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEConnectionDraggingTarget.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <ViewUtils/DEMultiParameterAction.h>

@interface DEAutocompleteVectorValueViewController () <DEAutocompleteValueViewControllerDelegate>
@end

@implementation DEAutocompleteVectorValueViewController {
  NSArray<DEAutocompleteValueViewController *> *_subportViewControllers;
  NSArray<DETextField *> *_labelViews;
  NSTextAlignment _alignment;
  DEAutocompleteValueViewController *_extendedViewController;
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

  _alignment = isInput ? NSTextAlignmentLeft : NSTextAlignmentRight;

  std::optional<CGSize> childCustomSize = [self.class vectorChildCustomSizeForCustomSize:customSize
                                                                                    port:self.port
                                                                                location:self.location
                                                                              components:2];

  NSMutableArray<DEAutocompleteValueViewController *> *subportViewControllers = [NSMutableArray new];
  for (NSUInteger idx = 0; idx < 2; idx++) {
    DEAutocompleteValueViewController *autocompleteValueViewController =
      [[DEAutocompleteValueViewController alloc] initWithPort:model
                                                   identifier:identifier
                                                      isInput:isInput
                                                     location:DEPortValueLocationSubport
                                                   customSize:childCustomSize
                                                 bindingModel:bindingModel
                                                        style:style
                                                    component:idx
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
    autocompleteValueViewController.extendedViewBackgroundColor = self.extendedViewBackgroundColor;
    autocompleteValueViewController.subportDelegate = self;
    [subportViewControllers addObject:autocompleteValueViewController];
  }
  _subportViewControllers = [subportViewControllers copy];

  return self;
}

- (void)subclassConfigureLoadedView
{
  // Setup all the subviews
  NSArray<NSString *> *labels = [DEValueFormatter labelTextsForTypeInfo:self.typeInfo];

  NSMutableArray<DETextField *> *labelViews = [NSMutableArray new];
  for (NSUInteger idx = 0; idx < _subportViewControllers.count; ++idx) {
    // Setup delegate
    _subportViewControllers[idx].portValueViewControllerDelegate = self.portValueViewControllerDelegate;

    // Add label view
    DETextField *label = [[DETextField alloc] initWithFrame:NSZeroRect];
    label.enabled = NO;
    label.editable = NO;
    [label setStringValue:labels[idx]];
    [label setBezeled:NO];
    [self.view addSubview:label];
    [labelViews addObject:label];

    // Add value view
    NSView *valueView = _subportViewControllers[idx].view;
    [self.view addSubview:valueView];
  }
  _labelViews = [labelViews copy];

  [self layoutDisplayValue];
}

- (void)updateStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super updateStyle:style];

  // We have to update the style on all our subcontrollers.
  for (DEAutocompleteValueViewController *const subportVC in _subportViewControllers) {
    [subportVC updateStyle:style];
  }
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  for (DETextField *label in _labelViews) {
    [label setFont:style.font];
    label.foregroundColor = style.parentLabelTextColor;
  }

  [self _layoutSubportViewControllersWithStyle:style];
}

- (void)_layoutSubportViewControllersWithStyle:(const DEPortValueComponentStylingAttributes &)style
{
  // Determine label with and divide the remaining space up for value width.
  const NSUInteger componentCount = _subportViewControllers.count;
  const CGFloat labelLength = (CGFloat)[DEValueFormatter labelLengthForTypeInfo:self.typeInfo];
  const CGFloat labelWidth = labelLength * style.fieldHeight();
  const CGSize labelSize = CGSizeMake(labelWidth, style.fieldHeight());

  std::optional<CGSize> childCustomSize = [self.class vectorChildCustomSizeForCustomSize:self.customSize
                                                                                    port:self.port
                                                                                location:self.location
                                                                              components:componentCount];
  const CGFloat valueWidth = childCustomSize.has_value()
    ? childCustomSize->width
    : floor((self.view.frame.size.width - componentCount * labelWidth) / componentCount);

  CGPoint offset = CGPointZero;
  for (NSUInteger idx = 0; idx < componentCount; ++idx) {
    // Update label view
    DETextField *labelView = _labelViews[idx];
    labelView.frame = (CGRect) {
      .origin = offset,
      .size = labelSize,
    };
    offset.x += labelWidth;

    // Update value view
    DEAutocompleteValueViewController *subportViewController = _subportViewControllers[idx];
    [subportViewController updateViewOrigin:offset];
    subportViewController.customSize = childCustomSize;
    offset.x += valueWidth;
  }
  [self layoutDisplayValue];
}

+ (BOOL)supportsCustomSize
{
  return YES;
}

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [self _layoutSubportViewControllersWithStyle:style];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  return [self.class defaultSizeVectorTextFieldForPort:port location:location];
}

- (BOOL)isExtendable
{
  return NO;
}

- (void)setValue:(DEValue *)value
{
  // Cast value to expected type if needed
  if (value.type != self.typeInfo.type) {
    if (self.typeInfo.type == DEValueType::SPACING_VEC2) {
      value = [DEValue valueWithSpacingVec2:value.spacingVec2Value];
    } else if (self.typeInfo.type == DEValueType::DIMENSION_VEC2) {
      value = [DEValue valueWithDimensionVec2:value.dimensionVec2Value];
    } else {
      DEReportMustFix(@"Not a valid type");
    }
  }
  [super setValue:value];
}

- (void)layoutDisplayValue
{
  for (DEAutocompleteValueViewController *autocompleteValueViewController in _subportViewControllers) {
    autocompleteValueViewController.value = self.value;
  }
  if (_extendedViewController) {
    _extendedViewController.value = self.value;
  }
}

- (void)setEditing:(BOOL)isEditing withSubport:(NSUInteger)subport
{
  if (isEditing && (subport != NSNotFound)) {
    for (int i = 0; i < _subportViewControllers.count; i++) {
      if (i == subport) {
        [_subportViewControllers[i] setEditing:isEditing withSubport:subport];
      } else {
        [_subportViewControllers[i] setEditing:NO withSubport:subport];
      }
    }
    if (_extendedViewController) {
      if (_extendedViewController.componentIndex == subport) {
        [_extendedViewController setEditing:isEditing withSubport:subport];
      } else {
        [_extendedViewController setEditing:NO withSubport:subport];
      }
    }
  }
}

- (NSUInteger)vectorCount
{
  return _subportViewControllers.count;
}

- (NSUInteger)componentIndexOfComponentView:(NSView *)view
{
  for (NSUInteger idx = 0; idx < _subportViewControllers.count; idx++) {
    if (_subportViewControllers[idx].view == view) {
      return idx;
    }
  }
  return NSNotFound;
}

- (DEPortValueViewController *)getPortValueViewControllerForComponentIndex:(NSUInteger)componentIndex
{
  if (componentIndex == NSNotFound || componentIndex >= _subportViewControllers.count) {
    return nil;
  }
  return _subportViewControllers[componentIndex];
}

#pragma mark - DETextFieldValueViewControllerDelegate

- (void)updateSubportValue:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEValue *newValue = [self _getValueForScrub:subportValue subport:subport];
  [[self.view de_sendAction] valueChanged:newValue patch:self.path.patch port:self.path.port];
}

- (void)updateSubportValueFromScrub:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEValue *newValue = [self _getValueForScrub:subportValue subport:subport];
  [[self.view de_sendAction] valueChangedFromScrub:newValue patch:self.path.patch port:self.path.port];
}

- (DEValue *)_getValueForScrub:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEValue *currentValue = self.value;
  DEValue *newValue;
  if (self.typeInfo.type == DEValueType::SPACING_VEC2) {
    if (subport == 0) {
      const auto spacingX = subportValue.spacingValue;
      newValue = [DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2(spacingX, currentValue.spacingVec2Value.y)];
    } else if (subport == 1) {
      const auto spacingY = subportValue.spacingValue;
      newValue = [DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2(currentValue.spacingVec2Value.x, spacingY)];
    } else {
      DEReportMustFix(@"Subport is not valid");
    }
  } else if (self.typeInfo.type == DEValueType::DIMENSION_VEC2) {
    if (subport == 0) {
      const auto dimensionX = subportValue.dimensionValue;
      newValue =
        [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2(dimensionX, currentValue.dimensionVec2Value.y)];
    } else if (subport == 1) {
      const auto dimensionY = subportValue.dimensionValue;
      newValue =
        [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2(currentValue.dimensionVec2Value.x, dimensionY)];
    } else {
      DEReportMustFix(@"Subport is not valid");
    }
  } else {
    DEReportMustFix(@"Value type is not valid for this port");
  }
  return newValue;
}

- (void)addExtendedViewController:(DEAutocompleteValueViewController *)viewController
{
  _extendedViewController = viewController;
  viewController.value = self.value;
  viewController.extendedViewBackgroundColor = self.extendedViewBackgroundColor;
}

- (void)removeExtendedViewController
{
  _extendedViewController = nil;
}

@end
