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

#import "DEFontValueViewController.h"

#import <Common/DFontManager.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorFontUtils.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <OrigamiStyles/DEColor.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>
#import <diamond/foundation/text_attributes.h>
#import <diamond/text/DTParseFont.h>

@interface DEFontValueViewController () <NSMenuDelegate>
@end

@implementation DEFontValueViewController {
  DEExtendableTextField *_valueTextField;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  NSTextAlignment _alignment;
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

  return self;
}

// The font value is UNSTRUCTURED(Font): a bare string (static) or a {"name": …, <axis>: …} Map
// (variable). Display the base font name for either shape.
- (NSString *)displayFontName
{
  const std::string name = diamond::engine::fontNameFromValue(self.value.engineValue);
  NSString *const displayName = [NSString stringWithUTF8String:name.c_str()];
  if (displayName == nil) {
    return @"";
  }
  return displayName;
}

- (void)subclassConfigureLoadedView
{
  _valueTextField = [[DEExtendableTextField alloc] initWithFrame:self.view.bounds];
  [_valueTextField setEnabled:self.isEnabled];
  [_valueTextField setEditable:NO];
  [_valueTextField setEditingAppearance:NO];
  [_valueTextField setStringValue:self.displayFontName];
  [_valueTextField setBezeled:NO];
  [_valueTextField setAlignment:_alignment];
  [_valueTextField setUseShadowTruncation:YES];
  [_valueTextField setExtended:self.isExtended];
  [self.view addSubview:_valueTextField];

  _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clickedFont:)];
  [_valueTextField addGestureRecognizer:_clickGestureRecognizer];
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

- (void)viewSizeDidUpdate:(CGSize)viewSize withStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [_valueTextField setFrameSize:viewSize];
  [_valueTextField setNeedsLayout];
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  return {9 * style.font.pointSize, style.fieldHeight()};
}

- (void)layoutDisplayValue
{
  if (_valueTextField) {
    [_valueTextField setStringValue:self.displayFontName];
  }
}

- (void)clickedFont:(NSGestureRecognizer *)gesture
{
  if (gesture.state == NSGestureRecognizerStateRecognized) {
    if (self.isExtended) {
      [self.fontDelegate extendedValueViewDidClickFont:self];
    } else {
      [self openFontMenu];
    }
  }
}

- (NSMenu *)createMenu
{
  NSString *selectedName = _valueTextField.stringValue;
  DEDocument *const document = [DEDocumentController sharedDocumentController].documentsOrderedFrontToBack.firstObject;
  NSMenu *menu = diamond::inspector::fontMenu(selectedName, document.fontManager, self, @selector(selectOption:));
  menu.delegate = self;
  return menu;
}

- (void)menuDidClose:(NSMenu *)menu
{
  [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
}

- (void)selectOption:(id)sender
{
  NSString *fontName = [sender representedObject];
  [[self.view de_sendAction] valueChanged:[DEValue valueWithString:fontName]
                                    patch:self.path.patch
                                     port:self.port.identifier];
}

- (void)openFontMenu
{
  [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];
  [[self createMenu] de_popUpMenuPositioningItem:nil atLocation:CGPointZero inView:self.view];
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
