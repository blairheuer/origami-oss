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

#import "DEInspectorDesignSystemRowController.h"

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEStyleLibrary.h>
#import <Inspector/DEInspectorPopupButton.h>
#import <Model/DEPortModel.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEMultiParameterAction.h>

@implementation DEInspectorDesignSystemRowController {
  DEInspectorPopupButton *_popup;
  NSArray<DEStyledSystemInfo *> *_designSystems;
  DEStyleLibrary *_styledLibrary;
  NSString *_platform;
}

- (instancetype)initWithStyleLibrary:(DEStyleLibrary *)library
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _styledLibrary = library;
  _designSystems = @[];
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _popup.viewForKeyViewLoop ];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _popup.mixed = YES;
}

- (void)onValueChange:(DEValue *)value
{
  _popup.mixed = NO;
  [self selectDesignIdentifier:[value stringValue]];
}

- (void)onPortsChange
{
  _popup = [[DEInspectorPopupButton alloc] initWithFrame:CGRectZero];

  _platform = [self.patchInfoDelegate.device.platform copy];
  _designSystems = [_styledLibrary textStyledSystemsforPlatform:_platform];

  // Add custom to popup menu at index 0
  [_popup addItemWithTitle:NSLocalizedString(@"Custom", @"Custom")];

  // Add design system styles from index 1 and onwards
  for (DEStyledSystemInfo *systemInfo in _designSystems) {
    [_popup addItemWithTitle:systemInfo.name];
  }
  [_popup addTarget:self action:@selector(onDesignSystemChanged:) forControlEvents:DEControlEventValueChanged];

  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  [_popup setEnabled:!bound && !delegated && self.isEditable];
  _row.values = @[ _popup ];
}

- (BOOL)rowSupportsPortPublishing:(DEInspectorRow *)row
{
  return NO; // Do not allow publishing Design System rows
}

- (void)onDesignSystemChanged:(DEInspectorPopupButton *)sender
{
  NSInteger selectedIndex = sender.selectedIndex;
  if (selectedIndex != -1) {
    DEStyledSystemInfo *system = nil;

    if (selectedIndex > 0) {
      system = _designSystems[selectedIndex - 1];
    }

    [[self de_sendAction] onBeginEditingForRowController:self];
    NSString *identifier = system.identifier ? system.identifier : @"";
    [[self de_sendAction] onDesignSystemChange:identifier forPlatform:_platform rowController:self];
    [[self de_sendAction] onEndEditingForRowController:self];
  }
}

- (void)selectDesignIdentifier:(NSString *)identifier
{
  NSInteger index = NSNotFound;

  if (_designSystems) {
    index = [_designSystems indexOfObjectPassingTest:^BOOL(DEStyledSystemInfo *system, NSUInteger idx, BOOL *stop) {
      return [system.identifier isEqualToString:identifier];
    }];
  }

  BOOL unsupported = NO;
  if (index == NSNotFound) {
    // If the design system doesn't exist, then it will select custom which is at index of 0
    if (identifier.length == 0) {
      index = 0;
    } else {
      unsupported = YES;
    }
  } else {
    // If a design system does exist, then we want to append the index, since the popup menu have design systems starting at index of 1
    index += 1;
  }

  if (unsupported) {
    _popup.unsupportedSelection = YES;
  } else {
    _popup.unsupportedSelection = NO;
    [_popup selectItemAtIndex:index];
  }
}

@end
