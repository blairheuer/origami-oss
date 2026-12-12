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

#import "DEEnumValueViewController.h"

#import <Common/DRCursor.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEDropdownMenu.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

@interface DEEnumValueViewController () <NSGestureRecognizerDelegate, NSMenuDelegate>
@end

@implementation DEEnumValueViewController {
  DEExtendableTextField *_valueTextField;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  DEValueScrubbingGestureRecognizer *_valueScrubbingGestureRecognizer;
  std::vector<DEDropdownMenuItem> _items;
  NSUInteger _selectionIndex;
  NSTextAlignment _alignment;
  NSMenu *_menu;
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

  _alignment = isInput ? NSTextAlignmentLeft : NSTextAlignmentRight;

  NSArray *options = model.editorData.enumOptions;
  std::vector<DEDropdownMenuItem> items;
  [options enumerateObjectsUsingBlock:[&items](NSString *obj, NSUInteger i, BOOL *stop) {
    items.push_back({obj, nil, [DEValue valueWithInteger:i]});
  }];
  std::swap(_items, items);

  return self;
}

- (void)subclassConfigureLoadedView
{
  _valueTextField = [[DEExtendableTextField alloc] initWithFrame:self.view.bounds];
  [_valueTextField setEnabled:self.isEnabled];
  [_valueTextField setEditable:NO];
  [_valueTextField setEditingAppearance:NO];
  NSString *enumValue = self.value.integerValue < _items.size() ? _items[self.value.integerValue].title : @"";
  [_valueTextField setStringValue:enumValue];
  [_valueTextField setBezeled:NO];
  [_valueTextField setAlignment:_alignment];
  [_valueTextField setUseShadowTruncation:YES];
  [_valueTextField setExtended:self.isExtended];
  [self.view addSubview:_valueTextField];

  _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(showMenu:)];
  [_valueTextField addGestureRecognizer:_clickGestureRecognizer];

  _valueScrubbingGestureRecognizer =
    [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(mouseScrubbed:)];
  [_valueTextField addGestureRecognizer:_valueScrubbingGestureRecognizer];
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  [_valueTextField setFont:style.font];
  [_valueTextField setTextTruncationFadeoutColor:style.parentBackground];
  [_valueTextField setTextTruncationShadowColor:style.textTruncationShadowColor];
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
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  const CGFloat valueWidth = location == DEPortValueLocationExtendedSubport ? 65. : 40.;
  return {valueWidth, style.fieldHeight()};
}

- (void)layoutDisplayValue
{
  _selectionIndex = self.value.integerValue;
  if (_valueTextField) {
    if (_selectionIndex < _items.size()) {
      [_valueTextField setStringValue:_items[_selectionIndex].title];
    } else {
      [_valueTextField setStringValue:@""];
    }
  }
}

- (void)showMenu:(NSClickGestureRecognizer *)gesture
{
  if (gesture.state == NSGestureRecognizerStateRecognized) {
    [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];

    const DEDropdownMenu m =
      menuWithItems(_items, self, @selector(selectOption:), _selectionIndex, DEDropDownMenuToolTipTypeIndex);

    _menu = m.menu;
    _menu.delegate = self;
    [_menu de_popUpMenuPositioningItem:m.selectedItem atLocation:CGPointZero inView:self.view];
  }
}

- (void)selectOption:(NSMenuItem *)option
{
  _selectionIndex = [option.menu indexOfItem:option];
  DEValue *value = [DEValue valueWithInteger:_selectionIndex];
  [[self.view de_sendAction] valueChanged:value patch:self.path.patch port:self.port.identifier];
}

#pragma mark - NSMenuDelegate

- (void)menuWillOpen:(NSMenu *)menu
{
  self.isEditing = YES;
}

- (void)menuDidClose:(NSMenu *)menu
{
  self.isEditing = NO;
}

- (void)mouseScrubbed:(DEValueScrubbingGestureRecognizer *)scrub
{
  // Make sure we can edit this value
  if (!self.isEnabled) {
    return;
  }

  if (scrub.state == NSGestureRecognizerStateBegan) {
    scrub.initialValue = self.value;
    [[self.view de_sendAction] valueDidBeginScrubbing];

    [[DRCursor resizeLeftRightCursor] push];
  } else if (scrub.state == NSGestureRecognizerStateChanged) {
    // Consider only x offset for now
    CGFloat deltaX = floor([scrub translationInView:scrub.view].x);

    DEValue *newValue = [self valueForScrubbingFromValue:scrub.initialValue distance:deltaX];

    if (newValue && ![newValue isEqualToDEValue:self.value]) {
      [[self.view de_sendAction] valueChanged:newValue patch:self.path.patch port:self.port.identifier];
    }
  } else {
    // Done scrubbing
    [DRCursor pop];
    [[self.view de_sendAction] valueDidEndScrubbing];
  }
}

- (DEValue *)valueForScrubbingFromValue:(DEValue *)initial distance:(CGFloat)deltaX
{
  DEFloat multiplier = multiplierForInteractiveScrubOfType(self.port.typeInfo, [NSEvent modifierFlags]);

  DEInteger newValue = initial.integerValue + deltaX * multiplier;

  if (self.port.editorData.enumOptions.count > 0) {
    // Do not wrap around for enums, but stop at either end of the range.
    newValue = MAX(0, MIN(newValue, (DEInteger)self.port.editorData.enumOptions.count - 1));
  }
  return [DEValue valueWithInteger:newValue];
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

@end
