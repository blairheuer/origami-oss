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

#import "DECheckmarkValueViewController.h"

#import <EditorLib/DECheckmarkButton.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <ViewUtils/DEMultiParameterAction.h>

@implementation DECheckmarkValueViewController {
  DECheckmarkButton *_checkmarkButton;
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

  return self;
}

- (void)subclassConfigureLoadedView
{
  _checkmarkButton = [[DECheckmarkButton alloc] initWithFrame:self.view.bounds];
  [_checkmarkButton setEnabled:self.isEnabled];
  [_checkmarkButton setChecked:self.value.boolValue];
  _checkmarkButton.target = self;
  _checkmarkButton.action = @selector(toggle:);
  [self.view addSubview:_checkmarkButton];
}

+ (BOOL)supportsSimplifiedStyling
{
  return NO;
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  [_checkmarkButton setStyle:style];
}

- (void)layoutDisplayValue
{
  if (_checkmarkButton) {
    [_checkmarkButton setChecked:self.value.boolValue];
  }
}

- (void)toggle:(id)sender
{
  bool on = [(DECheckmarkButton *)sender checked];

  [[self.view de_sendAction] valueChanged:[DEValue valueWithBool:on] patch:self.path.patch port:self.port.identifier];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  return [DECheckmarkButton defaultSize];
}

@end
