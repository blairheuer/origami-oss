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

#import "DEInspectorRowControllers.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <Common/DFontManager.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInspectorLayerIDUtils.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorUtils/DEMenuSearchManager.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DECheckbox.h>
#import <Inspector/DEInspectorAnchorView.h>
#import <Inspector/DEInspectorButton.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorColorWell.h>
#import <Inspector/DEInspectorFlexiblePlaceholder.h>
#import <Inspector/DEInspectorFontSearchHandler.h>
#import <Inspector/DEInspectorFontUtils.h>
#import <Inspector/DEInspectorLabel.h>
#import <Inspector/DEInspectorMediaView.h>
#import <Inspector/DEInspectorNonMenuPopupButton.h>
#import <Inspector/DEInspectorPopupButton.h>
#import <Inspector/DEInspectorRecentFontCache.h>
#import <Inspector/DEInspectorRow.h>
#import <Inspector/DEInspectorRowContentDefaultLayout.h>
#import <Inspector/DEInspectorShapeView.h>
#import <Inspector/DEInspectorSoundView.h>
#import <Inspector/DEInspectorTextField.h>
#import <Inspector/DEPulse.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEInspectorLayerPortLayoutInfo.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Utils.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceType.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DEInspectorMediaUtils.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

#import "DEInspectorScrollUtils.h"

using namespace diamond;

using namespace diamond::inspector;

static DEInspectorFlexiblePlaceholder *_flex()
{
  return [[DEInspectorFlexiblePlaceholder alloc] initWithFrame:CGRectZero];
}

@implementation DEInspectorAbstractPortRowController

- (instancetype)init
{
  self = [super init];
  if (self) {
    _row = [[DEInspectorRow alloc] initWithLayoutType:DEInspectorRowLayoutTypeHorizontal];
    _row.delegate = self;
    _row.contentLayout = [DEInspectorRowContentDefaultLayout new];
  }
  return self;
}

- (DECanvasEditorPropertyType)canvasEditorDataProperty
{
  return DECanvasEditorPropertyNone;
}

- (DEInspectorRow *)row
{
  return _row;
}

- (DEPortModel *)mainPort
{
  return self.ports.firstObject;
}

- (DETypeInfo *)typeInfo
{
  return self.mainPort.typeInfo;
}

- (NSArray<NSView *> *)keyViews
{
  return @[];
}

- (BOOL)isEditable
{
  // By default controls are not read-only
  return self.patchInfoDelegate ? self.patchInfoDelegate.canEditCurrentContainer : YES;
}

- (BOOL)rowSupportsPortPublishing:(DEInspectorRow *)row
{
  return YES; // By default rows can be published.
}

- (BOOL)rowCanPublishPortBindings:(DEInspectorRow *)row
{
  // If this row never supports port publishing, then we cannot publish now.
  if (![self rowSupportsPortPublishing:row]) {
    return NO;
  }

  // Otherwise, we can publish based on our ivar.
  return _canPublishPortBindings;
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row
{
  // If this row never supports port publishing, then we should not show the publish button.
  if (![self rowSupportsPortPublishing:row]) {
    return NO;
  }

  // Otherwise, the default behavior is to show as long as we are not bound to the entire port.
  return YES;
}

- (BOOL)rowIsPublished:(DEInspectorRow *)row
{
  return [self rowIsPublished:row forComponent:NSNotFound];
}

- (BOOL)rowIsPartiallyPublished:(DEInspectorRow *)row
{
  return [self rowIsPublished:row];
}

- (BOOL)rowIsPublishedWithIncomingConnection:(DEInspectorRow *)row
{
  return [self rowIsPublishedWithIncomingConnection:row forComponent:NSNotFound];
}

- (BOOL)rowCanPublishComponents:(DEInspectorRow *)row
{
  return NO; // By default subports cannot be published.
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  return NO; // By default we should not show publish buttons for subports.
}

- (BOOL)rowIsPublished:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  // NSNotFound indicates that we want to check the entire port, so return that.
  if (component == NSNotFound) {
    return _bindingInfo.isBoundToEntirePort;
  }
  // Otherwise, check the specific component.
  return [self.bindingInfo isComponentBound:component];
}

- (BOOL)rowIsPublishedWithIncomingConnection:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  if (![self rowIsPublished:row forComponent:component]) {
    return NO;
  }
  if (self.ports.count == 0) {
    return NO;
  }
  // If we got here, the row is "bound" as in a binding patch exists in the patch graph. But the binding patch may not yet be connected to anything. That is what we are determining here, if the binding patch actually has any incoming connection.
  DEPortModel *port = self.ports.firstObject;
  DEValue *portValue = [self.patchInfoDelegate valueForPort:port component:component];
  DEIdentifier sourcePortID = portValue.sourcePortID;
  DEPatchInstance *sourcePortPatch = [self.patchInfoDelegate.currentContainer findPatchForPortIdentifier:sourcePortID];
  return sourcePortPatch != nil && ![sourcePortPatch.prototype isEqualToString:DEPatchPrototypeLayerBinding];
}

- (BOOL)canClickComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  return _bindingInfo.isBoundToEntirePort;
}

- (BOOL)canClickLabelOfRow:(DEInspectorRow *)row
{
  // Default behavior is to publish on label click
  return [self rowCanPublishPortBindings:row];
}

- (void)onPublishRow:(DEInspectorRow *)row
{
  [[self de_sendAction] onPublishPortForRowController:self];
}

