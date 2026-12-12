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

#import "DEExtendedPortValueViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEAutocompleteValueViewController.h>
#import <EditorLib/DEFontValueViewController.h>
#import <EditorLib/DEJSONValueViewController.h>
#import <EditorLib/DETextFieldValueViewController.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>

@interface DEExtendedPortValueViewController () <DEFontValueViewControllerDelegate, DEJSONValueViewControllerDelegate>

@end

@implementation DEExtendedPortValueViewController {
  NSView *_extendedValueView;
  BOOL _forceEditingOnLayoutFinish;
  NSUInteger _componentIndex;
  CALayer *_backgroundLayer;
}

- (instancetype)initWithPortValueViewController:(DEPortValueViewController *)portValueViewController
                                resourceManager:(DEResourceManager *)resourceManager
                                 valueFormatter:(DEValueFormatter *)valueFormatter
                             currentContainerID:(DEIdentifier)currentContainerID
                                modelController:(DEModelController *)modelController
                                 componentIndex:(NSUInteger)componentIndex
                                        editing:(BOOL)editing
                                          force:(BOOL)force
{
  self = [super init];
  if (!self) {
    return nil;
  }

  DEPortValueViewController *const extendedValueViewController =
    [portValueViewController copyForExtendedWithResourceManager:resourceManager
                                                 valueFormatter:valueFormatter
                                             currentContainerID:currentContainerID
                                                modelController:modelController
                                                 componentIndex:componentIndex];
  [extendedValueViewController layoutDisplayValue];

  if (auto *const textFieldValueViewController =
        DESafeCastToClass(extendedValueViewController, DETextFieldValueViewController)) {
    if (componentIndex != NSNotFound) {
      auto *originalTextFieldValueViewController =
        DESafeCastToClass(portValueViewController, DETextFieldValueViewController);
      if (originalTextFieldValueViewController.subportDelegate) {
        textFieldValueViewController.subportDelegate = originalTextFieldValueViewController.subportDelegate;
        [originalTextFieldValueViewController.subportDelegate addExtendedViewController:textFieldValueViewController];
      }
    }
  } else if (auto *const autocompleteValueViewController =
               DESafeCastToClass(extendedValueViewController, DEAutocompleteValueViewController)) {
    if (componentIndex != NSNotFound) {
      auto *originalAutocompleteValueViewController =
        DESafeCastToClass(portValueViewController, DEAutocompleteValueViewController);
      if (originalAutocompleteValueViewController.subportDelegate) {
        autocompleteValueViewController.subportDelegate = originalAutocompleteValueViewController.subportDelegate;
        [originalAutocompleteValueViewController.subportDelegate
          addExtendedViewController:autocompleteValueViewController];
      }
    }
  } else if (auto *const extendedFontValueViewController =
               DESafeCastToClass(extendedValueViewController, DEFontValueViewController)) {
    extendedFontValueViewController.fontDelegate = self;
  } else if (auto *const extendedJSONValueViewController =
               DESafeCastToClass(extendedValueViewController, DEJSONValueViewController)) {
    extendedJSONValueViewController.jsonDelegate = self;
  }

  _extendedValueViewController = extendedValueViewController;
  _originalPortValueViewController = portValueViewController;
  _extendedValueView = extendedValueViewController.view;

  _componentIndex = componentIndex;
  _forceEditingOnLayoutFinish = (editing == YES);

  return self;
}

- (void)loadView
{
  self.view = [[NSView alloc] initWithFrame:_extendedValueView.frame];
  [self.view setWantsLayer:YES];
  self.view.layer.cornerRadius = 4;

  if (!deColorEnabled()) {
    _backgroundLayer = [CALayer new];
    _backgroundLayer.frame = self.view.bounds;
    _backgroundLayer.borderWidth = 1;
    _backgroundLayer.cornerRadius = 4;
    [self.view.layer addSublayer:_backgroundLayer];
  }

  [self.view addSubview:_extendedValueView];
}

- (void)viewWillLayout
{
  [super viewWillLayout];

  // If using the new colors, then we need to set the patch background color behind to avoid
  // the transparency of the port background showing the port behind it.
  // TODO: For some reason, this isn't getting the right appearance and is stuck with
  // the first one ever used unless I use this method to set it. Investigate why and try to remove.
  [self.view.effectiveAppearance performAsCurrentDrawingAppearance:^{
    self.view.layer.backgroundColor = deColorOr([DEColor backgroundPatchPorts], [NSColor clearColor]).CGColor;
  }];

  if (!deColorEnabled()) {
    _backgroundLayer.backgroundColor = _extendedValueViewController.extendedViewBackgroundColor.CGColor;
    _backgroundLayer.borderColor = [NSColor colorWithWhite:1. alpha:0.5].CGColor;
  }
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  if (_forceEditingOnLayoutFinish) {
    [_extendedValueViewController setEditing:YES withSubport:_componentIndex];
  }
}

- (void)closeExtendedTextField
{
  [_extendedValueViewController setEditing:NO withSubport:NSNotFound];
  _originalPortValueViewController = nil;
  _extendedValueViewController = nil;

  if (_extendedValueView) {
    [_extendedValueView removeFromSuperview];
    _extendedValueView = nil;
  }
}

- (BOOL)isEditing
{
  return _extendedValueViewController.isEditing;
}

#pragma mark DEFontValueViewControllerDelegate

- (void)extendedValueViewDidClickFont:(DEFontValueViewController *)extendedViewController
{
  auto *originalFontValueViewController =
    DESafeCastToClass(_originalPortValueViewController, DEFontValueViewController);
  if (originalFontValueViewController) {
    [originalFontValueViewController openFontMenu];
  }
  DEReportMustFixIfNil(
    originalFontValueViewController,
    @"The original/non-extended port value view controller either doesn't exist or is not a DEFontValueViewController");
}

#pragma mark DEJSONValueViewControllerDelegate

- (void)extendedValueViewDidClickJSON:(DEJSONValueViewController *)extendedViewController
{
  auto *originalJSONValueViewController =
    DESafeCastToClass(_originalPortValueViewController, DEJSONValueViewController);
  if (originalJSONValueViewController) {
    [originalJSONValueViewController showJSONPopover];
  }
  DEReportMustFixIfNil(
    originalJSONValueViewController,
    @"The original/non-extended port value view controller either doesn't exist or is not a DEJSONValueViewController");
}

@end
