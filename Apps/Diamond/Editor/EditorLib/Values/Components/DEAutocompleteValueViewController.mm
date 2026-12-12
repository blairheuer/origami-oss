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

#import "DEAutocompleteValueViewController.h"

#import <vector>

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEAutocompletePortController.h>
#import <EditorLib/DEDimensionAutocompletePortController.h>
#import <EditorLib/DEDimensionEditingHelpers.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DESpacingAutocompletePortController.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorAutocompleteController.h>
#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <ViewUtils/DEMultiParameterAction.h>

using namespace diamond;

@interface DEAutocompleteValueViewController () <DEInspectorAutocompleteControllerDelegate,
                                                 NSTextFieldDelegate,
                                                 NSGestureRecognizerDelegate>
@end

@implementation DEAutocompleteValueViewController {
  DEExtendableTextField *_valueTextField;
  BOOL _scrubbable;
  NSTextAlignment _alignment;
  NSString *_valueDescription;
  DEValueFormatter *_valueFormatter;
  id<DEAutocompletePortController> _portController;
  std::vector<DEInspectorAutocompleteOption> _autocompleteOptions;
  DEInspectorAutocompleteController<NSTextField *> *_autocompleteController;
  DEValueScrubbingGestureRecognizer *_valueScrubbingGestureRecognizer;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  DEPortValueLocation _location;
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

  _alignment =
    (isInput || location == DEPortValueLocationLoopPopover || location == DEPortValueLocationValueInspectorPopover ||
     location == DEPortValueLocationSubport || location == DEPortValueLocationExtendedSubport)
    ? NSTextAlignmentLeft
    : NSTextAlignmentRight;

  if (model.typeInfo.type == DEValueType::DIMENSION || model.typeInfo.type == DEValueType::DIMENSION_VEC2) {
    _portController = [DEDimensionAutocompletePortController new];
  } else if (model.typeInfo.type == DEValueType::SPACING || model.typeInfo.type == DEValueType::SPACING_VEC2) {
    _portController = [DESpacingAutocompletePortController new];
  }
  _autocompleteOptions = [_portController autocompleteOptionsForLayer:NO inLayout:YES supportsAuto:YES];
  _valueFormatter = valueFormatter;
  _scrubbable = _portController.scrubbingSupported;
  _componentIndex = component;
  _location = location;

  return self;
}

- (void)subclassConfigureLoadedView
{
  _valueTextField = [[DEExtendableTextField alloc] initWithFrame:self.view.bounds];
  [_valueTextField setEditable:self.isEnabled];
  [_valueTextField setEditingBackgroundColor:[NSColor fbeNodePortValueEditingBackground]];
  [_valueTextField setEditingForegroundColor:[NSColor fbeNodePortValueEditingColor]];
  [_valueTextField setUseShadowTruncation:YES];
  [_valueTextField setExtended:self.isExtended];
  [_valueTextField setBezeled:NO];
  [_valueTextField setAlignment:_alignment];
  _valueTextField.delegate = self;
  [self layoutDisplayValue];
  [self.view addSubview:_valueTextField];

  _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clicked:)];
  [_valueTextField addGestureRecognizer:_clickGestureRecognizer];
  _clickGestureRecognizer.delegate = self;

  if (_scrubbable) {
    _valueScrubbingGestureRecognizer =
      [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(mouseScrubbed:)];
    [_valueTextField addGestureRecognizer:_valueScrubbingGestureRecognizer];
  }
  _autocompleteController = [DEInspectorAutocompleteController controllerWithOwner:self.view
                                                               autocompleteOptions:_autocompleteOptions
                                                                          delegate:self];
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  [_valueTextField setTextTruncationFadeoutColor:style.parentBackground];
  [_valueTextField setTextTruncationShadowColor:style.textTruncationShadowColor];
  [_valueTextField setFont:style.font];
  [self setStyleForExtendableTextField:_valueTextField isExtended:self.isExtended baseStyle:style];
}

+ (BOOL)supportsCustomSize
{
  return YES;
}

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setFrameSize:viewSize];
  [_valueTextField setNeedsLayout];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  return [self.class defaultSizeSingleTextFieldForPort:port location:location];
}

- (void)layoutDisplayValue
{
  if (!self.isEditing || !self.isExtended) {
    DEValue *displayValue = nil;
    if (_componentIndex != NSNotFound) {
      displayValue = [self.value valueForComponentIndex:_componentIndex];
    } else {
      displayValue = self.value;
    }
    _valueDescription = [_portController stringValueForValue:displayValue];
    if (_valueTextField) {
      [_valueTextField setStringValue:_valueDescription];
    }
  }
}

- (void)setEditing:(BOOL)isEditing withSubport:(NSUInteger)subport
{
  self.isEditing = isEditing;
  if (isEditing) {
    if (subport == NSNotFound || subport == _componentIndex) {
      if (_componentIndex != NSNotFound) {
        [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch
                                                          port:self.path.port
                                                       subport:_componentIndex];
      } else {
        [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];
      }
      _valueTextField.editable = self.isEnabled;
      [_valueTextField startEditing];
    }
  } else {
    [_valueTextField stopEditing];
  }
}