- (void)onPublishedRowClick:(DEInspectorRow *)row
{
  // We used to allow unpublishing when clicking on this but the behavior has
  // changed to click and focus the published patch in the patch editor instead
  // which is the same behavior as clicking on the label.
  [[self de_sendAction] onLabelClickForRowController:self];
  [[DEFalcoAnalytics sharedAnalytics]
    logClickOnBluePortWithLabel:row.label
                  containerType:self.patchInfoDelegate.currentContainer.containerType];
}

- (void)onPublishComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  [[self de_sendAction] onPublishSubport:component rowController:self];
}

- (void)onPublishedComponentClick:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  // We used to allow unpublishing when clicking on this but the behavior has
  // changed to click and focus the published component in the patch editor instead
  // which is the same behavior as clicking on the subport.
  [[self de_sendAction] onSubportClick:component rowController:self];
  [[DEFalcoAnalytics sharedAnalytics]
    logClickOnBluePortWithLabel:row.label
                  containerType:self.patchInfoDelegate.currentContainer.containerType];
}

- (void)onLabelClick:(DEInspectorRow *)row
{
  [[self de_sendAction] onLabelClickForRowController:self];
  if ([self rowIsPublished:row]) {
    [[DEFalcoAnalytics sharedAnalytics]
      logClickOnBluePortWithLabel:row.label
                    containerType:self.patchInfoDelegate.currentContainer.containerType];
  }
}

- (void)onValueClick:(DEInspectorRow *)row
{
  [[self de_sendAction] onValueClickForRowController:self];
  if ([self rowIsPublished:row]) {
    [[DEFalcoAnalytics sharedAnalytics]
      logClickOnBluePortWithLabel:row.label
                    containerType:self.patchInfoDelegate.currentContainer.containerType];
  }
}

- (void)onComponentClick:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  [[self de_sendAction] onSubportClick:component rowController:self];
  if ([self rowIsPublished:row forComponent:component]) {
    [[DEFalcoAnalytics sharedAnalytics]
      logClickOnBluePortWithLabel:row.label
                    containerType:self.patchInfoDelegate.currentContainer.containerType];
  }
}

- (BOOL)canEditCurrentContainer
{
  return self.patchInfoDelegate.canEditCurrentContainer;
}

- (void)didClickDisabledInspector
{
  [[self de_sendAction] didClickDisabledInspector];
}

- (void)onParentLayoutEnabledChange
{
}

- (void)onPortsChange
{
}

- (void)setBindingInfo:(DEInspectorBindingInfoModel *)bindingInfo
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_bindingInfo, bindingInfo);

  _bindingInfo = bindingInfo;

  [self onPortBindingsChange];
}

- (void)onPortBindingsChange
{
}

- (BOOL)rowControllerHandlesMultipleSelection
{
  return NO;
}

- (void)onValueChange:(nonnull DEValue *)value
{
}

- (void)onNullValueChange
{
}

- (void)onValuesChange:(nonnull NSDictionary<NSNumber *, DEValue *> *)values
{
}

@end

@interface DEInspectorColorRowController ()
@end

@implementation DEInspectorColorRowController {
  DEInspectorColorWell *_colorWell;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _colorWell = [[DEInspectorColorWell alloc] initWithFrame:CGRectZero];
    NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(onClick:)];
    [_colorWell addGestureRecognizer:click];
    DEValueScrubbingGestureRecognizer *scrub =
      [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
    [_colorWell addGestureRecognizer:scrub];
    [_colorWell setTarget:self];
    [_colorWell setAction:@selector(onColorChange:)];
    [_colorWell setEnabled:self.isEditable];
    _row.values = @[ _colorWell, _flex() ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _colorWell ];
}

- (void)onValueChange:(DEValue *)value
{
  _colorWell.value = value;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _colorWell.enabled = !bound && !delegated && self.isEditable;
  _colorWell.borderColor = palette::bigSurBorder();
  _colorWell.backgroundColor = palette::bigSurBackground(bound, delegated);
}

- (void)onPortsChange
{
}

- (void)onColorChange:(DEInspectorColorWell *)colorWell
{
  DEValue *value = colorWell.value;
  if (value) {
    [[self de_sendAction] onGradientColorChange:value rowController:self];
    return;
  }
  [[self de_sendAction] onColorChange:colorWell.color rowController:self];
}

- (void)onClick:(NSClickGestureRecognizer *)recognizer
{
  if (_colorWell.isEnabled) {
    _colorWell.typeInfo = self.typeInfo;
    [_colorWell activate:YES];
  } else {
    [self didClickDisabledInspector];
  }
}

- (void)onScrub:(DEValueScrubbingGestureRecognizer *)recognizer
{
  if (!self.isEditable) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateBegan) {
    [[self de_sendAction] valueDidBeginScrubbing];
    recognizer.initialValue = [DEValue valueWithColor:_colorWell.color];
  } else if (recognizer.state == NSGestureRecognizerStateChanged) {
    CGFloat deltaX = [recognizer translationInView:recognizer.view].x;
    DEFloat multiplier = multiplierForInteractiveScrubOfType(self.typeInfo, [NSEvent modifierFlags]);
    // Convert to HSB, adjust brightness, convert back
    DEFloat hue, saturation, brightness, alpha;
    NSColor *color = recognizer.initialValue.colorValue;
    [color getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
    brightness += deltaX * multiplier;
    NSColor *newColor = [NSColor colorWithCalibratedHue:hue saturation:saturation brightness:brightness alpha:alpha];
    [[self de_sendAction] onColorChange:newColor rowController:self];
  } else {
    [[self de_sendAction] valueDidEndScrubbing];
  }
}

