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

#import "DEInspectorJSONRowController.h"

#import <EditorLib/DEResourceDisplayProvider.h>
#import <Inspector/DEInspectorButton.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorFlexiblePlaceholder.h>
#import <JSONSourceEditor/DEJSONSourceEditor.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DEPopover.h>
#import <VisualJSONEditor/DEJVisualJSONEditorController.h>

#import "DEInspectorScrollUtils.h"

using namespace diamond::inspector;

static DEInspectorFlexiblePlaceholder *_flex()
{
  return [[DEInspectorFlexiblePlaceholder alloc] initWithFrame:CGRectZero];
}

@interface DEInspectorJSONRowController () <NSPopoverDelegate, DEJSONSourceEditorDelegate, DEJVisualJSONEditorDelegate>
@end

@implementation DEInspectorJSONRowController {
  DEInspectorButton *_button;

  DEPopover *_popover;
  NSScrollView *_editorView;
  DEJSONSourceEditor *_editorText;
  DEJVisualJSONEditorController *_visualJSONEditorController;
  DEResourceDisplayProvider *_resourceDisplayProvider;
  id _scrollObserver;

  DEValue *_value;
}

- (instancetype)initWithResourceManager:(DEResourceManager *)resourceManager
{
  self = [super init];
  if (self) {
    _resourceDisplayProvider = [[DEResourceDisplayProvider alloc] initWithResourceManager:resourceManager];

    _button = [[DEInspectorButton alloc] initWithFrame:CGRectZero];
    _button.titlePadding = NSEdgeInsetsMake(0, 2, 0, 2);
    _button.centerAlignTitle = NO;
    [_button addTarget:self
                action:@selector(onSelect:)
      forControlEvents:(DEControlEventMouseUpInside | DEControlEventKeyDown)];

    _row.values = @[ _button, _flex() ];
  }
  return self;
}

- (void)dealloc
{
  NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
  [nc removeObserver:_scrollObserver];
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _button ];
}

