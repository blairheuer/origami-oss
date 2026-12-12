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

#import "DEConnectionValueViewController.h"

#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <ViewUtils/DEImageView.h>
#import <ViewUtils/DELayerUtils.h>

@implementation DEConnectionValueViewController {
  DEImageView *_imageView;
  NSColor *_imageColor;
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

  _imageColor = [NSColor blackColor];

  return self;
}

- (void)subclassConfigureLoadedView
{
  _imageView = [[DEImageView alloc] initWithFrame:self.view.bounds];
  [self.view addSubview:_imageView];
}

+ (BOOL)supportsSimplifiedStyling
{
  return NO;
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  _imageColor = style.fieldColor;
  [self _updateConnectionImage];
}

- (void)layoutDisplayValue
{
  if (_imageView) {
    [self _updateConnectionImage];
  }
}

- (void)_updateConnectionImage
{
  auto *const patchIndexPathValue = [self.value patchIndexPathValue];
  const BOOL connected = patchIndexPathValue != nil && !patchIndexPathValue.enginePatchIndexPath.empty();

  NSImageSymbolConfiguration *const config = [[NSImageSymbolConfiguration
    configurationWithPointSize:13.
                        weight:NSFontWeightRegular
                         scale:NSImageSymbolScaleSmall]
    configurationByApplyingConfiguration:[NSImageSymbolConfiguration configurationWithPaletteColors:@[ _imageColor ]]];

  _imageView.image = [[NSImage imageWithSystemSymbolName:@"personalhotspot"
                                accessibilityDescription:@"connection"] imageWithSymbolConfiguration:config];

  // Fade when no connection value.
  _imageView.alphaValue = connected ? 1. : .5;
}

- (BOOL)isBordered
{
  // Subclasses should override where needed.
  return NO;
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  return CGSizeMake(15., 15.);
}

@end
