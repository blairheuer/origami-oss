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

#import "DEInspectorSizeRowController.h"

#import <EditorLib/DEDimensionEditingHelpers.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSImage+DEAdditions.h>
#import <ViewUtils/DEImageButton.h>
#import <ViewUtils/DEMultiParameterAction.h>

@interface DEImageButton (AspectRatio) <DEUIWithSizeConstraints>
@end

@implementation DEImageButton (AspectRatio)

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = 20, .height = 20};
}

@end

@implementation DEInspectorSizeRowController {
  DEImageButton *_constrainAspectRatioButton;
  BOOL _supportsAspectRatioConstraining;
  NSArray<DEValue *> *_values;
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
                        portController:(id<DEAutocompleteVectorPortController>)portController
                         contentLayout:(id<DEInspectorRowContentLayout>)contentLayout
{
  self = [super initWithValueFormatter:valueFormatter portController:portController contentLayout:contentLayout];
  if (self) {
    _constrainAspectRatioButton = [[DEImageButton alloc] initWithFrame:CGRectZero];
    [_constrainAspectRatioButton addTarget:self action:@selector(onClick:) forControlEvents:DEControlEventMouseDown];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  NSArray<NSView *> *superViews = [super keyViews];

  if (_supportsAspectRatioConstraining) {
    return [superViews arrayByAddingObject:_constrainAspectRatioButton];
  } else {
    return superViews;
  }
}

- (void)onClick:(DEImageButton *)button
{
  [self _updateButtonImage];
  [[self de_sendAction] onConstrainAspectRatioChange:![self isAspectRatioConstrained] forRowController:self];
}

- (void)onValueChange:(DEValue *)value
{
  [super onValueChange:value];
  _values = @[ value ];
  [self _updateButtonEnabled];
  [self _updateButtonImage];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  [super onValuesChange:values];
  _values = [values allValues];
  [self _updateButtonEnabled];
  [self _updateButtonImage];
}

- (void)onPortBindingsChange
{
  [super onPortBindingsChange];

  [self _updateButtonEnabled];
}

- (void)onPortsChange
{
  [super onPortsChange];

  BOOL supportsAspectRatioConstraining = [self.patchInfoDelegate selectedPatchesSupportAspectRatioConstraining];
  if (_supportsAspectRatioConstraining == supportsAspectRatioConstraining) {
    return;
  }
  _supportsAspectRatioConstraining = supportsAspectRatioConstraining;

  [self _updateButtonImage];
  _row.buttons = _supportsAspectRatioConstraining ? @[ _constrainAspectRatioButton ] : @[];
}

- (BOOL)shouldShowButton
{
  return self.ports.count == 1;
}

- (BOOL)isAspectRatioConstrained
{
  return [self.ports any:^BOOL(DEPortModel *obj) {
    return obj.editorData.isAspectRatioConstrained;
  }];
}

- (void)_updateButtonImage
{
  auto *const imageName = self.isAspectRatioConstrained ? @"size-constrained" : @"size-unconstrained";
  auto *const image = [[self.class bundleImageNamed:imageName] withTemplate:YES];
  [_constrainAspectRatioButton setImage:image forState:DEControlStateNormal];
}

- (void)_updateButtonEnabled
{
  BOOL enabled = [self shouldShowButton] && !self.bindingInfo.isBound && [_values all:^BOOL(DEValue *obj) {
                   return diamond::dimension::helpers::DEDimensionHasFixedSize(obj.dimensionVec2Value.x) &&
                     diamond::dimension::helpers::DEDimensionHasFixedSize(obj.dimensionVec2Value.y);
                 }];
  _constrainAspectRatioButton.enabled = enabled;
  CGFloat alpha;
  if (![self shouldShowButton]) {
    alpha = 0.0f;
  } else {
    if (enabled) {
      alpha = 1.0f;
    } else {
      alpha = 0.35f;
    }
  }
  _constrainAspectRatioButton.alphaValue = alpha;
}

- (void)notifyValuesChanged:(NSDictionary<NSNumber *, DEValue *> *)values
               subportIndex:(NSUInteger)subportIndex
              rowController:(id<DEInspectorPortRowController>)rowController
{
  [[self de_sendAction] onSizeChanged:values subportIndex:subportIndex rowController:self];
}

@end