- (void)onValueChange:(DEValue *)value
{
  _value = value;
  NSString *contentError = unpackError(value.unstructured);
  NSString *title = contentError ? @"Error" : @"{\u2026}";
  _button.title = title;

  if (_visualJSONEditorController) {
    _visualJSONEditorController.jsonObject = value.unstructured;
  } else if (_editorText) {
    [self _setJSON];
  }
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _button.title = NSLocalizedString(@"\u2026", @"The text to show in the inspector when multiple values are selected");
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  [_button setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_button setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  [_button setBackgroundColor:palette::highlighted() forState:DEControlStateHighlighted];
  [_button setBackgroundColor:palette::highlighted() forState:DEControlStateSelected | DEControlStateHighlighted];
  _button.titleColor = palette::text(bound, delegated);
  _button.enabled = !bound && !delegated && self.isEditable;
}

- (void)onPortsChange
{
}

- (void)onSelect:(DEInspectorButton *)button
{
  scrollRowToVisible(button);

  _button.selected = !_button.selected;
  if (_button.selected) {
    [self _openPopover];
  } else {
    [self _closePopover];
  }
}

- (void)_closePopover
{
  [_popover close];
  _popover = nil;
}

- (void)_openPopover
{
  if (_popover) {
    return;
  }

  _popover = [DEPopover new];
  _popover.delegate = self;

  if (DEPreferences.visualJSONEditor) {
    _visualJSONEditorController = [[DEJVisualJSONEditorController alloc] init];
    _visualJSONEditorController.delegate = self;
    _visualJSONEditorController.selectedTabIndex = DEPreferences.lastVisualJSONEditorTab;
    _visualJSONEditorController.opaqueValueProvider = _resourceDisplayProvider;
    _visualJSONEditorController.jsonObject = _value.unstructured;

    _popover.contentViewController = _visualJSONEditorController;
    _popover.contentSize = NSMakeSize(540, 360);
  } else {
    _popover.contentViewController = [NSViewController new];

    // create the scrollable text view
    _editorView = [[NSScrollView alloc] initWithFrame:{.size = {460, 315}}];
    NSSize contentSize = [_editorView contentSize];
    [_editorView setBorderType:NSNoBorder];
    [_editorView setHasVerticalScroller:YES];
    [_editorView setHasHorizontalScroller:NO];
    [_editorView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];

    _editorText = [[DEJSONSourceEditor alloc] initWithFrame:{.origin = CGPointZero, .size = contentSize}];

    [_editorText setMinSize:NSMakeSize(0.0, contentSize.height)];
    [_editorText setMaxSize:NSMakeSize(FLT_MAX, FLT_MAX)];
    [_editorText setVerticallyResizable:YES];
    [_editorText setHorizontallyResizable:NO];
    [_editorText setAutoresizingMask:NSViewWidthSizable];
    const NSUInteger padding = 10;
    [_editorText setTextContainerInset:NSMakeSize(padding, padding)];
    [_editorText setSourceDelegate:self];

    [[_editorText textContainer] setContainerSize:NSMakeSize(contentSize.width - padding, FLT_MAX)];
    [[_editorText textContainer] setWidthTracksTextView:YES];

    [_editorView setDocumentView:_editorText];
    _popover.contentSize = _editorView.bounds.size;
    _popover.contentViewController.view = _editorView;

    [self _setJSON];
  }

  [_popover showRelativeToRect:_button.bounds ofView:_button preferredEdge:NSRectEdgeMinY];
}

- (void)_setJSON
{
  if (_editorView) {
    const NSJSONWritingOptions writingOptions =
      NSJSONWritingPrettyPrinted | NSJSONWritingFragmentsAllowed | NSJSONWritingSortedKeys;
    [_editorText setJSON:_value.unstructured withWritingOptions:writingOptions];
    [self activateSyntaxHighlight];
  }
}

#pragma mark - Syntax Highlighting

- (void)activateSyntaxHighlight
{
  [self registerScrollUpdates];
  [_editorText performSyntaxHighlight];
}

- (void)registerScrollUpdates
{
  auto __weak weakSelf = self;
  _scrollObserver = [[NSNotificationCenter defaultCenter] addObserverForName:NSScrollViewDidLiveScrollNotification
                                                                      object:_editorView
                                                                       queue:[NSOperationQueue mainQueue]
                                                                  usingBlock:^(NSNotification *note) {
                                                                    if (auto strongSelf = weakSelf) {
                                                                      [strongSelf->_editorText performSyntaxHighlight];
                                                                    }
                                                                  }];
}

#pragma mark - NSPopoverDelegate

- (void)popoverDidClose:(NSNotification *)notification
{
  if (_visualJSONEditorController) {
    [self visualJSONEditorDidEndEditing:_visualJSONEditorController];
    _visualJSONEditorController = nil;
  }

  _button.selected = NO;
  _popover = nil;
}

#pragma mark - DEJSONSourceEditorDelegate

- (void)JSONSourceEditorDidBeginEditing:(DEJSONSourceEditor *)editor
{
  [[self de_sendAction] onBeginEditingForRowController:self];
}

- (void)JSONSourceEditorDidEndEditing:(DEJSONSourceEditor *)editor
{
  id json = [editor jsonWithReadingOptions:NSJSONReadingAllowFragments];

  DEValue *const updatedValue = [DEValue valueWithUnstructured:json];
  if (![updatedValue isEqualToDEValue:_value]) {
    [[self de_sendAction] onValueChange:updatedValue rowController:self];
  }

  [[self de_sendAction] onEndEditingForRowController:self];
}

- (void)JSONSourceEditorDidEdit:(DEJSONSourceEditor *)editor
{
}

#pragma mark - DEJVisualJSONEditorDelegate

- (void)visualJSONEditorDidBeginEditing:(DEJVisualJSONEditorController *)editor
{
  [[self de_sendAction] onBeginEditingForRowController:self];
}

- (void)visualJSONEditorDidEdit:(DEJVisualJSONEditorController *)editor
{
}

- (void)visualJSONEditor:(DEJVisualJSONEditorController *)editor didSelectTabAtIndex:(NSUInteger)index
{
  DEPreferences.lastVisualJSONEditorTab = index;
}

- (void)visualJSONEditorDidEndEditing:(DEJVisualJSONEditorController *)editor
{
  id json = editor.jsonObject;
  DEValue *const updatedValue = [DEValue valueWithUnstructured:json];
  if (![updatedValue isEqualToDEValue:_value]) {
    [[self de_sendAction] onValueChange:updatedValue rowController:self];
  }

  [[self de_sendAction] onEndEditingForRowController:self];
}

@end
