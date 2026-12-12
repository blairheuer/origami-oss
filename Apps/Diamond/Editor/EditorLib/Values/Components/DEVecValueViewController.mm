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

#import "DEVecValueViewController.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DETextField.h>
#import <EditorLib/DETextFieldValueViewController.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <Model/DELayerPortModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <ViewUtils/DEMultiParameterAction.h>

@interface DEVecValueViewController () <DETextFieldValueViewControllerDelegate>
@end

@implementation DEVecValueViewController {
  NSArray<DETextFieldValueViewController *> *_subportViewControllers;
  NSArray<DETextField *> *_labelViews;
  DETextFieldValueViewController *_extendedViewController;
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

  _subportViewControllers = [NSArray new];
  NSMutableArray<DETextFieldValueViewController *> *subportViewControllers = [NSMutableArray new];
  NSUInteger numberOfValueViewControllersToInitialize = 0;
  if (self.port.typeInfo.type == DEValueType::VEC2) {
    numberOfValueViewControllersToInitialize = 2;
  } else if (self.port.typeInfo.type == DEValueType::VEC3) {
    numberOfValueViewControllersToInitialize = 3;
  } else if (self.port.typeInfo.type == DEValueType::VEC4) {
    numberOfValueViewControllersToInitialize = 4;
  }

  std::optional<CGSize> childCustomSize =
    [self.class vectorChildCustomSizeForCustomSize:customSize
                                              port:self.port
                                          location:self.location
                                        components:numberOfValueViewControllersToInitialize];

  for (int idx = 0; idx < numberOfValueViewControllersToInitialize; idx++) {
    DETextFieldValueViewController *textFieldValueViewController =
      [[DETextFieldValueViewController alloc] initWithPort:model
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
    textFieldValueViewController.extendedViewBackgroundColor = self.extendedViewBackgroundColor;
    textFieldValueViewController.subportDelegate = self;
    [subportViewControllers addObject:textFieldValueViewController];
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
  for (DETextFieldValueViewController *const subportVC in _subportViewControllers) {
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

  if (_extendedViewController) {
    [_extendedViewController applyStyle:style];
  }
}

- (void)_layoutSubportViewControllersWithStyle:(const DEPortValueComponentStylingAttributes &)style
{
  // Determine label with and divide the remaining space up for value width.
  const NSUInteger componentCount = _subportViewControllers.count;
  const CGFloat labelLength = (CGFloat)[DEValueFormatter labelLengthForTypeInfo:self.typeInfo];
  const CGFloat labelWidth = 1.5 * labelLength * style.font.pointSize;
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
    DETextFieldValueViewController *subportViewController = _subportViewControllers[idx];
    [subportViewController updateViewOrigin:offset];
    subportViewController.customSize = childCustomSize;
    offset.x += valueWidth;
  }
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
    if (self.typeInfo.type == DEValueType::VEC2) {
      value = [DEValue valueWithFloatVec2:value.floatVec2Value];
    } else if (self.typeInfo.type == DEValueType::VEC3) {
      value = [DEValue valueWithFloatVec3:value.floatVec3Value];
    } else if (self.typeInfo.type == DEValueType::VEC4) {
      value = [DEValue valueWithFloatVec4:value.floatVec4Value];
    } else {
      DEReportMustFix(@"Not a valid type");
      return;
    }
  }
  [super setValue:value];
}

- (void)layoutDisplayValue
{
  for (DETextFieldValueViewController *textFieldValueViewController in _subportViewControllers) {
    textFieldValueViewController.value = self.value;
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
  DEValue *value = [self valueAfterSubportUpdate:subportValue subport:subport];
  [[self.view de_sendAction] valueChanged:value patch:self.path.patch port:self.path.port];
}

- (void)updateSubportValueFromScrub:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEValue *value = [self valueAfterSubportUpdate:subportValue subport:subport];
  [[self.view de_sendAction] valueChangedFromScrub:value patch:self.path.patch port:self.path.port];
}

- (DEValue *)valueAfterSubportUpdate:(DEValue *)subportValue subport:(NSUInteger)subport
{
  DEFloatVec4 v = self.value.floatVec4Value;
  DEFloat *vs[] = {&v.x, &v.y, &v.z, &v.w};
  *vs[subport] = subportValue.floatValue;
  return [self valueFromRawValue:v];
}

- (DEValue *)valueFromRawValue:(DEFloatVec4)_rawValue
{
  if (self.port.typeInfo.type == DEValueType::VEC2) {
    return [DEValue valueWithFloatVec2:{_rawValue.x, _rawValue.y}];
  }
  if (self.port.typeInfo.type == DEValueType::VEC3) {
    return [DEValue valueWithFloatVec3:{_rawValue.x, _rawValue.y, _rawValue.z}];
  }
  if (self.port.typeInfo.type == DEValueType::VEC4) {
    return [DEValue valueWithFloatVec4:_rawValue];
  }
  return nil;
}

- (void)addExtendedViewController:(DETextFieldValueViewController *)viewController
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