- (BOOL)isTabbable
{
  return YES;
}

#pragma mark - NSGestureRecognizerDelegate

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  if (self.isEditing) {
    return NO;
  }
  return YES;
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  const BOOL isScrub = [gestureRecognizer isKindOfClass:[DEValueScrubbingGestureRecognizer class]];

  if (isScrub && [otherGestureRecognizer isKindOfClass:[NSPanGestureRecognizer class]]) {
    return NO;
  }

  return YES;
}

- (void)clicked:(id)sender
{
  if (self.isEnabled) {
    [self setEditing:YES withSubport:_componentIndex];
  } else {
    // when currentcontainer is external component, shake unlink banner
    if (!_editable) {
      [self.modelController triedToEditCurrentContainerThatCannotBeEdited];
    }
  }
}

- (void)setEditable:(BOOL)editable
{
  [_valueTextField setEditable:editable];
  _editable = editable;
}

- (BOOL)isExtendable
{
  return NO;
}

- (BOOL)isBordered
{
  return YES;
}

- (void)didSetIsExtended:(BOOL)isExtended withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setExtended:isExtended];
  [self setStyleForExtendableTextField:_valueTextField isExtended:isExtended baseStyle:style];
}

#pragma mark - Scrubbing

- (void)mouseScrubbed:(DEValueScrubbingGestureRecognizer *)scrub
{
  // Make sure we can edit this value
  if (!self.isEnabled) {
    return;
  }

  if (scrub.state == NSGestureRecognizerStateBegan) {
    self.isEditing = YES;
    // Mark ourselves as mouse-scrubbing
    [[self.view de_sendAction] valueDidBeginScrubbing];
  } else if (scrub.state == NSGestureRecognizerStateChanged) {
    id<DEAutocompletePortController> portController = _portController;
    CGFloat deltaX = floor([scrub translationInView:scrub.view].x - [scrub previousTranslationInView:scrub.view].x);
    DETypeInfo *typeInfo = [portController scrubbingTypeForTypeInfo:self.port.typeInfo];
    DEFloat multiplier = multiplierForInteractiveScrubOfType(typeInfo, [NSEvent modifierFlags]);
    DEFloat newValue;
    if (_componentIndex == NSNotFound) {
      newValue = [portController currentFloatValueForScrubbing:self.value];
    } else {
      newValue = [portController currentFloatValueForScrubbing:[self.value valueForComponentIndex:_componentIndex]];
    }
    newValue = [typeInfo constrainFloatValue:newValue + deltaX * multiplier];
    DEValue *value = [portController valueAfterScrubbingFloat:newValue usingEngineDimension:self.value.dimensionValue];
    [_valueTextField setStringValue:[DEValueFormatter stringFromNumber:value.floatValue]];
    if (_componentIndex == NSNotFound) {
      [[self.view de_sendAction] valueChangedFromScrub:value patch:self.path.patch port:self.path.port];
    } else {
      if (_location == DEPortValueLocationExtendedSubport) {
        [_subportDelegate updateSubportValueFromScrub:value subport:_componentIndex];
      }
    }
  } else {
    // Done scrubbing
    self.isEditing = NO;
    [DRCursor pop];
    [[self de_sendAction] valueDidEndScrubbing];
  }
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification
{
  [self changedText];
  [_autocompleteController textChanged:_valueTextField.stringValue];
}

- (void)changedText
{
  DEValue *_Nullable newValue;
  if (_componentIndex == NSNotFound) {
    newValue = [_portController updatedValueWithCurrent:self.value
                                            stringValue:_valueTextField.stringValue
                                     autocompleteOption:std::nullopt
                                         valueFormatter:_valueFormatter];
  } else {
    if (self.typeInfo.type == DEValueType::SPACING || self.typeInfo.type == DEValueType::SPACING_VEC2) {
      newValue = [_portController updatedValueWithCurrent:[self.value valueForComponentIndex:_componentIndex]
                                              stringValue:_valueTextField.stringValue
                                       autocompleteOption:std::nullopt
                                           valueFormatter:_valueFormatter];
    } else if (self.typeInfo.type == DEValueType::DIMENSION || self.typeInfo.type == DEValueType::DIMENSION_VEC2) {
      newValue = [_portController updatedValueWithCurrent:[self.value valueForComponentIndex:_componentIndex]
                                              stringValue:_valueTextField.stringValue
                                       autocompleteOption:std::nullopt
                                           valueFormatter:_valueFormatter];
    } else {
      DEReportMustFix(@"Value type is not valid for this port");
      return;
    }
  }
  if (newValue && newValue != self.value) {
    if (_componentIndex != NSNotFound) {
      [_subportDelegate updateSubportValue:newValue subport:_componentIndex];
    } else {
      [[self.view de_sendAction] valueChanged:newValue patch:self.path.patch port:self.path.port];
    }

    [_portController trackEventUpdateValue:newValue forPorts:@[ @(self.path.port) ]];
  }
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  [_autocompleteController textDidResignFirstResponder];
  // this message gets sent when the text field becomes first responder, so only do something if it actually changed
  if ([notification.userInfo[@"NSTextMovement"] unsignedIntegerValue]) {
    self.isEditing = NO;
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertTab:)) {
    if ([_autocompleteController handleCommandWithSelector:commandSelector]) {
      return YES;
    }
    [_autocompleteController textDidResignFirstResponder];
    [[self.view de_sendAction] shouldSelectNextPortInDirection:YES patch:self.path.patch port:self.path.port];
    [self changedText];
    return YES;
  } else if (commandSelector == @selector(insertBacktab:)) {
    if ([_autocompleteController handleCommandWithSelector:commandSelector]) {
      return YES;
    }
    [_autocompleteController textDidResignFirstResponder];
    [[self.view de_sendAction] shouldSelectNextPortInDirection:NO patch:self.path.patch port:self.path.port];
    [self changedText];
    return YES;
  } else if (commandSelector == @selector(moveUp:) || commandSelector == @selector(moveUpAndModifySelection:) ||
             commandSelector == @selector(moveDown:) || commandSelector == @selector(moveDownAndModifySelection:)) {
    if ([_autocompleteController handleCommandWithSelector:commandSelector]) {
      return YES;
    }
    const ScrubCommand command = scrubCommandForSelector(commandSelector, NO);
    const ScrubSize size = command.size;
    if (size == ScrubSize::None) {
      return NO;
    }
    id<DEAutocompletePortController> portController = _portController;
    DEFloat newValue;
    if (_componentIndex == NSNotFound) {
      newValue = [portController currentFloatValueForScrubbing:self.value];
    } else {
      newValue = [portController currentFloatValueForScrubbing:[self.value valueForComponentIndex:_componentIndex]];
    }
    newValue = [self.typeInfo
      constrainFloatValue:scrubFloat(newValue, size, command.direction, self.typeInfo.autoSentinelValue)];
    DEValue *value = [DEValue valueWithFloat:newValue];
    [_valueTextField setStringValue:[DEValueFormatter stringFromNumber:value.floatValue]];
    if (_componentIndex == NSNotFound) {
      [[self.view de_sendAction] valueChangedFromScrub:value patch:self.path.patch port:self.path.port];
    } else {
      if (_location == DEPortValueLocationSubport || _location == DEPortValueLocationExtendedSubport) {
        [_subportDelegate updateSubportValueFromScrub:value subport:_componentIndex];
      }
    }
    return YES;
  } else if (commandSelector == @selector(insertNewline:)) {
    [_autocompleteController handleCommandWithSelector:commandSelector];
    [self.portValueViewControllerDelegate closeExtendedValueView];
    [self setEditing:NO withSubport:NSNotFound];
    return YES;
  } else if (commandSelector == @selector(cancelOperation:)) {
    if (![_autocompleteController handleCommandWithSelector:commandSelector]) {
      [self.portValueViewControllerDelegate closeExtendedValueView];
      return YES;
    }
  }
  return NO;
}

