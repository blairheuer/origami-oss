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

#import "DEColorValueViewController.h"

#import <Common/DRCursor.h>
#import <EditorLib/DEInspectorPortModelMatching.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DERoundColorWell.h>
#import <EditorLib/NSView+FirstResponder.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Log/DLog.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/DEColor.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEMultiParameterAction.h>

@implementation DEColorValueViewController {
  DEValueScrubbingGestureRecognizer *_valueScrubbingGestureRecognizer;
  NSClickGestureRecognizer *_clickGestureRecognizer;
  DERoundColorWell *_colorWell;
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

  return self;
}

- (void)subclassConfigureLoadedView
{
  _colorWell = [[DERoundColorWell alloc] initWithFrame:self.view.bounds];
  _colorWell.enabled = self.isEnabled;
  _colorWell.value = self.value;
  _colorWell.target = self;
  _colorWell.action = @selector(pickedColor:);
  _colorWell.editor = self.modelController.editor;
  [self.view addSubview:_colorWell];

  _valueScrubbingGestureRecognizer =
    [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(mouseScrubbed:)];
  [_colorWell addGestureRecognizer:_valueScrubbingGestureRecognizer];

  _clickGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clicked:)];
  [_colorWell addGestureRecognizer:_clickGestureRecognizer];
}

+ (BOOL)supportsSimplifiedStyling
{
  return NO;
}

- (void)applyStyle:(const DEPortValueComponentStylingAttributes &)style
{
  [super applyStyle:style];

  _colorWell.mainColor = style.fieldStrokeColor;
  _colorWell.alphaValue = DEStyle.fbePrimaryAlpha;
}

+ (CGSize)defaultSizeForPort:(DEPortModel *)port location:(DEPortValueLocation)location
{
  const DEPortValueComponentStylingAttributes style = getStyling({.location = location});
  return {style.font.pointSize, style.font.pointSize};
}

- (void)layoutDisplayValue
{
  if (_colorWell) {
    _colorWell.value = self.value;
  }
}

- (void)pickedColor:(id)sender
{
  DERoundColorWell *colorWell = DESafeCastToClass(sender, DERoundColorWell);
  if (colorWell == nil) {
    return;
  }

  DEValue *value = colorWell.value;
  if (value && ![self.value isEqual:value]) {
    [[self.view de_sendAction] valueChanged:value patch:self.path.patch port:self.port.identifier];
  }
}

- (void)mouseScrubbed:(DEValueScrubbingGestureRecognizer *)scrub
{
  // Make sure we can edit this value
  if (!self.isEnabled) {
    return;
  }

  if (scrub.state == NSGestureRecognizerStateBegan) {
    [[self.view de_sendAction] valueDidBeginScrubbing];
    scrub.initialValue = self.value;

    [[DRCursor resizeLeftRightCursor] push];
  } else if (scrub.state == NSGestureRecognizerStateChanged) {
    // Consider only x offset for now
    CGFloat deltaX = [scrub translationInView:scrub.view].x;

    DEFloat multiplier = multiplierForInteractiveScrubOfType(self.port.typeInfo, [NSEvent modifierFlags]);

    // Convert to HSB, adjust brightness, convert back

    DEFloat hue, saturation, brightness, alpha;
    NSColor *color = scrub.initialValue.colorValue;
    [color getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];

    brightness += deltaX * multiplier;

    NSColor *newColor = [NSColor colorWithCalibratedHue:hue saturation:saturation brightness:brightness alpha:alpha];

    [[self.view de_sendAction] valueChanged:[DEValue valueWithColor:newColor]
                                      patch:self.path.patch
                                       port:self.port.identifier];

    [NSColorPanel sharedColorPanel].color = newColor;
  } else {
    // Done scrubbing
    [DRCursor pop];
    [[self.view de_sendAction] valueDidEndScrubbing];
  }
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  BOOL isScrub = gestureRecognizer.action == @selector(mouseScrubbed:);

  if (isScrub && [otherGestureRecognizer isKindOfClass:[NSPanGestureRecognizer class]]) {
    return NO;
  }

  return YES;
}

- (void)clicked:(NSClickGestureRecognizer *)click
{
  if (click.state == NSGestureRecognizerStateRecognized) {
    [[self.view de_sendAction] valueDidBeginEditingOnPatch:self.path.patch port:self.path.port];

    if (!_colorWell.active) {
      _colorWell.typeInfo = self.port.typeInfo;
      [_colorWell activate:YES];

      // Register for notifications when the color panel closes
      NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
      [center addObserver:self selector:@selector(colorPanelClosed) name:NSPopoverDidCloseNotification object:nil];
    }
  }
}

- (void)colorPanelClosed
{
  [[self.view de_sendAction] valueShouldEndEditingOnPatch:self.path.patch port:self.path.port];
  [[NSNotificationCenter defaultCenter] removeObserver:self name:NSPopoverDidCloseNotification object:nil];
}

- (void)dealloc
{
  [[NSNotificationCenter defaultCenter] removeObserver:self name:NSPopoverDidCloseNotification object:nil];
}

@end
