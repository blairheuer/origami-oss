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

#import "DEInspectorPositionTypeRowController.h"

#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorPopupButton.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEMultiParameterAction.h>

using namespace diamond::inspector;

@interface DEInspectorPositionTypeRowController ()
@end

@implementation DEInspectorPositionTypeRowController {
  DEInspectorPopupButton *_popup;
  NSArray<NSString *> *_popupTitles;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _popup = [[DEInspectorPopupButton alloc] initWithFrame:CGRectZero];
    [_popup addTarget:self action:@selector(onEnumChange:) forControlEvents:DEControlEventValueChanged];
    [_row setValues:@[ _popup ] canPublishComponents:YES];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _popup.viewForKeyViewLoop ];
}

- (void)onValueChange:(DEValue *)value
{
  [_popup selectItemAtIndex:value.integerValue];
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _popup.enabled = !bound && !delegated && self.isEditable;
  [_popup setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_popup setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  _popup.textColor = palette::text(bound, delegated);
  [_popup setArrowsColor:palette::text() forState:DEControlStateNormal];
}

- (void)onPortsChange
{
  DEPortModel *port = self.ports.firstObject;
  NSArray<NSString *> *newPopupTitles = port.editorData.enumOptions;

  if (![newPopupTitles isEqualToArray:_popupTitles]) {
    [_popup removeAllItems];
    _popupTitles = [newPopupTitles copy];
    [_popup addItemsWithTitlesAndTooltipIndex:_popupTitles];
  }
}

- (void)onEnumChange:(DEInspectorPopupButton *)sender
{
  NSInteger selectedIndex = sender.selectedIndex;
  if (selectedIndex != -1) {
    [[self de_sendAction] onEnumChange:selectedIndex rowController:self];
  }
}

- (BOOL)rowCanPublishComponents:(DEInspectorRow *)row
{
  return !self.bindingInfo.isBoundToEntirePort;
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row
{
  return NO; // Do not show publish button since we show it on subport
}

- (BOOL)canClickLabelOfRow:(DEInspectorRow *)row
{
  return NO; // We do not have a label, so don't allow clicking in that area.
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  // Even though this is technically binding the whole port we want the button to appear next to the control
  // as we don't show a label for this port
  return component == 0;
}

- (BOOL)rowIsPublished:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  if (component == NSNotFound) {
    // Even though this may be technically binding the whole port, we want the button to appear next to the control
    // as we don't show a label for this port, so we never consider the whole port published.
    return NO;
  }
  // Even though this may be technically binding the whole port, we want the button to appear next to the control
  // as we don't show a label for this port, so return true for the 0th component if bound to whole port.
  return self.bindingInfo.isBoundToEntirePort && component == 0;
}

- (void)onPublishComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  // Sneakily publish the whole row
  [[self de_sendAction] onPublishPortForRowController:self];
}

@end