- (void)setEditor:(id)editor
{
  _editor = editor;
  _colorWell.editor = editor;
}

@end

@interface DEInspectorFontRowController () <NSMenuDelegate>
@end

@implementation DEInspectorFontRowController {
  NSMenu *_menu;
  DEInspectorNonMenuPopupButton *_popup;
  DEMenuSearchManager *_fontSearchManager;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _popup = [[DEInspectorNonMenuPopupButton alloc] initWithFrame:CGRectZero];
    _popup.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
    [_popup addTarget:self
                action:@selector(_popupClick:)
      forControlEvents:(DEControlEventMouseDown | DEControlEventKeyDown)];
    [_popup addTarget:self
                action:@selector(_popupExit:)
      forControlEvents:(DEControlEventMouseUpInside | DEControlEventMouseUpOutside)];
    [_popup setEnabled:self.isEditable];
    [self _updateColors];

    _row.values = @[ _popup ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _popup ];
}

- (void)onValueChange:(DEValue *)value
{
  _popup.mixed = NO;
  _popup.title = value.stringValue;
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _popup.mixed = YES;
}

- (void)_updateColors
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _popup.enabled = !bound && !delegated && self.isEditable;
  [_popup setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_popup setBackgroundColor:palette::highlighted() forState:DEControlStateHighlighted];
  [_popup setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  _popup.titleColor = palette::text(bound, delegated);
  [_popup setArrowsColor:palette::text() forState:DEControlStateNormal];
}

- (void)onPortBindingsChange
{
  [self _updateColors];
}

- (void)onPortsChange
{
}

- (void)onMenuItemChange:(NSMenuItem *)sender
{
  [[self de_sendAction] onFontNameChange:(NSString *)sender.representedObject rowController:self];
}

#pragma mark - Menu

- (void)_popupClick:(id)sender
{
  [self _openMenu];
}

- (void)_popupExit:(id)sender
{
  [self _closeMenu];
}

- (void)menuDidClose:(NSMenu *)menu
{
  _popup.highlighted = NO;
}

- (void)_openMenu
{
  [_popup cancelMouseTracking];
  _popup.highlighted = YES;
  if (!_menu) {
    DEDocument *const document =
      [DEDocumentController sharedDocumentController].documentsOrderedFrontToBack.firstObject;
    _menu = diamond::inspector::fontMenu(@"", document.fontManager, self, @selector(onMenuItemChange:));
    _menu.delegate = self;
    _fontSearchManager =
      [[DEMenuSearchManager alloc] initWithMenu:_menu
                                    placeholder:NSLocalizedString(@"Search Fonts", @"font search placeholder string")
                                  searchHandler:[DEInspectorFontSearchHandler new]];
  }
  // Always add recent items here so we can cache most of the heavy lookup
  [DEInspectorRecentFontCache injectRecentItemsIntoMenu:_menu target:self action:@selector(onMenuItemChange:)];
  [_menu popUpMenuPositioningItem:_menu.itemArray[0] atLocation:DERectGetMid(_popup.bounds) inView:_popup];
}

- (void)_closeMenu
{
  _popup.highlighted = NO;
  [_menu cancelTracking];
}

@end

@interface DEInspectorAnchorRowController () <DEInspectorAnchorViewDelegate, NSTextFieldDelegate>
@end

// Progress-style scrubbing: 0.01 per pixel (same as Opacity)
static const DEFloat kAnchorProgressScrubMultiplier = 0.01;

@implementation DEInspectorAnchorRowController {
  DEInspectorAnchorView *_anchorView;
  DEInspectorTextField *_xField;
  DEInspectorTextField *_yField;
  DEValueScrubbingGestureRecognizer *_xScrubber;
  DEValueScrubbingGestureRecognizer *_yScrubber;
  BOOL _allowPositionUpdate;
  DEFloatVec2 _currentValue;
}

