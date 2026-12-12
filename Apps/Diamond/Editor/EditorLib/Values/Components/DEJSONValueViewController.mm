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

#import "DEJSONValueViewController.h"

#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <JSONSourceEditor/DEJSONSourceEditor.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/DEColor.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DEPopover.h>
#import <VisualJSONEditor/DEJVisualJSONEditorController.h>

#import "DEResourceDisplayProvider.h"

const NSUInteger kDEJSONEditorPadding = 10;
const NSUInteger kDEJSONValueWidth = 27;

@interface DEJSONValueViewController () <NSPopoverDelegate, DEJSONSourceEditorDelegate, DEJVisualJSONEditorDelegate>
@end

@implementation DEJSONValueViewController {
  DEExtendableTextField *_valueTextField;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  DEPopover *_popover;
  NSScrollView *_editorView;
  DEJSONSourceEditor *_editorText;
  DEJVisualJSONEditorController *_visualJSONEditorController;
  DEResourceDisplayProvider *_resourceDisplayProvider;
  id _scrollObserver;
  NSTextAlignment _alignment;
  DEResourceManager *_resourceManager;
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

  _resourceManager = resourceManager;
  _alignment = isInput ? NSTextAlignmentLeft : NSTextAlignmentRight;

  return self;
}

- (void)subclassConfigureLoadedView
{
  _valueTextField = [[DEExtendableTextField alloc] initWithFrame:self.view.bounds];
  [_valueTextField setEnabled:YES]; // Always enabled to allow clicking for popover.
  [_valueTextField setEditable:NO];
  [_valueTextField setEditingAppearance:NO];
  [_valueTextField setStringValue:self.displayString];
  [_valueTextField setBezeled:NO];
  [_valueTextField setAlignment:_alignment];
  [_valueTextField setUseShadowTruncation:YES];
  [_valueTextField setExtended:self.isExtended];
  [self.view addSubview:_valueTextField];

  if (self.locationIsPatch) {
    _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clicked:)];
    [_valueTextField addGestureRecognizer:_clickGestureRecognizer];
  }
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  [_valueTextField setFont:style.font];
  [_valueTextField setForegroundColor:style.fieldColor];
  [_valueTextField setBackgroundColor:(deColorEnabled() ? style.parentBackground : [NSColor clearColor])];
  [_valueTextField setTextTruncationFadeoutColor:style.parentBackground];
  [_valueTextField setTextTruncationShadowColor:style.textTruncationShadowColor];
  [_valueTextField setHoverBackgroundColor:style.hoverBackground];
  [_valueTextField setHoverForegroundColor:style.hoverForeground];
  [self setStyleForExtendableTextField:_valueTextField isExtended:self.isExtended baseStyle:style];
}

+ (BOOL)supportsCustomSize
{
  return YES;
}

- (BOOL)isExtendable
{
  return NO;
}

- (BOOL)isBordered
{
  return YES;
}

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setFrameSize:viewSize];
  [_valueTextField setNeedsLayout];
}

- (void)didSetIsExtended:(BOOL)isExtended withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setExtended:isExtended];
  [self setStyleForExtendableTextField:_valueTextField isExtended:isExtended baseStyle:style];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  if (location == DEPortValueLocationExtendedSubport) {
    // Reuse the extended size for text fields when extended.
    return [self defaultSizeSingleTextFieldForPort:port location:location];
  } else {
    const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
    return {kDEJSONValueWidth, style.fieldHeight()};
  }
}

- (void)layoutDisplayValue
{
  [_valueTextField setStringValue:self.displayString];
}

- (void)valueDidUpdate
{
  [self _updateJSON];
  [self _updateVisualJSON];
}

- (NSString *)displayString
{
  id unstructuredObj = self.value.unstructured;
  if (unpackError(unstructuredObj)) {
    return NSLocalizedString(@"Error", @"Text to show when JSON value is not valid.");
  } else if (auto *const asDictionary = DESafeDictionary(unstructuredObj)) {
    if (asDictionary.count) {
      return NSLocalizedString(@"{...}", @"Text to show when JSON value is a non-empty dictionary.");
    } else {
      return NSLocalizedString(@"{}", @"Text to show when JSON value is an empty dictionary.");
    }
  } else if (auto *const asArray = DESafeArray(unstructuredObj)) {
    if (asArray.count) {
      return NSLocalizedString(@"[...]", @"Text to show when JSON value is a non-empty array.");
    } else {
      return NSLocalizedString(@"[]", @"Text to show when JSON value is an empty array.");
    }
  } else if (auto *const asString = DESafeCastToClass(unstructuredObj, NSString)) {
    return asString;
  } else if (auto *const asNumber = DESafeNumber(unstructuredObj); asNumber != nil) {
    // If this was encoded as a boolean, then we want to show true/false.
    if (diamond::engine::nsNumberIsBoolean(asNumber)) {
      return [asNumber boolValue] ? @"true" : @"false";
    }
    // Note: This just gets the string from the NSNumber instead of going through
    // DEValueFormatter because it is simpler and a lot of the edge cases there do not
    // apply here. This could mean it would render different from a numeric port, so
    // if that happens, start here.
    return asNumber.stringValue;
  } else {
    // This should not happen, but is a reasonable fallback for other values that
    // could be shoved into a JSON but were not seen as invalid for some reason.
    return NSLocalizedString(@"...", @"Default text to show for JSON value.");
  }
}

- (void)dealloc
{
  [self unregisterScrollUpdates];
}

- (void)clicked:(NSClickGestureRecognizer *)click
{
  if (click.state == NSGestureRecognizerStateRecognized) {
    if (self.isExtended) {
      [self.jsonDelegate extendedValueViewDidClickJSON:self];
    } else {
      [self showJSONPopover];
    }
  }
}