#pragma mark - DEInspectorAutocompleteControllerDelegate

- (void)autocompleteController:(DEInspectorAutocompleteController *)controller
   didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option
{
  DEValue *_Nullable newValue = [_portController updatedValueWithCurrent:self.value
                                                             stringValue:nil
                                                      autocompleteOption:option
                                                          valueFormatter:_valueFormatter];

  if (newValue) {
    // Notify that our value has changed
    if (_componentIndex == NSNotFound) {
      [[self de_sendAction] valueChanged:newValue patch:self.path.patch port:self.path.port];
    } else {
      [_subportDelegate updateSubportValue:newValue subport:_componentIndex];
    }

    [_portController trackEventUpdateValue:newValue forPorts:@[ @(self.path.port) ]];
  }
  self.isEditing = NO;
}

- (void)autocompleteController:(DEInspectorAutocompleteController *)controller shouldUpdateText:(NSString *)text
{
  _valueDescription = text;
  if (_valueTextField) {
    [_valueTextField setStringValue:text];
  }
}

- (void)autocompleteController:(DEInspectorAutocompleteController *)controller
             shouldUpdateStyle:(DEInspectorAutocompleteDisplayStyle)style
{
}

- (void)autocompleteControllerShouldEndEditingText:(DEInspectorAutocompleteController *)controller
                                      withSelector:(SEL)selector
{
  // Only when we are not inserting a tab to avoid focusing conflicts
  if (selector != @selector(insertTab:)) {
    [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
  }
}

- (void)autocompleteControllerShouldFindNextKeyView:(DEInspectorAutocompleteController *)controller
{
  [_autocompleteController textDidResignFirstResponder];
  [[self.view de_sendAction] shouldSelectNextPortInDirection:YES patch:self.path.patch port:self.path.port];
  [self changedText];
}

@end