- (instancetype)initWithSupportForUpdatePosition:(BOOL)updatePostion
{
  self = [super init];
  if (self) {
    _allowPositionUpdate = updatePostion;

    _anchorView = [[DEInspectorAnchorView alloc] initWithFrame:CGRectZero];
    [_anchorView addTarget:self action:@selector(onAnchorBegin:) forControlEvents:DEControlEventMouseDown];
    [_anchorView addTarget:self action:@selector(onAnchorChange:) forControlEvents:DEControlEventValueChanged];
    [_anchorView addTarget:self
                    action:@selector(onAnchorEnd:)
          forControlEvents:(DEControlEventMouseUpInside | DEControlEventMouseUpOutside)];
    _anchorView.delegate = self;
    _anchorView.allowPositionUpdate = _allowPositionUpdate;
    [_anchorView setEnabled:self.isEditable];

    // X Field with Progress-style scrubbing
    _xField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
    _xField.units = @"X";
    _xField.delegate = self;
    _xField.selectAllOnFocus = YES;
    _xScrubber = [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(_scrubX:)];
    [_xField.viewForKeyViewLoop addGestureRecognizer:_xScrubber];

    // Y Field with Progress-style scrubbing
    _yField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
    _yField.units = @"Y";
    _yField.delegate = self;
    _yField.selectAllOnFocus = YES;
    _yScrubber = [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(_scrubY:)];
    [_yField.viewForKeyViewLoop addGestureRecognizer:_yScrubber];

    _row.values = @[ _anchorView, _xField, _yField ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _anchorView, _xField.viewForKeyViewLoop, _yField.viewForKeyViewLoop ];
}

- (void)_updateFieldDisplays
{
  _xField.value = [DEValueFormatter stringFromNumber:_currentValue.x];
  _yField.value = [DEValueFormatter stringFromNumber:_currentValue.y];
}

- (void)onValueChange:(DEValue *)value
{
  _currentValue = value.floatVec2Value;
  const CGPoint point = {_currentValue.x, _currentValue.y};
  _anchorView.mixed = NO;
  _anchorView.point = point;
  [self _updateFieldDisplays];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _xField.value = NSLocalizedString(@"\u2026", @"");
  _yField.value = NSLocalizedString(@"\u2026", @"");
  _anchorView.mixed = YES;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  [_anchorView setEnabled:!bound && !delegated && self.isEditable];
  _anchorView.borderColor = palette::anchorViewBorder(bound, delegated);
  _anchorView.selectedColor = palette::anchorCircleFill(bound, delegated);

  // Field styling
  _xField.editable = !bound && !delegated && self.isEditable;
  _yField.editable = !bound && !delegated && self.isEditable;
  _xField.textColor = palette::text(bound, delegated);
  _yField.textColor = palette::text(bound, delegated);
  _xField.unitsColor = palette::lightText();
  _yField.unitsColor = palette::lightText();
  _xField.borderColor = palette::bigSurBorder();
  _yField.borderColor = palette::bigSurBorder();
}

- (void)onPortsChange
{
  DEPortModel *port = self.ports.firstObject;

  if (port != nil && port.tag == DELayerPortTag::Anchor) {
    /*
     If the port is an anchor type, then we shouldn't allow it to update the position of the
     layer when the position port is already bounded
     */

    DEPatchInstance *patch = [self.patchInfoDelegate patchInstanceForPort:port];
    DEPatchContainer *rootPatch = self.patchInfoDelegate.currentContainer;
    DEPortModel *layerPositionPort = [patch findInputPortWithTag:DELayerPortTag::Position];
    _allowPositionUpdate = ![rootPatch isInputPortBound:layerPositionPort.identifier];
  }

  _anchorView.allowPositionUpdate = _allowPositionUpdate;
}

- (void)onAnchorBegin:(DEInspectorAnchorView *)sender
{
  [[sender window] makeFirstResponder:nil];
  [[self de_sendAction] onBeginEditingForRowController:self];
}

- (void)onAnchorEnd:(DEInspectorAnchorView *)sender
{
  [[self de_sendAction] onEndEditingForRowController:self];
}

- (void)onAnchorChange:(DEInspectorAnchorView *)sender
{
  scrollRowToVisible(_anchorView);

  const CGPoint point = sender.point;
  _currentValue = {(DEFloat)point.x, (DEFloat)point.y};
  [self _updateFieldDisplays];
  [[self de_sendAction] onAnchorPointChange:point rowController:self];
}

- (void)anchorView:(DEInspectorAnchorView *)anchorView modeChanged:(DEInspectorAnchorMode)mode
{
  // No longer need to update label text since we show numeric values
}

#pragma mark - Field Scrubbing (Progress-style)

- (void)_scrubX:(DEValueScrubbingGestureRecognizer *)recognizer
{
  [self _handleScrub:recognizer forComponent:0];
}

- (void)_scrubY:(DEValueScrubbingGestureRecognizer *)recognizer
{
  [self _handleScrub:recognizer forComponent:1];
}

- (void)_handleScrub:(DEValueScrubbingGestureRecognizer *)recognizer forComponent:(NSUInteger)component
{
  if (!self.isEditable || self.bindingInfo.isBound) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateBegan) {
    [[self de_sendAction] onBeginEditingForRowController:self];
  } else if (recognizer.state == NSGestureRecognizerStateChanged) {
    CGFloat deltaX = floor([recognizer translationInView:recognizer.view].x -
                           [recognizer previousTranslationInView:recognizer.view].x);

    // Apply Progress-style multiplier (0.01 base)
    DEFloat multiplier = kAnchorProgressScrubMultiplier;
    NSEventModifierFlags flags = [NSEvent modifierFlags];
    if (flags & NSEventModifierFlagOption) {
      multiplier *= 0.1; // Fine: 0.001
    } else if (flags & NSEventModifierFlagShift) {
      multiplier *= 10; // Coarse: 0.1
    }

    if (component == 0) {
      _currentValue.x += deltaX * multiplier;
    } else {
      _currentValue.y += deltaX * multiplier;
    }

    // Update displays
    [self _updateFieldDisplays];
    _anchorView.point = {_currentValue.x, _currentValue.y};

    // Notify change
    [[self de_sendAction] onAnchorPointChange:{_currentValue.x, _currentValue.y} rowController:self];
  } else if (recognizer.state == NSGestureRecognizerStateEnded ||
             recognizer.state == NSGestureRecognizerStateCancelled) {
    [[self de_sendAction] onEndEditingForRowController:self];
  }
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSTextField *field = notification.object;
  NSString *text = field.stringValue;
  DEFloat newValue = [text floatValue];

  if ([_xField ownsTextField:field]) {
    _currentValue.x = newValue;
  } else if ([_yField ownsTextField:field]) {
    _currentValue.y = newValue;
  }

  // Update displays
  [self _updateFieldDisplays];
  _anchorView.point = {_currentValue.x, _currentValue.y};

  // Notify change
  [[self de_sendAction] onAnchorPointChange:{_currentValue.x, _currentValue.y} rowController:self];
}

- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
  [[self de_sendAction] onBeginEditingForRowController:self];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  // Handle arrow key scrubbing (Progress-style increments)
  ScrubCommand command = scrubCommandForSelector(commandSelector, NO);
  if (command.size != ScrubSize::None) {
    auto *textField = DESafeCastToClass(control, NSTextField);
    NSUInteger component = (textField && [_xField ownsTextField:textField]) ? 0 : 1;

    DEFloat currentValue = (component == 0) ? _currentValue.x : _currentValue.y;
    DEFloat newValue = scrubPercent(currentValue, command.size, command.direction, nil);

    if (component == 0) {
      _currentValue.x = newValue;
    } else {
      _currentValue.y = newValue;
    }

    // Update displays
    [self _updateFieldDisplays];
    _anchorView.point = {_currentValue.x, _currentValue.y};

    // Notify change
    [[self de_sendAction] onAnchorPointChange:{_currentValue.x, _currentValue.y} rowController:self];
    return YES;
  }

  return NO;
}

@end

@interface DEInspectorSoundRowController () <DEInspectorSoundViewDelegate>
@end

@implementation DEInspectorSoundRowController {
  DEResourceManager *_resourceManager;
  DEInspectorSoundView *_sound;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _sound ];
}

- (instancetype)initWithResourceManager:(DEResourceManager *)resourceManager
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _resourceManager = resourceManager;

  _sound = [[DEInspectorSoundView alloc] initWithFrame:CGRectZero];
  [_sound setEnabled:self.isEditable];
  _sound.delegate = self;
  [_sound registerForDraggedTypes:@[ UTTypeFileURL.identifier ]];

  NSClickGestureRecognizer *singleClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(onClick:)];
  [_sound addGestureRecognizer:singleClick];

  NSClickGestureRecognizer *doubleClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(onDoubleClick:)];
  doubleClick.numberOfClicksRequired = 2;
  [_sound addGestureRecognizer:doubleClick];

  [_sound addTarget:self action:@selector(onDelete:) forControlEvents:DEControlEventKeyDown];
  // HACK:
  [_sound addTarget:self action:@selector(onSpace:) forControlEvents:DEControlEventValueChanged];

  _row.values = @[ _sound ];

  return self;
}

- (void)onValueChange:(DEValue *)value
{
  NSString *filename = [_resourceManager tooltipForResource:value.opaqueValue];
  _sound.mixed = NO;
  _sound.title = (filename.length > 0) ? filename : NSLocalizedString(@"None", @"");
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _sound.mixed = YES;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _sound.enabled = !bound && !delegated && self.isEditable;
  _sound.backgroundColor = palette::background(bound, delegated);
  _sound.borderColor = palette::border(bound, delegated);
  _sound.titleColor = palette::text(bound, delegated);
  _sound.tintColor = palette::text(bound, delegated);
}

- (void)onPortsChange
{
}

- (void)onSpace:(id)sender
{
  if (!_sound.enabled) {
    return;
  }

  [[self de_sendAction] onMediaDoubleClickOfType:DEResourceTypeSound rowController:self];
}

- (void)onClick:(NSClickGestureRecognizer *)recognizer
{
  if (!_sound.enabled) {
    [self didClickDisabledInspector];
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [_sound.window makeFirstResponder:_sound];
  }
}

- (void)onDoubleClick:(NSClickGestureRecognizer *)recognizer
{
  if (!_sound.enabled) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [[self de_sendAction] onMediaDoubleClickOfType:DEResourceTypeSound rowController:self];
  }
}

- (void)onDelete:(DEInspectorMediaView *)sender
{
  if (!_sound.enabled) {
    return;
  }

  [[self de_sendAction] onDeleteMediaForRowController:self];
}

- (NSDragOperation)dragOperatorForSoundView:(DEInspectorSoundView *)soundView
{
  if (!_sound.enabled) {
    return NSDragOperationNone;
  }

  return NSDragOperationCopy;
}

- (BOOL)soundView:(DEInspectorSoundView *)soundView onPerformDragOperation:(id<NSDraggingInfo>)sender
{
  if (!_sound.enabled) {
    return NO;
  }

  NSArray<NSString *> *fileTypes = [[self de_sendAction] validFileExtensionsForMediaPreviewOfType:DEResourceTypeSound];
  return handleDrag(sender, fileTypes, ^BOOL(NSURL *fileURL) {
    [[self de_sendAction] onMediaUpdatedWithURL:fileURL sourceResourceInfo:nil rowController:self];
    return YES;
  });
}

@end

#pragma mark - Media

@interface DEInspectorMediaRowController () <DEInspectorMediaViewDelegate>
@end

@implementation DEInspectorMediaRowController {
  DEResourceManager *_resourceManager;
  DEInspectorMediaView *_mediaView;
  DEInspectorLabel *_label;

  DEIdentifier _imageID;
  NSImage *_image; // loaded async
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _mediaView ];
}

