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

#import "DEColorWell.h"

#import <QuartzCore/QuartzCore.h>

#import <Inspector/DEColorPickerController.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEPopover.h>

@interface DEColorWell () <DEPopoverGradientColorPickerDelegate>
@end

@implementation DEColorWell {
  DEPopover *_popover;
  NSColor *_color;
  DEColorPickerController *_newColorPicker;
}

+ (DEPopover *)sharedPopover
{
  static DEPopover *p;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    p = [DEPopover new];
    p.contentViewController = [DEColorPickerController sharedColorPicker];
    p.behavior = NSPopoverBehaviorSemitransient; // Allow it to stay open while switching between apps
  });
  return p;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  self.wantsLayer = YES;

  _newColorPicker = [DEColorPickerController sharedColorPicker];

  _popover = [self.class sharedPopover];

  _newColorPicker.popover = _popover;

  return self;
}

#pragma mark - Properties

- (void)deactivate
{
  [_popover close];
}

- (BOOL)isActive
{
  // TODO: So far with the new color picker this has been effectively false all the time, so this doesn't change anything.
  // But maybe we want to revisit if we need to track the active state.
  return NO;
}

- (NSColor *)color
{
  if (_value) {
    return _value.colorValue;
  }
  return _color;
}

- (void)setColor:(NSColor *)color
{
  _color = color;
  [self setNeedsDisplay:YES];
}

- (void)setValue:(DEValue *)value
{
  _value = [value copy];
  _color = value.colorValue;
  [self setNeedsDisplay:YES];
}

- (BOOL)isFlipped
{
  return YES;
}

- (void)activate:(BOOL)exclusive
{
  _newColorPicker.delegate = self;
  _newColorPicker.typeInfo = _typeInfo;
  [_newColorPicker view];
  if (_value) {
    [_newColorPicker setValue:_value];
  } else {
    _newColorPicker.color = _color;
  }

  [_newColorPicker showFromView:self];
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

#pragma mark - Event Handling

- (void)mouseDown:(NSEvent *)event
{
  if (self.enabled) {
    self.highlighted = YES;
    [self activate:!([event modifierFlags] & NSEventModifierFlagShift)];
  }
}

- (void)colorChanged:(DEColorPickerController *)control color:(NSColor *)color
{
  _value = [DEValue valueWithColor:color];
  [self setColor:color];
  [NSApp sendAction:self.action to:self.target from:self];
}

- (void)gradientColorChanged:(DEColorPickerController *)control value:(DEValue *)value
{
  _value = value;
  [NSApp sendAction:self.action to:self.target from:self];
}

- (id<DEDocumentColorProvider>)documentColorProviderForColorPicker:(DEColorPickerController *)control
{
  return _editor;
}

@end
