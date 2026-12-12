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

#import "DEInspectorSegmentedControl.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

using namespace diamond;

static NSColor *_highlightedColor(BOOL delegated)
{
  if (delegated) {
    return [NSColor deDelegatedPrimary];
  } else {
    return [NSColor deUIWhite100];
  }
}

@implementation DEInspectorSegmentedControl {
  NSSegmentedControl *_segmentedControl;
  NSArray<NSImage *> *_images;
  NSArray<NSImage *> *_highlightedImages;
  BOOL _userInteractionEnabled;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _userInteractionEnabled = YES;
  _segmentedControl = [NSSegmentedControl segmentedControlWithLabels:@[]
                                                        trackingMode:NSSegmentSwitchTrackingSelectOne
                                                              target:self
                                                              action:@selector(_onSegmentChange:)];
  [_segmentedControl setSegmentStyle:NSSegmentStyleAutomatic];
  [self addSubview:_segmentedControl];

  return self;
}

- (void)setIsDelegated:(BOOL)isDelegated
{
  _isDelegated = isDelegated;
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return _userInteractionEnabled ? [super hitTest:aPoint] : nil;
}

#pragma mark - Properties

- (void)setMixed:(BOOL)mixed
{
  DSetterReturnIfSameValue(_mixed, mixed);
  _mixed = mixed;

  if (_mixed) {
    [_segmentedControl setSelectedSegment:-1];
    [self _clearImages];
  }
  [self setEnabled:!mixed];
  [_segmentedControl setSelectedSegment:-1];
  [_segmentedControl setNeedsDisplay:YES];
}

- (void)setUnsupportedSelection:(BOOL)unsupportedSelection
{
  DSetterReturnIfSameValue(_unsupportedSelection, unsupportedSelection);
  _unsupportedSelection = unsupportedSelection;

  [_segmentedControl setSelectedSegment:-1];
  [self setEnabled:!unsupportedSelection];
  [_segmentedControl setNeedsDisplay:YES];
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)setEnabled:(BOOL)enabled
{
  _userInteractionEnabled = enabled;
  [self _refreshImages];
  [self selectItemAtIndex:_segmentedControl.selectedSegment];
}

- (NSView *)viewForKeyViewLoop
{
  return _segmentedControl;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 28};
}

- (void)layout
{
  [super layout];
  _segmentedControl.frame = self.bounds;
  for (int i = 0; i < _segmentedControl.segmentCount; i++) {
    [_segmentedControl setWidth:[self _segmentWidth] forSegment:i];
  }
}

#pragma mark - Misc

- (void)addItemWithTitle:(NSString *)itemTitle
{
  [self addItemsWithTitles:@[ itemTitle ]];
}

- (void)addItemsWithTitles:(NSArray<NSString *> *)itemTitles
{
  int previousCount = _segmentedControl.segmentCount;
  int newSegmentCount = previousCount + itemTitles.count;
  [_segmentedControl setSegmentCount:newSegmentCount];
  for (int i = 0; i < itemTitles.count; i++) {
    NSString *title = itemTitles[i];
    [_segmentedControl setLabel:title forSegment:i + previousCount];
    [_segmentedControl setToolTip:_toolTipWithIndex(title, i) forSegment:i + previousCount];
  }
}

- (void)replaceItemsWithTitles:(NSArray<NSString *> *)itemTitles
{
  [_segmentedControl setSegmentCount:itemTitles.count];
  for (int i = 0; i < itemTitles.count; i++) {
    NSString *title = itemTitles[i];
    [_segmentedControl setLabel:title forSegment:i];
    [_segmentedControl setToolTip:_toolTipWithIndex(title, i) forSegment:i];
  }
}

- (void)insertItemWithTitle:(NSString *)title atIndex:(NSInteger)index
{
  [_segmentedControl setLabel:title forSegment:index];
  [_segmentedControl setToolTip:_toolTipWithIndex(title, index) forSegment:index];
}

- (void)addItemWithImageName:(NSString *)imageName andTooltip:(NSString *)tooltip
{
  [self addItemsWithImageNames:@[ imageName ] andTooltips:@[ tooltip ]];
}

- (void)addItemsWithImageNames:(NSArray<NSString *> *)imageNames andTooltips:(NSArray<NSString *> *)tooltips
{
  if (imageNames.count != tooltips.count) {
    DECReportMustFix(@"Number of items in imageNames and number of items in tooltips, don't match (%ld != %ld)",
                     imageNames.count,
                     tooltips.count);
    return;
  }
  int previousCount = _segmentedControl.segmentCount;
  int newSegmentCount = previousCount + imageNames.count;
  [_segmentedControl setSegmentCount:newSegmentCount];

  NSMutableArray<NSImage *> *images = [NSMutableArray arrayWithArray:_images];
  NSMutableArray<NSImage *> *highlightedImages = [NSMutableArray arrayWithArray:_highlightedImages];
  NSColor *highlightedColor = _highlightedColor(_isDelegated);
  for (int i = 0; i < imageNames.count; i++) {
    NSImage *image = [self.class bundleImageNamed:imageNames[i]];
    [image setTemplate:YES];
    if (image == nil) {
      DECReportWarning(
        @"Image with name '%@' not found. Make sure image is in the bundle or if created from `DEInspectorSegmentedControlRowController` make sure it is named as specified in DEInspectorSegmentedControlRowController._imageNamesForPortValues:portName:andEditorData:",
        imageNames[i]);
    } else {
      [_segmentedControl setImage:image forSegment:i + previousCount];
      [images addObject:image];
      [highlightedImages addObject:[image tintWithColor:highlightedColor]];
    }
    [_segmentedControl setToolTip:_toolTipWithIndex(tooltips[i], i) forSegment:i + previousCount];
  }
  _images = images;
  _highlightedImages = highlightedImages;
}

