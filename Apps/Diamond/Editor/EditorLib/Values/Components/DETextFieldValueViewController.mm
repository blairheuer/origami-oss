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

#import "DETextFieldValueViewController.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEKeyboardHelper.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Log/DLog.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DEPopover.h>

using namespace diamond;

static inline BOOL isKeystroke(DETypeInfo *typeInfo)
{
  return typeInfo.type == diamond::engine::Type::STRING &&
    typeInfo.subtype.stringSubtype == DEValueSubtypeString::Keystroke;
}

@protocol DETextFieldPopoverEditorViewControllerDelegate <NSObject>
- (void)popoverEditorDidChangeValue:(NSString *)text;
- (void)popoverEditorDidEndEditing;
- (void)popoverEditorDidTabForwards;
- (void)popoverEditorDidTabBackwards;
@end

@interface DETextFieldPopoverEditorViewController : NSViewController <NSTextViewDelegate>
@property (strong) NSScrollView *view;
@end

@implementation DETextFieldPopoverEditorViewController {
  NSString *_value;
  NSTextView *_textView;
  id<DETextFieldPopoverEditorViewControllerDelegate> _delegate;
  BOOL _isPopoverEditable;
}
@dynamic view;

- (instancetype)initWithDelegate:(id<DETextFieldPopoverEditorViewControllerDelegate>)delegate
                           value:(NSString *)value
               isPopoverEditable:(BOOL)isPopoverEditable
{
  if (!(self = [super init])) {
    return nil;
  }
  _value = value;
  _delegate = delegate;
  _isPopoverEditable = isPopoverEditable;
  return self;
}

- (void)loadView
{
  self.view = [[NSScrollView alloc] initWithFrame:CGRectMake(0, 0, 600, 400)];
  self.view.backgroundColor = [NSColor clearColor];
  self.view.drawsBackground = NO;

  _textView = [[NSTextView alloc] initWithFrame:self.view.bounds];
  _textView.textContainerInset = CGSizeMake(10, 10);
  _textView.textContainer.lineFragmentPadding = 0;
  _textView.textContainer.maximumNumberOfLines = 0;

  [_textView setSmartInsertDeleteEnabled:NO];
  [_textView setAutomaticQuoteSubstitutionEnabled:NO];
  [_textView setAutomaticDashSubstitutionEnabled:NO];
  [_textView setAutomaticTextReplacementEnabled:NO];
  [_textView setAutomaticSpellingCorrectionEnabled:NO];

  _textView.richText = NO;
  _textView.font = [NSFont fbeTextFieldView];
  _textView.delegate = self;
  _textView.backgroundColor = [NSColor clearColor];
  _textView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _textView.editable = _isPopoverEditable;
  self.view.documentView = _textView;
}

- (NSSize)preferredContentSize
{
  return {400, 200};
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  [_textView setString:_value];
  // Make sure to select all the text when we start editing
  [_textView selectAll:nil];
}

#pragma mark - NSTextViewDelegate

- (void)textDidChange:(NSNotification *)notification
{
  [_delegate popoverEditorDidChangeValue:_textView.textStorage.string];
}

- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  // Enter should end editing
  if (commandSelector == @selector(insertNewline:)) {
    [_delegate popoverEditorDidEndEditing];
    return YES;
  } else if (commandSelector == @selector(insertTab:)) {
    [_delegate popoverEditorDidTabForwards];
    return YES;
  } else if (commandSelector == @selector(insertBacktab:)) {
    [_delegate popoverEditorDidTabBackwards];
    return YES;
  }
  return NO;
}

@end

@interface DETextFieldValueViewController () <NSTextFieldDelegate,
                                              NSPopoverDelegate,
                                              DETextFieldPopoverEditorViewControllerDelegate,
                                              NSGestureRecognizerDelegate>
@end

