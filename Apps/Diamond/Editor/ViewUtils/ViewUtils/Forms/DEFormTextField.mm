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

#import "DEFormTextField.h"

#import <cmath>

#import <DEReportObjC/DEReportObjC.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEFormBorderedTextFieldCellHelper.h>

#pragma mark - DEFormTextFieldCell

@interface DEFormTextFieldCell : NSTextFieldCell
@end

@implementation DEFormTextFieldCell

- (NSRect)drawingRectForBounds:(NSRect)rect
{
  return [super drawingRectForBounds:[DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font]];
}

- (NSRect)titleRectForBounds:(NSRect)rect
{
  rect = [super titleRectForBounds:rect];
  return [DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font];
}

- (void)editWithFrame:(NSRect)rect
               inView:(NSView *)controlView
               editor:(NSText *)textObj
             delegate:(id)delegate
                event:(NSEvent *)event
{
  [super editWithFrame:[DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font]
                inView:controlView
                editor:textObj
              delegate:delegate
                 event:event];
}

- (void)selectWithFrame:(NSRect)rect
                 inView:(NSView *)controlView
                 editor:(NSText *)textObj
               delegate:(id)delegate
                  start:(NSInteger)selStart
                 length:(NSInteger)selLength
{
  NSRect fieldRect = [DEFormBorderedTextFieldCellHelper rectForRect:rect withFont:self.font];
  if (!isfinite(fieldRect.origin.x)) {
    DEReportMustFix(@"Position of the calculated rect should not be infinite, x position is: %f", fieldRect.origin.x);
    fieldRect.origin.x = 0;
  } else {
    // ChrishonW, this is a hack
    // The textField is supposed to have an inset, but it's creating
    // a strange effect where the content jumps when focused.
    // This keeps it from jumping.
    fieldRect = CGRectInset(fieldRect, fieldRect.origin.x, 0);
  }
  [super selectWithFrame:fieldRect inView:controlView editor:textObj delegate:delegate start:selStart length:selLength];
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
  [super drawWithFrame:[DEFormBorderedTextFieldCellHelper rectForRect:cellFrame withFont:self.font] inView:controlView];

  controlView.wantsLayer = YES;
  controlView.layer.cornerRadius = 4;
  controlView.layer.backgroundColor = [NSColor deFormViewBackground].CGColor;
}

@end

#pragma mark -  DEFormTextField

@interface DEFormTextField () <NSTextFieldDelegate>
@end

@implementation DEFormTextField {
  void (^_onDidEndEditingHandler)(NSString *);
  void (^_onTextDidChangeHandler)(NSString *);
}

+ (Class)cellClass
{
  return [DEFormTextFieldCell class];
}

- (instancetype)initWithTitle:(nullable NSString *)title
                  placeholder:(nullable NSString *)placeholder
              onTextDidChange:(nullable void (^)(NSString *))onTextDidChangeHandler
              onDidEndEditing:(nullable void (^)(NSString *))onDidEndEditingHandler
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  self.bordered = NO;
  self.stringValue = title ?: @"";
  self.placeholderString = placeholder ?: @"";
  self.cell.usesSingleLineMode = YES;
  self.cell.scrollable = YES;
  self.delegate = self;
  self.drawsBackground = NO;
  _onTextDidChangeHandler = [onTextDidChangeHandler copy];
  _onDidEndEditingHandler = [onDidEndEditingHandler copy];

  return self;
}

- (void)viewDidChangeBackingProperties
{
  [super viewDidChangeBackingProperties];
  [self setNeedsDisplay:YES];
}

#pragma mark - NSControlTextEditingDelegate / NSTextFieldDelegate

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:) || commandSelector == @selector(insertNewlineIgnoringFieldEditor:)) {
    // End editing on enter for convenience
    [self.window makeFirstResponder:nil];
    return YES;
  }
  return NO;
}

- (void)controlTextDidChange:(NSNotification *)obj
{
  DESafeCallBlock(_onTextDidChangeHandler, self.stringValue);
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  DESafeCallBlock(_onDidEndEditingHandler, self.stringValue);
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:4 yRadius:4] fill];
}

@end
