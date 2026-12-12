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

#import "DEValueInspectorPopoverController.h"

#import <EditorLib/DEPatchEditorView.h>
#import <EditorLib/DEValueInspectorDesignConstants.h>
#import <EditorLib/DEValueInspectorViewController.h>
#import <Model/DEPortModel.h>
#import <ViewUtils/DEPopover.h>

@implementation DEValueInspectorPopoverController {
  NSPopover *_valueInspectorPopover;
  BOOL _isLoopedValue;
  NSArray<DEValue *> *_values;
}

- (instancetype)initWithDelegate:(DEPatchEditorView *)delegate
                         patchId:(DEIdentifier)patchId
                       portModel:(DEPortModel *)portModel
                          values:(NSArray<DEValue *> *)values
                 modelController:(DEModelController *)modelController
                 resourceManager:(DEResourceManager *)resourceManager
                  valueFormatter:(DEValueFormatter *)valueFormatter
                       container:(DEPatchContainer *)container
               selectedLoopIndex:(NSUInteger)selectedLoopIndex
                   isLoopedValue:(BOOL)isLoopedValue
                         isInput:(BOOL)isInput
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _isLoopedValue = isLoopedValue;

  DEValueInspectorViewController *valueInspector = [DEValueInspectorViewController new];
  valueInspector.delegate = delegate;
  valueInspector.patchId = patchId;
  valueInspector.dictionaryPortId = portModel.identifier;
  valueInspector.portModel = portModel;
  valueInspector.modelController = modelController;
  valueInspector.resourceManager = resourceManager;
  valueInspector.valueFormatter = valueFormatter;
  valueInspector.currentContainer = container;
  valueInspector.selectedLoopIndex = selectedLoopIndex;
  valueInspector.isLoopedValue = isLoopedValue;
  valueInspector.isInput = isInput;
  _valueInspector = valueInspector;

  DEPopover *p = [DEPopover new];
  p.delegate = delegate;
  p.contentViewController = _valueInspector;
  p.behavior = NSPopoverBehaviorApplicationDefined;
  _valueInspectorPopover = p;

  _valueInspector.popover = _valueInspectorPopover;
  [self setValues:values];

  return self;
}

+ (NSWindow *)detachableWindowForPopover:(NSPopover *)popover
{
  const NSWindowStyleMask styleMask = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable |
    NSWindowStyleMaskFullSizeContentView;
  const NSRect rect = [NSWindow contentRectForFrameRect:popover.contentViewController.view.bounds styleMask:styleMask];
  NSWindow *window = [[NSWindow alloc] initWithContentRect:rect
                                                 styleMask:styleMask
                                                   backing:NSBackingStoreBuffered
                                                     defer:YES];
  window.movableByWindowBackground = YES;
  // The window should not be released when closed. This is a detail noted in the sample project
  // for using detachableWindowForPopover: and without this we crash on close due to over-release.
  window.releasedWhenClosed = NO;

  // Make only the close button show up.
  window.titleVisibility = NSWindowTitleHidden;
  window.titlebarAppearsTransparent = YES;
  [window standardWindowButton:NSWindowMiniaturizeButton].hidden = YES;
  [window standardWindowButton:NSWindowZoomButton].hidden = YES;

  // Make transparent so that the rounded corners work
  window.opaque = NO;
  window.backgroundColor = [NSColor clearColor];

  // Copy over the old value inspector to a new one
  DEValueInspectorViewController *oldValueInspector = (DEValueInspectorViewController *)popover.contentViewController;
  DEValueInspectorViewController *newValueInspector = [oldValueInspector copyForDetachedWindow];
  newValueInspector.isDetaching = YES;
  window.contentViewController = newValueInspector;

  // Use the initial popover size as the minimum to preserve the original appearance
  CGSize initialContentSize = popover.contentSize;
  const CGFloat headerAndFooterHeight = kHeaderHeight + kShowButtonHeightWithPadding;
  window.contentMinSize = CGSizeMake(initialContentSize.width, initialContentSize.height + headerAndFooterHeight);

  return window;
}

- (void)setPatchId:(DEIdentifier)patchId
{
  _valueInspector.patchId = patchId;
}

- (DEIdentifier)patchId
{
  return _valueInspector.patchId;
}

- (void)setDictionaryPortId:(DEIdentifier)portId
{
  _valueInspector.dictionaryPortId = portId;
}

- (DEIdentifier)dictionaryPortId
{
  return _valueInspector.dictionaryPortId;
}

- (NSPopover *)popover
{
  return _valueInspectorPopover;
}

- (BOOL)popoverShown
{
  return _valueInspectorPopover.shown;
}

- (void)setValues:(NSArray<DEValue *> *)values
{
  _values = values;
  [_valueInspector setValues:_values];
}

- (void)hideValueInspector
{
  _valueInspectorPopover.delegate = nil;
  [_valueInspectorPopover close];
}

- (void)showValueInspector:(DEPatchEditorView *)delegate
{
  _valueInspectorPopover.delegate = delegate;
}

- (void)showRelativeToRect:(CGRect)rect ofView:(NSView *)view preferredEdge:(NSRectEdge)edge
{
  [_valueInspectorPopover showRelativeToRect:rect ofView:view preferredEdge:edge];
}

- (void)closePopover
{
  _valueInspector = nil;
  if (_valueInspectorPopover) {
    [_valueInspectorPopover close];
    _valueInspectorPopover = nil;
  }
}

@end