@implementation DETextFieldValueViewController {
  DEExtendableTextField *_valueTextField;
  DEPopover *_popoverEditor;
  DEValueScrubbingGestureRecognizer *_valueScrubbingGestureRecognizer;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  DEValueFormatter *_valueFormatter;
  NSString *_valueDescription;
  BOOL _scrubbable;
  NSTextAlignment _alignment;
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

  DEPortValuesManager *manager = modelController.portValuesManager;
  DEValue *value = shouldOverrideValue ? overrideValue : manager.portValues[@(model.identifier)] ?: model.defaultValue;
  _alignment =
    (isInput || location == DEPortValueLocationLoopPopover || location == DEPortValueLocationValueInspectorPopover ||
     location == DEPortValueLocationSubport || location == DEPortValueLocationExtendedSubport)
    ? NSTextAlignmentLeft
    : NSTextAlignmentRight;

  if (isKeystroke(self.typeInfo)) {
    _valueDescription = [DEKeyboardHelper stringFromFunctionKey:self.value.stringValue];
  } else if (component != NSNotFound &&
             (model.typeInfo.type == DEValueType::VEC2 || model.typeInfo.type == DEValueType::VEC3 ||
              model.typeInfo.type == DEValueType::VEC4)) {
    // For vector subports, display just the component value
    _valueDescription = [DEValueFormatter stringFromNumber:[value valueForComponentIndex:component].floatValue];
  } else {
    _valueDescription = [DEValueFormatter stringFromValue:value typeInfo:model.typeInfo];
  }
  _scrubbable = model.typeInfo.type != DEValueType::STRING && self.isEnabled;
  _componentIndex = component;
  _location = location;

  _valueFormatter = valueFormatter;

  return self;
}

- (void)subclassConfigureLoadedView
{
  _valueTextField = [[DEExtendableTextField alloc] initWithFrame:self.view.bounds];
  _valueTextField.selectable = NO;
  [_valueTextField setEditable:self.isEnabled];
  [_valueTextField setStringValue:_valueDescription];
  [_valueTextField setUseShadowTruncation:NO];
  [_valueTextField setExtended:self.isExtended];
  [_valueTextField setBezeled:NO];
  [_valueTextField setAlignment:_alignment];
  _valueTextField.delegate = self;

  if (_location == DEPortValueLocationValueInspectorPopover) {
    [_valueTextField.cell setLineBreakMode:NSLineBreakByWordWrapping];

    // Center text vertically for strings in value inspector popover
    if (self.typeInfo.type == DEValueType::STRING) {
      [_valueTextField setCentersVertically:YES];
    }
  }

  [self.view addSubview:_valueTextField];

  _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clicked:)];
  [_valueTextField addGestureRecognizer:_clickGestureRecognizer];
  _clickGestureRecognizer.delegate = self;

  if (_scrubbable) {
    _valueScrubbingGestureRecognizer =
      [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(mouseScrubbed:)];
    [_valueTextField addGestureRecognizer:_valueScrubbingGestureRecognizer];
  }
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  [_valueTextField setEditingBackgroundColor:[NSColor whiteColor]];
  [_valueTextField setEditingForegroundColor:[NSColor blackColor]];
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
  [_valueTextField setNeedsLayout:YES];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  return [self.class defaultSizeSingleTextFieldForPort:port location:location];
}

- (void)layoutDisplayValue
{
  if (!self.isEditing) {
    // Use the *port* type (typeInfo) — not self.value.type — so that a
    // transiently-mistyped value (e.g. a Float default before the engine
    // populates the real Vec2 on a Splitter type change, or an extended-
    // subport observer that bypasses the parent's casting setValue:) still
    // takes the per-component branch instead of falling through and
    // formatting "X:0 Y:0" into a single-scalar field.
    if (_componentIndex != NSNotFound &&
        (self.typeInfo.type == DEValueType::VEC2 || self.typeInfo.type == DEValueType::VEC3 ||
         self.typeInfo.type == DEValueType::VEC4)) {
      _valueDescription =
        [DEValueFormatter stringFromNumber:[self.value valueForComponentIndex:_componentIndex].floatValue];
    } else {
      if (isKeystroke(self.typeInfo)) {
        _valueDescription = [DEKeyboardHelper stringFromFunctionKey:self.value.stringValue];
      } else {
        _valueDescription = [DEValueFormatter stringFromValue:self.value typeInfo:self.typeInfo];
      }
    }
    if (_valueTextField) {
      [_valueTextField setStringValue:_valueDescription];
    }
  }
}