- (instancetype)initWithResourceManager:(DEResourceManager *)resourceManager
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _resourceManager = resourceManager;

  _mediaView = [[DEInspectorMediaView alloc] initWithFrame:CGRectZero];
  _mediaView.delegate = self;
  [_mediaView setEnabled:self.isEditable];
  [_mediaView registerForDraggedTypes:@[ UTTypeFileURL.identifier ]];

  NSClickGestureRecognizer *singleClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(onClick:)];
  [_mediaView addGestureRecognizer:singleClick];

  NSClickGestureRecognizer *doubleClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                                    action:@selector(onDoubleClick:)];
  doubleClick.numberOfClicksRequired = 2;
  [_mediaView addGestureRecognizer:doubleClick];

  [_mediaView addTarget:self action:@selector(onDelete:) forControlEvents:DEControlEventKeyDown];
  // HACK:
  [_mediaView addTarget:self action:@selector(onSpace:) forControlEvents:DEControlEventValueChanged];

  _label = [[DEInspectorLabel alloc] initWithFrame:CGRectZero];
  _label.lineBreakMode = NSLineBreakByTruncatingMiddle;
  _label.textColor = palette::lightText();
  _row.values = @[ _mediaView, _label ];

  return self;
}

- (void)onValueChange:(DEValue *)value
{
  _mediaView.mixed = NO;
  NSString *filename = [_resourceManager tooltipForResource:value.opaqueValue];
  _label.text = (filename.length > 0) ? filename : NSLocalizedString(@"None", @"");
  _label.toolTip = filename;
  [self updateImage:value];
}

- (void)updateImage:(DEValue *)imageValue
{
  DEIdentifier resourceID = imageValue.opaqueValue;
  if (_imageID == resourceID) {
    return;
  }
  _imageID = resourceID;
  _image = nil;
  [self updateDisplayedImage];

  auto __weak weakSelf = self;
  [_resourceManager asyncImageForResourceID:resourceID
                                previewType:DEResourceManagerImagePreviewTypeInspectorPort
                       mainThreadCompletion:^(NSImage *_Nullable image) {
                         auto strongSelf = weakSelf;
                         if (strongSelf) {
                           if (strongSelf->_imageID == resourceID) {
                             strongSelf->_image = image;
                             [strongSelf updateDisplayedImage];
                           }
                         }
                       }];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _mediaView.mixed = YES;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _mediaView.enabled = !bound && !delegated && self.isEditable;
  _mediaView.backgroundColor = palette::background(bound, delegated);
  _mediaView.borderColor = palette::border(bound, delegated);
}

- (void)onPortsChange
{
}

- (void)updateDisplayedImage
{
  _mediaView.image = _image;
}

- (void)onSpace:(id)sender
{
  if (!_mediaView.enabled) {
    return;
  }

  [[self de_sendAction] onMediaDoubleClickOfType:[self.mainPort resourceType] rowController:self];
}

- (void)onClick:(NSClickGestureRecognizer *)recognizer
{
  if (!_mediaView.enabled) {
    [self didClickDisabledInspector];
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [_mediaView.window makeFirstResponder:_mediaView];
  }
}

- (void)onDoubleClick:(NSClickGestureRecognizer *)recognizer
{
  if (!_mediaView.enabled) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [[self de_sendAction] onMediaDoubleClickOfType:[self.mainPort resourceType] rowController:self];
  }
}

- (void)onDelete:(DEInspectorMediaView *)sender
{
  if (!_mediaView.enabled) {
    return;
  }

  [[self de_sendAction] onDeleteMediaForRowController:self];
}

- (NSDragOperation)dragOperatorForMediaView:(DEInspectorMediaView *)mediaView
{
  if (!_mediaView.enabled) {
    return NSDragOperationNone;
  }

  return NSDragOperationCopy;
}

- (BOOL)mediaView:(DEInspectorMediaView *)mediaView onPerformDragOperation:(id<NSDraggingInfo>)sender
{
  if (!_mediaView.enabled) {
    return NO;
  }

  NSArray<NSString *> *fileTypes =
    [[self de_sendAction] validFileExtensionsForMediaPreviewOfType:[self.mainPort resourceType]];
  return handleDrag(sender, fileTypes, ^BOOL(NSURL *fileURL) {
    [[self de_sendAction] onMediaUpdatedWithURL:fileURL sourceResourceInfo:nil rowController:self];
    return YES;
  });
}

- (nullable DEResourceInfo *)resourceInfoForCopyInMediaView:(DEInspectorMediaView *)mediaView
{
  return [_resourceManager resourceInfoForOpaque:_imageID];
}

- (void)onPasteInMediaView:(DEInspectorMediaView *)mediaView
{
  DEResourceType resourceType = [self.mainPort resourceType];
  if (resourceType != DEResourceTypeImage && resourceType != DEResourceTypeVideo) {
    return;
  }
  NSArray<NSString *> *contentTypes = [[self de_sendAction] validPastedDataContentTypesForMediaPreview];
  NSArray<NSString *> *fileTypes = [[self de_sendAction] validFileExtensionsForMediaPreviewOfType:resourceType];
  handlePaste(
    contentTypes,
    fileTypes,
    ^(NSURL *fileURL, DEResourceInfo *_Nullable sourceResourceInfo) {
      [[self de_sendAction] onMediaUpdatedWithURL:fileURL sourceResourceInfo:sourceResourceInfo rowController:self];
    },
    ^(NSData *pasteboardData, NSString *type, DEResourceInfo *_Nullable sourceResourceInfo) {
      [[self de_sendAction] onMediaUpdatedWithData:pasteboardData
                                            ofType:type
                                sourceResourceInfo:sourceResourceInfo
                                     rowController:self];
    });
}

@end

