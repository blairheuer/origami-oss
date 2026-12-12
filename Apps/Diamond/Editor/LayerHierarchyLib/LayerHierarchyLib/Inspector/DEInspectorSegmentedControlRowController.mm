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

#import "DEInspectorSegmentedControlRowController.h"

#import <Inspector/DEInspectorSegmentedControl.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <ViewUtils/DEMultiParameterAction.h>

// Map with SegmentedControl icons image names based on port tag and enum position:
static DIdentifierDictionary<NSArray<NSString *> *> *_segmentedControlImageNames = [DIdentifierDictionary
  newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *_Nonnull scopedMutableDict) {
    scopedMutableDict[DELayerPortTag::FlexDirection] =
      @[ @"Layout.Direction.Vertical", @"Layout.Direction.Horizontal", @"Layout.Direction.Grid" ];
    scopedMutableDict[DELayerPortTag::TextAlignment] = @[
      @"Typography.Alignment.Left",
      @"Typography.Alignment.Center",
      @"Typography.Alignment.Right",
      @"Typography.Alignment.Justify"
    ];
    scopedMutableDict[DELayerPortTag::TextDecorator] = @[
      @"Typography.Decoration.None",
      @"Typography.Decoration.Underline - Single",
      @"Typography.Decoration.Underline - Double",
      @"Typography.Decoration.StrikeThrough - Single",
      @"Typography.Decoration.StrikeThrough - Double"
    ];
    scopedMutableDict[DELayerPortTag::TextTransform] = @[
      @"Typography.Transform.None",
      @"Typography.Transform.Uppercase",
      @"Typography.Transform.Lowercase",
      @"Typography.Transform.Capitalize"
    ];
    scopedMutableDict[DELayerPortTag::VerticalAlignment] = @[
      @"Typography.Vertical Alignment.Top",
      @"Typography.Vertical Alignment.Middle",
      @"Typography.Vertical Alignment.Bottom"
    ];
    scopedMutableDict[DELayerPortTag::SublayerStacking] =
      @[ @"Content.SublayerStacking.FirstOnTop", @"Content.SublayerStacking.LastOnTop" ];
  }];

@interface DEInspectorSegmentedControlRowController ()
@end

@implementation DEInspectorSegmentedControlRowController {
  DEInspectorSegmentedControl *_segmentedControl;
  NSArray<NSString *> *_titles;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _segmentedControl = [[DEInspectorSegmentedControl alloc] initWithFrame:CGRectZero];
    _segmentedControl.isDelegated = self.bindingInfo.isDelegated;
    [_segmentedControl addTarget:self action:@selector(onSegmentChange:) forControlEvents:DEControlEventValueChanged];
    _row.values = @[ _segmentedControl ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _segmentedControl.viewForKeyViewLoop ];
}

- (void)onValueChange:(DEValue *)value
{
  _segmentedControl.mixed = NO;
  _segmentedControl.isDelegated = self.bindingInfo.isDelegated;
  [_segmentedControl selectItemAtIndex:value.integerValue];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _segmentedControl.mixed = YES;
  _segmentedControl.isDelegated = self.bindingInfo.isDelegated;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _segmentedControl.enabled = !bound && !delegated && self.isEditable;
  _segmentedControl.isDelegated = delegated;
}

- (void)onPortsChange
{
  DEPortEditorData *editorData = self.ports.firstObject.editorData;
  NSMutableArray<NSString *> *newTitles = [NSMutableArray array];
  for (NSString *title in editorData.enumOptions) {
    [newTitles addObject:title];
  }
  _segmentedControl.isDelegated = self.bindingInfo.isDelegated;

  if (![newTitles isEqualToArray:_titles]) {
    _titles = newTitles;
    auto imageNames = _segmentedControlImageNames[self.ports.firstObject.tag];
    [_segmentedControl replaceItemsWithImageNames:imageNames andTooltips:_titles];
  }
}

- (void)onSegmentChange:(DEInspectorSegmentedControl *)sender
{
  _segmentedControl.mixed = NO;
  NSInteger selectedIndex = sender.selectedIndex;
  if (selectedIndex != -1) {
    [[self de_sendAction] onEnumChange:selectedIndex rowController:self];
  }
  [_segmentedControl selectItemAtIndex:selectedIndex];
}

@end