- (void)setEditing:(BOOL)isEditing withSubport:(NSUInteger)subport
{
  DSetterReturnIfSameValue(isEditing, self.isEditing);

  self.isEditing = isEditing;
  if (isEditing) {
    if (subport == NSNotFound || subport == _componentIndex) {
      // For full port text values, we support editing in a popover
      const BOOL shouldEditInPopover = self.typeInfo.type == diamond::engine::Type::STRING &&
        self.typeInfo.subtype.stringSubtype !=
          DEValueSubtypeString::Keystroke // Exclude popover editing for keystroke ports
        && subport == NSNotFound;
      // Notify that we're going to edit
      if (_componentIndex != NSNotFound) {
        [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch
                                                          port:self.path.port
                                                       subport:_componentIndex];
      } else {
        [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];
      }
      // Begin editing
      if (shouldEditInPopover) {
        _popoverEditor = [self _makePopover];
        _popoverEditor.delegate = self;
        [_popoverEditor showRelativeToRect:_valueTextField.bounds ofView:_valueTextField preferredEdge:NSRectEdgeMinY];
        _valueTextField.editable = NO;
      } else {
        _valueTextField.editable = self.isEnabled;
        [_valueTextField startEditing];
      }
    }
  } else {
    [_valueTextField stopEditing];
    [self layoutDisplayValue];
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
  const BOOL isScrub = gestureRecognizer.action == @selector(mouseScrubbed:);

  if (isScrub && [otherGestureRecognizer isKindOfClass:[NSPanGestureRecognizer class]]) {
    return NO;
  }

  return YES;
}

- (void)changedText
{
  NSString *text = _valueTextField.stringValue;
  DETypeInfo *typeInfo = self.typeInfo;

  if (isKeystroke(self.typeInfo)) {
    if (text.length > 1) {
      text = [text substringFromIndex:text.length - 1];
      [_valueTextField setStringValue:text];
    }
    if ([text isEqualToString:@" "]) {
      text = kDESpecialKeySpace;
    }
    text = [DEKeyboardHelper functionKeyFromString:text];
  }
  DEValue *v = [_valueFormatter valueFromString:text typeInfo:typeInfo];

  if (_componentIndex == NSNotFound) {
    [self _sendUpdateValue:v];
  } else {
    [_subportDelegate updateSubportValue:v subport:_componentIndex];
  }
}

- (void)_sendUpdateValue:(DEValue *)value
{
  DEReportMustFixIfNil(self.port, @"Must have a port!");
  [[self.view de_sendAction] valueChanged:value patch:self.path.patch port:self.path.port];
}

- (void)clicked:(id)sender
{
  if (self.isEnabled) {
    [self setEditing:YES withSubport:_componentIndex];
  } else if (![self.portValueViewControllerDelegate canEditCurrentContainer]) {
    // When currentcontainer is external component, shake unlink banner
    // We can still click and check content in the view, but everything is not editable.
    [self.modelController triedToEditCurrentContainerThatCannotBeEdited];
    [self setEditing:NO withSubport:_componentIndex];
  }
}

- (BOOL)handleSpecialCharacterCommandSelector:(SEL)selector forTextView:(NSTextView *)textView
{
  if (selector == @selector(moveUp:)) {
    textView.string = kDESpecialKeyArrowUp;
    [self changedText];
    return YES;
  } else if (selector == @selector(moveDown:)) {
    textView.string = kDESpecialKeyArrowDown;
    [self changedText];
    return YES;
  } else if (selector == @selector(moveLeft:)) {
    textView.string = kDESpecialKeyArrowLeft;
    [self changedText];
  } else if (selector == @selector(moveRight:)) {
    textView.string = kDESpecialKeyArrowRight;
    [self changedText];
    return YES;
  } else if (selector == @selector(insertTab:)) {
    textView.string = kDESpecialKeyTab;
    [self changedText];
    return YES;
  } else if (selector == @selector(insertNewline:)) {
    textView.string = kDESpecialKeyEnter;
    [self changedText];
    return YES;
  } else if (selector == @selector(deleteBackward:)) {
    textView.string = kDESpecialKeyDelete;
    [self changedText];
    return YES;
  } else if (selector == @selector(cancelOperation:)) {
    textView.string = kDESpecialKeyEscape;
    [self changedText];
    return YES;
  }

  return NO;
}

#pragma mark - Popover Editing

- (DEPopover *)_makePopover
{
  const BOOL editable = [self.portValueViewControllerDelegate canEditCurrentContainer];

  DEPopover *popover = [DEPopover new];
  popover.contentViewController = [[DETextFieldPopoverEditorViewController alloc] initWithDelegate:self
                                                                                             value:_valueDescription
                                                                                 isPopoverEditable:editable];
  return popover;
}

#pragma mark - NSPopoverDelegate

- (void)popoverDidClose:(NSNotification *)notification
{
  [self _cleanupAfterPopoverHasFinishedEditing];
}

#pragma mark - DETextFieldPopoverEditorViewControllerDelegate

- (void)_cleanupAfterPopoverHasFinishedEditing
{
  _popoverEditor = nil;
  _valueTextField.editable = _editable;
}

- (void)_handleTab:(BOOL)forwards
{
  [_popoverEditor close];
  // Notify about tabbing
  [[self de_sendAction] shouldSelectNextPortInDirection:forwards patch:self.path.patch port:self.path.port];
  // Make sure we call this after the sendAction call so we can clean up
  // state such as the hovered/extended view of the field
  [self _cleanupAfterPopoverHasFinishedEditing];
}

- (void)popoverEditorDidChangeValue:(NSString *)text
{
  _valueTextField.stringValue = text;
  [self changedText];
}

- (void)popoverEditorDidEndEditing
{
  [_popoverEditor close];
  // Notify that we've finished editing
  [[self de_sendAction] valueDidEndEditingFromPopover];
  // Make sure we call this after the sendAction call so we can clean up
  // state such as the hovered/extended view of the field
  [self _cleanupAfterPopoverHasFinishedEditing];
}

- (void)popoverEditorDidTabForwards
{
  [self _handleTab:YES];
}

- (void)popoverEditorDidTabBackwards
{
  [self _handleTab:NO];
}

#pragma mark - Scrubbing

- (void)mouseScrubbed:(DEValueScrubbingGestureRecognizer *)scrub
{
  // Make sure we can edit this value
  if (!self.isEnabled) {
    return;
  }

  if (scrub.state == NSGestureRecognizerStateBegan) {
    // Mark ourselves as mouse-scrubbing
    [[self de_sendAction] valueDidBeginScrubbing];
    self.isEditing = YES;
  } else if (scrub.state == NSGestureRecognizerStateChanged) {
    // Consider only x offset for now
    CGFloat deltaX = floor([scrub translationInView:scrub.view].x - [scrub previousTranslationInView:scrub.view].x);

    DETypeInfo *typeInfo = self.typeInfo;
    DEFloat multiplier = multiplierForInteractiveScrubOfType(typeInfo, [NSEvent modifierFlags]);

    if (typeInfo.type == DEValueType::FLOAT) {
      DEFloat currentValue = self.value.floatValue;
      DEFloat newValue;
      if (scrubIsFromNonZeroAutoSentinel(currentValue, typeInfo.autoSentinelValue)) {
        newValue = 0.0;
      } else {
        newValue = [typeInfo constrainFloatValue:currentValue + deltaX * multiplier];
      }
      DEValue *value = [DEValue valueWithFloat:newValue];
      [_valueTextField setStringValue:[DEValueFormatter stringFromValue:value typeInfo:self.typeInfo]];
      if (_subportDelegate &&
          (_location == DEPortValueLocationSubport || _location == DEPortValueLocationExtendedSubport)) {
        [_subportDelegate updateSubportValueFromScrub:value subport:_componentIndex];
      } else {
        [[self.view de_sendAction] valueChangedFromScrub:value patch:self.path.patch port:self.path.port];
      }
    } else if (typeInfo.type == DEValueType::INTEGER) {
      DEInteger newValue = [typeInfo constrainIntegerValue:self.value.integerValue + deltaX * multiplier];
      DEValue *value = [DEValue valueWithInteger:newValue];
      [_valueTextField setStringValue:[DEValueFormatter stringFromValue:value typeInfo:self.typeInfo]];
      [[self.view de_sendAction] valueChangedFromScrub:value patch:self.path.patch port:self.path.port];
    } else if (typeInfo.type == DEValueType::VEC2 || typeInfo.type == DEValueType::VEC3 ||
               typeInfo.type == DEValueType::VEC4) {
      DEFloat currentValue = [self.value valueForComponentIndex:_componentIndex].floatValue;
      DEFloat newValue;
      if (scrubIsFromNonZeroAutoSentinel(currentValue, typeInfo.autoSentinelValue)) {
        newValue = 0.0;
      } else {
        newValue = [typeInfo constrainFloatValue:currentValue + deltaX * multiplier];
      }
      DEValue *value = [DEValue valueWithFloat:newValue];
      [_valueTextField setStringValue:[DEValueFormatter stringFromNumber:value.floatValue]];
      if (_location == DEPortValueLocationExtendedSubport || _location == DEPortValueLocationSubport) {
        [_subportDelegate updateSubportValueFromScrub:value subport:_componentIndex];
      }
    } else {
      DLogDebug(@"Type unsupported for scrubbing: %@.", NSStringFromDEValueType(typeInfo.type, typeInfo.subtype));
    }
  } else {
    // Done scrubbing
    self.isEditing = NO;
    [DRCursor pop];
    [[self de_sendAction] valueDidEndScrubbing];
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

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification
{
  [self changedText];
}

- (void)flagsChanged:(NSEvent *)theEvent
{
  if (isKeystroke(self.typeInfo)) {
    NSString *stringFromModifier = [DEKeyboardHelper getModifierDown:theEvent];
    if (stringFromModifier.length > 0) {
      [_valueTextField setStringValue:stringFromModifier];
      [self changedText];
      return;
    }
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (isKeystroke(self.typeInfo) && [self handleSpecialCharacterCommandSelector:commandSelector forTextView:textView]) {
    return YES;
  } else if (commandSelector == @selector(insertTab:)) {
    [[self.view de_sendAction] shouldSelectNextPortInDirection:YES patch:self.path.patch port:self.path.port];
    return YES;
  } else if (commandSelector == @selector(insertBacktab:)) {
    [[self.view de_sendAction] shouldSelectNextPortInDirection:NO patch:self.path.patch port:self.path.port];
    return YES;
  } else if (commandSelector == @selector(moveUp:) || commandSelector == @selector(moveUpAndModifySelection:) ||
             commandSelector == @selector(moveDown:) || commandSelector == @selector(moveDownAndModifySelection:)) {
    const ScrubCommand command = scrubCommandForSelector(commandSelector, NO);
    const ScrubSize size = command.size;
    if (size == ScrubSize::None) {
      return NO;
    }
    DEValue *value = nil;
    if (self.typeInfo.type == DEValueType::FLOAT) {
      DEFloat newValue;
      if (self.typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Percent) {
        newValue = [self.typeInfo
          constrainFloatValue:scrubPercent(
                                self.value.floatValue, size, command.direction, self.typeInfo.autoSentinelValue)];
      } else {
        newValue = [self.typeInfo
          constrainFloatValue:scrubFloat(
                                self.value.floatValue, size, command.direction, self.typeInfo.autoSentinelValue)];
      }
      value = [DEValue valueWithFloat:newValue];
    } else if (self.typeInfo.type == DEValueType::INTEGER) {
      DEInteger newValue = [self.typeInfo
        constrainIntegerValue:scrubInteger(
                                self.value.integerValue, size, command.direction, self.typeInfo.autoSentinelValue)];
      value = [DEValue valueWithInteger:newValue];
    } else if (self.typeInfo.type == DEValueType::VEC2 || self.typeInfo.type == DEValueType::VEC3 ||
               self.typeInfo.type == DEValueType::VEC4) {
      DEFloat currentValue = [self.value valueForComponentIndex:_componentIndex].floatValue;
      DEFloat newValue;
      // Use scrubPercent for Percent and Anchor subtypes (0.01 increments)
      if (self.typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Percent ||
          self.typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Anchor) {
        newValue = [self.typeInfo
          constrainFloatValue:scrubPercent(currentValue, size, command.direction, self.typeInfo.autoSentinelValue)];
      } else {
        newValue = [self.typeInfo
          constrainFloatValue:scrubFloat(currentValue, size, command.direction, self.typeInfo.autoSentinelValue)];
      }
      value = [DEValue valueWithFloat:newValue];
    } else {
      DLogDebug(@"Type unsupported for incrementing: %@.",
                NSStringFromDEValueType(self.typeInfo.type, self.typeInfo.subtype));
    }

    if (value) {
      [_valueTextField setStringValue:[DEValueFormatter stringFromNumber:value.floatValue]];
      if (_subportDelegate) {
        if (_location == DEPortValueLocationSubport || _location == DEPortValueLocationExtendedSubport) {
          [_subportDelegate updateSubportValueFromScrub:value subport:_componentIndex];
        }
      } else {
        [[self.view de_sendAction] valueChangedFromScrub:value patch:self.path.patch port:self.path.port];
      }
    }
    return YES;
  } else if (commandSelector == @selector(insertNewline:)) {
    [self.portValueViewControllerDelegate closeExtendedValueView];
    [self setEditing:NO withSubport:NSNotFound];
    return YES;
  } else if (commandSelector == @selector(cancelOperation:)) {
    [self.portValueViewControllerDelegate closeExtendedValueView];
    return YES;
  }
  return NO;
}

@end