@implementation DEInspectorPulseRowController {
  DEPulse *_pulse;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _pulse = [[DEPulse alloc] initWithFrame:CGRectZero];
    [_pulse addTarget:self
                action:@selector(onPulseDown:)
      forControlEvents:(DEControlEventMouseDown | DEControlEventKeyDown)];
    [_pulse addTarget:self
                action:@selector(onPulseUp:)
      forControlEvents:(DEControlEventMouseUpInside | DEControlEventKeyUp)];
    [_pulse setEnabled:self.isEditable];
    _row.values = @[ _pulse, _flex() ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _pulse ];
}

- (void)onValueChange:(DEValue *)value
{
  _pulse.selected = value.boolValue;
  _pulse.mixed = NO;
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _pulse.mixed = YES;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _pulse.enabled = !bound && !delegated && self.isEditable;
  [_pulse setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_pulse setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  [_pulse setDotColor:palette::dot(bound, delegated) forState:DEControlStateNormal];
  [_pulse setDotColor:palette::fill(bound, delegated) forState:DEControlStateSelected];
  _pulse.pulseColor = palette::fill(bound, delegated);
}

- (void)onPortsChange
{
}

- (void)onPulseDown:(DEPulse *)pulse
{
  // Make sure that we clear focus on any other inspector ports.
  [[pulse window] makeFirstResponder:nil];

  scrollRowToVisible(pulse);

  pulse.selected = YES;
  pulse.mixed = NO;
  [[self de_sendAction] onPulse:pulse.selected rowController:self];
}

- (void)onPulseUp:(DEPulse *)pulse
{
  pulse.selected = NO;
  [[self de_sendAction] onPulse:pulse.selected rowController:self];
}

@end

@implementation DEInspectorCheckboxRowController {
  DECheckbox *_checkbox;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _checkbox = [[DECheckbox alloc] initWithFrame:CGRectZero isDelegated:self.bindingInfo.isDelegated];
    [_checkbox addTarget:self
                  action:@selector(onCheckboxChange:)
        forControlEvents:(DEControlEventMouseUpInside | DEControlEventKeyDown)];
    [_checkbox setEnabled:self.isEditable];
    _row.values = @[ _checkbox, _flex() ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _checkbox ];
}

- (void)onValueChange:(DEValue *)value
{
  _checkbox.isDelegated = self.bindingInfo.isDelegated;
  _checkbox.mixed = NO;
  _checkbox.selected = value.boolValue;
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _checkbox.isDelegated = self.bindingInfo.isDelegated;
  _checkbox.mixed = YES;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  [_checkbox setEnabled:!bound && !delegated && self.isEditable];
  [_checkbox setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_checkbox setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  [_checkbox setCheckmarkColor:palette::text(bound, delegated) forState:DEControlStateSelected];
}

- (void)onPortsChange
{
}

- (void)onCheckboxChange:(DECheckbox *)checkbox
{
  // Make sure that we clear focus on any other inspector ports.
  [[checkbox window] makeFirstResponder:nil];

  scrollRowToVisible(checkbox);

  checkbox.mixed = NO;
  checkbox.selected = !checkbox.selected;
  [[self de_sendAction] onCheckboxChange:checkbox.selected rowController:self];
}

@end

@interface DEInspectorEnableLayoutRowController () <DEInspectorCheckboxDelegate>
@end

@implementation DEInspectorEnableLayoutRowController {
  DECheckbox *_checkbox;
  DEInspectorLabel *_label;
  DEValue *_currentValue;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _checkbox = [[DECheckbox alloc] initWithFrame:CGRectZero isDelegated:self.bindingInfo.isDelegated];
    [_checkbox addTarget:self
                  action:@selector(onLayoutEnableChange:)
        forControlEvents:(DEControlEventMouseUpInside | DEControlEventKeyDown)];
    _checkbox.allowAlternateModeUpdates = YES;
    _checkbox.delegate = self;
    [_checkbox setEnabled:self.isEditable];
    _label = [[DEInspectorLabel alloc] initWithFrame:CGRectZero];
    _row.values = @[ _checkbox, _label ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _checkbox ];
}

static NSString *_labelForUpdateABC(DEValue *value, DEInspectorCheckboxMode mode)
{
  if (mode == DEInspectorCheckboxModeAlternate && !value.boolValue) {
    return @"Don't use smart layout";
  }
  return @"";
}

- (void)onValueChange:(DEValue *)value
{
  _checkbox.selected = value.boolValue;
  _checkbox.mixed = NO;
  _currentValue = value;
  _label.text = _labelForUpdateABC(_currentValue, _checkbox.mode);
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _label.text = _labelForUpdateABC(_currentValue, DEInspectorCheckboxModeDefault);
  _checkbox.mixed = YES;
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _checkbox.enabled = !bound && !delegated && self.isEditable;
  [_checkbox setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_checkbox setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  [_checkbox setCheckmarkColor:palette::text(bound, delegated) forState:DEControlStateSelected];
  _label.textColor = palette::lightText();
}

- (void)onPortsChange
{
}

- (void)onLayoutEnableChange:(DECheckbox *)checkbox
{
  // Make sure that we clear focus on any other inspector ports.
  [[checkbox window] makeFirstResponder:nil];

  scrollRowToVisible(checkbox);

  checkbox.mixed = NO;
  checkbox.selected = !checkbox.selected;
  _currentValue = [DEValue valueWithBool:checkbox.selected];
  _label.text = _labelForUpdateABC(_currentValue, _checkbox.mode);
  [[self de_sendAction] onLayoutEnabledChange:checkbox.selected rowController:self];
}

- (void)checkbox:(DECheckbox *)anchorView modeChanged:(DEInspectorCheckboxMode)mode
{
  _label.text = _labelForUpdateABC(_currentValue, _checkbox.mode);
}

@end

@implementation DEInspectorEnumerationRowController {
  DEInspectorPopupButton *_popup;
  NSArray<NSString *> *_popupOptions;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _popup = [[DEInspectorPopupButton alloc] initWithFrame:CGRectZero];
    [_popup addTarget:self action:@selector(onEnumChange:) forControlEvents:DEControlEventValueChanged];
    [_popup setEnabled:self.isEditable];
    _row.values = @[ _popup ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _popup.viewForKeyViewLoop ];
}

- (void)onValueChange:(DEValue *)value
{
  _popup.mixed = NO;
  [_popup selectItemAtIndex:value.integerValue];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _popup.mixed = YES;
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
  DEPortEditorData *editorData = self.ports.firstObject.editorData;
  NSMutableArray<NSString *> *newPopupOptions = [NSMutableArray array];
  for (NSString *optionTitle in editorData.enumOptions) {
    [newPopupOptions addObject:optionTitle];
  }

  if (![newPopupOptions isEqualToArray:_popupOptions]) {
    _popupOptions = newPopupOptions;
    [_popup removeAllItems];
    [_popup addItemsWithTitlesAndTooltipIndex:_popupOptions];
  }
}

- (void)onEnumChange:(DEInspectorPopupButton *)sender
{
  _popup.mixed = NO;
  NSInteger selectedIndex = sender.selectedIndex;
  if (selectedIndex != -1) {
    [[self de_sendAction] onEnumChange:selectedIndex rowController:self];
  }
}

@end

@implementation DEInspectorLayerIDRowController {
  __weak id<DECurrentContainerProvider> _currentContainerProvider;
  DEInspectorNonMenuPopupButton *_popup;
  DEIdentifier _selectedIdentifier; // DEIdentifierInvalid for "none" and -1 for mixed
}

- (instancetype)initWithCurrentContainerProvider:(id<DECurrentContainerProvider>)currentContainerProvider
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _currentContainerProvider = currentContainerProvider;

  // We use DEInspectorNonMenuPopupButton so that we can lazily create the NSMenu
  // when the user clicks, rather than creating it pre-emptively all the time. It
  // is an expensive menu to create because it has all the layer names in it.
  _popup = [[DEInspectorNonMenuPopupButton alloc] initWithFrame:CGRectZero];

  [_popup setEnabled:self.isEditable];

  [_popup addTarget:self action:@selector(_popupTapped:) forControlEvents:DEControlEventMouseUpInside];

  _row.values = @[ _popup ];
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _popup ];
}

- (void)onValueChange:(DEValue *)value
{
  _popup.mixed = NO;
  _selectedIdentifier = value.identifierValue;

  _popup.title = nameForLayerMenuItem(
    _selectedIdentifier, _currentContainerProvider.currentContainer, _currentContainerProvider.composition);
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _popup.mixed = YES;
  _selectedIdentifier = -1; // To signal "mixed"
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _popup.enabled = !bound && !delegated && self.isEditable;
  [_popup setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_popup setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  _popup.titleColor = palette::text(bound, delegated);
  [_popup setArrowsColor:palette::text() forState:DEControlStateNormal];
}

- (void)onPortsChange
{
}

- (void)_popupTapped:(id)sender
{
  DEDropdownMenu m = menuItemsForLayersOfContainer(_selectedIdentifier,
                                                   _currentContainerProvider.currentContainer,
                                                   _currentContainerProvider.composition,
                                                   self,
                                                   @selector(layerIDMenuOptionPicked:));

  [m.menu de_popUpMenuPositioningItem:m.selectedItem atLocation:CGPointZero inView:_popup];
}

- (void)layerIDMenuOptionPicked:(NSMenuItem *)option
{
  if (![option.representedObject isKindOfClass:[NSNumber class]]) {
    DEReportMustFix(@"MenuItem representedObject should have been a number but it was %@",
                    [option.representedObject class]);
    return;
  }
  NSNumber *layerID = option.representedObject;
  _popup.mixed = NO;
  [[self de_sendAction] onLayerIDChange:layerID rowController:self];
}

@end

@implementation DEInspectorPathRowController {
  DEInspectorShapeView *_shape;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _shape = [[DEInspectorShapeView alloc] initWithFrame:CGRectZero];
    _row.values = @[ _shape ];
  }
  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[];
}

- (void)onValueChange:(DEValue *)value
{
  _shape.title = @"";
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _shape.title = NSLocalizedString(@"\u2026", @"The text to show in the inspector when multiple values are selected");
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _shape.fillColor = palette::shapeFill(bound, delegated);
  _shape.borderColor = palette::shapeBorder(bound, delegated);
  _shape.textColor = palette::text(bound, delegated);
}

- (void)onPortsChange
{
}

@end

@implementation DEInspectorTextAttributesRowController

- (NSArray<NSView *> *)keyViews
{
  return @[];
}

- (void)onValueChange:(DEValue *)value
{
}

- (void)onPortBindingsChange
{
  // TODO: Not sure how this implementation would be, but it will need some design work first.
}

- (void)onPortsChange
{
}

@end

@implementation DEInspectorLayerEffectsRowController
@end

@implementation DEInspectorRawDataRowController
@end