- (void)showJSONPopover
{
  [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];

  if (!_popover) {
    _popover = [DEPopover new];
    _popover.delegate = self;

    if (DEPreferences.visualJSONEditor) {
      _visualJSONEditorController = [[DEJVisualJSONEditorController alloc] init];
      _visualJSONEditorController.delegate = self;
      _visualJSONEditorController.readOnly = !self.isEnabled;
      _visualJSONEditorController.selectedTabIndex = DEPreferences.lastVisualJSONEditorTab;
      _resourceDisplayProvider = [[DEResourceDisplayProvider alloc] initWithResourceManager:_resourceManager];
      _visualJSONEditorController.opaqueValueProvider = _resourceDisplayProvider;
      _visualJSONEditorController.jsonObject = self.value.unstructured;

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
      [_editorView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];

      _editorText = [[DEJSONSourceEditor alloc] initWithFrame:NSMakeRect(0, 0, contentSize.width, contentSize.height)];

      [_editorText setMinSize:NSMakeSize(0.0, contentSize.height)];
      [_editorText setMaxSize:NSMakeSize(FLT_MAX, FLT_MAX)];
      [_editorText setVerticallyResizable:YES];
      [_editorText setHorizontallyResizable:NO];
      [_editorText setAutoresizingMask:NSViewWidthSizable];
      [_editorText setTextContainerInset:NSMakeSize(kDEJSONEditorPadding, kDEJSONEditorPadding)];
      [_editorText setSourceDelegate:self];

      [[_editorText textContainer] setContainerSize:NSMakeSize(contentSize.width - kDEJSONEditorPadding, FLT_MAX)];
      [[_editorText textContainer] setWidthTracksTextView:YES];

      [_editorView setDocumentView:_editorText];
      _popover.contentSize = _editorView.bounds.size;
      _popover.contentViewController.view = _editorView;

      if (!self.isEnabled) {
        [_editorText setEditable:NO];
        [_editorText setPlaceHolderString:@"{}"];
      }

      [self _updateJSON];
    }

    [_popover showRelativeToRect:self.view.bounds ofView:self.view preferredEdge:NSRectEdgeMinY];
  }
}

#pragma mark - Syntax Highlight

- (void)registerScrollUpdates
{
  auto __weak weakSelf = self;
  _scrollObserver = [[NSNotificationCenter defaultCenter] addObserverForName:NSScrollViewDidLiveScrollNotification
                                                                      object:_editorView
                                                                       queue:[NSOperationQueue mainQueue]
                                                                  usingBlock:^(NSNotification *_Nonnull note) {
                                                                    auto strongSelf = weakSelf;
                                                                    if (!strongSelf) {
                                                                      return;
                                                                    }
                                                                    [strongSelf->_editorText performSyntaxHighlight];
                                                                  }];
}

- (void)unregisterScrollUpdates
{
  if (_scrollObserver) {
    [[NSNotificationCenter defaultCenter] removeObserver:_scrollObserver];
    _scrollObserver = nil;
  }
}

- (void)activateSyntaxHighlight
{
  [self registerScrollUpdates];
  [_editorText performSyntaxHighlight];
}

- (void)_updateJSON
{
  if (_editorText) {
    const NSJSONWritingOptions writingOptions =
      NSJSONWritingPrettyPrinted | NSJSONWritingFragmentsAllowed | NSJSONWritingSortedKeys;
    [_editorText setJSON:self.value.unstructured withWritingOptions:writingOptions];
    [self activateSyntaxHighlight];
  }
}

- (void)_updateVisualJSON
{
  if (_visualJSONEditorController) {
    _visualJSONEditorController.jsonObject = self.value.unstructured;
  }
}

#pragma mark - DEJSONSourceEditorDelegate

- (void)JSONSourceEditorDidBeginEditing:(DEJSONSourceEditor *)editor
{
  // No-op
}

- (void)JSONSourceEditorDidEndEditing:(DEJSONSourceEditor *)editor
{
  id json = [editor jsonWithReadingOptions:NSJSONReadingAllowFragments];

  DEValue *const updatedValue = [DEValue valueWithUnstructured:json];
  if (![updatedValue isEqualToDEValue:self.value]) {
    [[self.view de_sendAction] valueChanged:updatedValue patch:self.path.patch port:self.port.identifier];
  }

  [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
}

- (void)JSONSourceEditorDidEdit:(nonnull DEJSONSourceEditor *)editor
{
  // No-op
}

#pragma mark - DEJVisualJSONEditorDelegate

- (void)visualJSONEditorDidBeginEditing:(DEJVisualJSONEditorController *)editor
{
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
  if (![updatedValue isEqualToDEValue:self.value]) {
    [[self.view de_sendAction] valueChanged:updatedValue patch:self.path.patch port:self.port.identifier];
  }

  [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
}

#pragma mark - NSPopoverDelegate

- (void)popoverDidClose:(NSNotification *)notification
{
  if (_visualJSONEditorController) {
    [self visualJSONEditorDidEndEditing:_visualJSONEditorController];
    _visualJSONEditorController = nil;
  }

  _popover = nil;

  [self unregisterScrollUpdates];
  // This is a bit Hacky but needed, without this with a pretty large JSON file
  // during the dealloc phase the TextView does a lot of weird inner layout that blocks the main thread for several minutes
  // resulting in the BBOD (Beach Ball Of Death)
  [_editorText setJSON:@{} withWritingOptions:NSJSONWritingPrettyPrinted];

  _editorText = nil;
  _editorView = nil;

  if (self.path) {
    [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
  }
}

@end
