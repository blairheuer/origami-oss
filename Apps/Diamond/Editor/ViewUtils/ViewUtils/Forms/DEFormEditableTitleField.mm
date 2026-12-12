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

#import "DEFormEditableTitleField.h"

#import <DEView/DEView.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>

@interface DEFormEditableTitleField () <NSTextFieldDelegate>
@end

@implementation DEFormEditableTitleField {
  DEView *_bottomBorder;
  NSImageView *_editIcon;
  NSTrackingArea *_hoverArea;
  BOOL _firstResponder;
  BOOL _mouseInside;
  NSString *_oldValue;
}

- (BOOL)canBecomeKeyView
{
  return NO;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.font = [NSFont systemFontOfSize:24 weight:NSFontWeightSemibold];
  self.focusRingType = NSFocusRingTypeNone;
  self.bordered = NO;
  self.backgroundColor = [NSColor deWashLightest];
  self.delegate = self;

  // Prevent this field from doing multiline
  [self.cell setWraps:NO];
  [self.cell setScrollable:YES];

  _rejectEmptyValues = NO;
  _bottomBorder = [[DEView alloc] initWithFrame:CGRectZero];
  _bottomBorder.backgroundColor = [NSColor deUIBlack10];

  // This allows it to show up above the field editor when editing
  _bottomBorder.layer.zPosition = 10;
  [self addSubview:_bottomBorder];

  _editIcon = [[NSImageView alloc] initWithFrame:CGRectZero];
  _editIcon.image = [[NSImage imageNamed:@"EditPencil"] tintWithColor:[NSColor deUIWhite25]];
  _editIcon.hidden = YES;
  [self addSubview:_editIcon];

  return self;
}

- (void)updateTrackingAreas
{
  [super updateTrackingAreas];

  if (!_hoverArea) {
    _hoverArea = [[NSTrackingArea alloc] initWithRect:self.bounds
                                              options:NSTrackingActiveInKeyWindow | NSTrackingMouseEnteredAndExited
                                                owner:self
                                             userInfo:nil];
    [self addTrackingArea:_hoverArea];
  }
}

- (void)layout
{
  [super layout];
  _bottomBorder.frame = CGRectMake(0, self.bounds.size.height - 1, self.bounds.size.width, 1);
  CGSize textSize = [self sizeThatFits:self.bounds.size];
  CGRect frame = {.size = {12, 12}};
  frame.origin.x = self.bounds.size.width - frame.size.width;
  frame.origin.y = (textSize.height / 2) - (frame.size.height / 2);
  _editIcon.frame = frame;
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  _editIcon.hidden = _firstResponder;
  _mouseInside = YES;
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  _editIcon.hidden = YES;
  _mouseInside = NO;
}

- (BOOL)becomeFirstResponder
{
  BOOL ok = [super becomeFirstResponder];
  if (ok) {
    _bottomBorder.backgroundColor = [NSColor deTextAccent];
    _editIcon.hidden = YES;
    _firstResponder = YES;
    // Prevent our text from selecting on edit
    NSRange selectionRange = [[self currentEditor] selectedRange];
    [[self currentEditor] setSelectedRange:NSMakeRange(selectionRange.length, 0)];
  }
  return ok;
}

- (BOOL)resignFirstResponder
{
  BOOL ok = [super resignFirstResponder];
  if (ok) {
    [self _updateStateAfterResigningResponder];
  }
  return ok;
}

- (void)_updateStateAfterResigningResponder
{
  _bottomBorder.backgroundColor = [NSColor deUIBlack10];
  _firstResponder = NO;
  if (_mouseInside) {
    _editIcon.hidden = NO;
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:) || commandSelector == @selector(insertNewlineIgnoringFieldEditor:)) {
    // End editing on enter for convenience
    [self _updateStateAfterResigningResponder];
    [self.window makeFirstResponder:nil];
    return YES;
  }
  return NO;
}

- (void)controlTextDidBeginEditing:(NSNotification *)obj
{
  _oldValue = self.stringValue;
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  if (self.stringValue.length == 0 && _rejectEmptyValues) {
    self.stringValue = _oldValue;
    return;
  }
  if (self.finishedEditing) {
    self.finishedEditing(self.stringValue);
  }
}

@end