- (void)replaceItemsWithImageNames:(NSArray<NSString *> *)imageNames andTooltips:(NSArray<NSString *> *)tooltips
{
  if (imageNames.count != tooltips.count || imageNames.count == 0) {
    DECReportMustFix(@"Number of items in imageNames and number of items in tooltips, don't match (%ld != %ld)",
                     imageNames.count,
                     tooltips.count);
    return;
  }
  [_segmentedControl setSegmentCount:imageNames.count];

  NSMutableArray<NSImage *> *images = [NSMutableArray new];
  NSMutableArray<NSImage *> *highlightedImages = [NSMutableArray new];
  CGFloat segmentWidth = [self _segmentWidth];
  NSColor *highlightedColor = _highlightedColor(_isDelegated);
  for (int i = 0; i < imageNames.count; i++) {
    NSImage *image = [self.class bundleImageNamed:imageNames[i]];
    if (image == nil) {
      DECReportWarning(
        @"Image with name '%@' not found. Make sure image is in the bundle or if created from `DEInspectorSegmentedControlRowController` make sure it is named as specified in DEInspectorSegmentedControlRowController._imageNamesForPortValues:portName:andEditorData:",
        imageNames[i]);
    } else {
      [image setTemplate:YES];
      [_segmentedControl setImage:image forSegment:i];
      [images addObject:image];
      [highlightedImages addObject:[image tintWithColor:highlightedColor]];
    }
    [_segmentedControl setToolTip:_toolTipWithIndex(tooltips[i], i) forSegment:i];
    [_segmentedControl setWidth:segmentWidth forSegment:i];
  }
  _images = images;
  _highlightedImages = highlightedImages;
}

- (void)insertItemWithImageName:(NSString *)imageName andTooltip:(NSString *)tooltip atIndex:(NSInteger)index
{
  NSImage *image = [self.class bundleImageNamed:imageName];
  [image setTemplate:YES];
  if (image == nil) {
    DECReportWarning(
      @"Image with name '%@' not found. Make sure image is in the bundle or if created from `DEInspectorSegmentedControlRowController` make sure it is named as specified in DEInspectorSegmentedControlRowController._imageNamesForPortValues:portName:andEditorData:",
      imageName);
  } else {
    [_segmentedControl setImage:image forSegment:index];
    NSMutableArray<NSImage *> *images = [NSMutableArray new];
    NSMutableArray<NSImage *> *highlightedImages = [NSMutableArray new];
    [images replaceObjectAtIndex:index withObject:image];
    [highlightedImages replaceObjectAtIndex:index withObject:[image tintWithColor:_highlightedColor(_isDelegated)]];
    _images = images;
    _highlightedImages = highlightedImages;
  }
  [_segmentedControl setToolTip:_toolTipWithIndex(tooltip, index) forSegment:index];
}

- (void)selectItemAtIndex:(NSInteger)index
{
  if (index >= _segmentedControl.segmentCount || index < 0) { // selected an invalid value
    [_segmentedControl setSelectedSegment:-1];
    [self _clearImages];
    return;
  }
  if (index >= 0 && _highlightedImages.count == _segmentedControl.segmentCount) {
    for (int i = 0; i < _segmentedControl.segmentCount; i++) {
      [_segmentedControl setImage:(i == index ? _highlightedImages[i] : _images[i]) forSegment:i];
    }
  }
  [_segmentedControl setSelectedSegment:index];
}

- (NSInteger)selectedIndex
{
  return _segmentedControl.selectedSegment;
}

#pragma mark - Actions

- (void)_onSegmentChange:(NSSegmentedControl *)sender
{
  [self sendActionsForControlEvent:DEControlEventValueChanged];
}

#pragma mark - Helpers

- (void)_refreshImages
{
  if (_images.count == 0) {
    return;
  }
  NSMutableArray<NSImage *> *images = [NSMutableArray new];
  NSColor *disabledOrNormalColor = _userInteractionEnabled ? [NSColor deUIBlack60] : [NSColor deUIBlack30];
  for (int i = 0; i < _segmentedControl.segmentCount; i++) {
    NSImage *image = _images[i];
    [image setTemplate:YES];
    [images addObject:[image tintWithColor:disabledOrNormalColor]];
  }
  _images = images;
}

static NSString *_toolTipWithIndex(NSString *title, int index)
{
  return [NSString stringWithFormat:@"%@ (%d)", title, index];
}

- (void)_clearImages
{
  if (_segmentedControl.segmentCount != _images.count) {
    return;
  }
  for (int i = 0; i < _segmentedControl.segmentCount; i++) {
    [_segmentedControl setImage:_images[i] forSegment:i];
  }
}

- (CGFloat)_segmentWidth
{
  const CGFloat multiplier = 3;
  const CGFloat padding = 1;
  const CGFloat segmentWidth =
    floor((_segmentedControl.frame.size.width - ((_segmentedControl.segmentCount * multiplier) + padding)) /
          _segmentedControl.segmentCount);
  return segmentWidth;
}

@end
