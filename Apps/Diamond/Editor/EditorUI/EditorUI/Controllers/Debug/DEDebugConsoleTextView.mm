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

#import "DEDebugConsoleTextView.h"

#import "DEDebugConsoleOutputController.h"
#import "NSColor+DebugConsole.h"

static const float kDebugTextViewMinimumFontSize = 8;
static const float kDebugTextViewDefaultFontSize = 13;
static const float kDebugTextViewMaximumFontSize = 40;

// Key events we handle
static const ushort kDebugTextViewIncreaseFontSizeKeyCode = 24;
static const ushort kDebugTextViewDecreaseFontSizeKeyCode = 27;
static const ushort kDebugTextViewResetFontSizeKeyCode = 29;

static NSString *const kDebugTextViewFontSizeKey = @"DDebugConsoleFontSizeKey";
static NSString *const kDebugTextViewFontSizeDidChangeNotification = @"DDebugTextViewFontSizeDidChangeNotification";

@interface DEDebugConsoleTextView () <NSTextViewDelegate>
@end

@implementation DEDebugConsoleTextView {
  BOOL _mouseDown;
  NSUInteger _cursorPositionSnapshot;
  __weak id<DEDebugConsoleTextViewCommandDelegate> _commandDelegate;
  NSMutableArray<NSString *> *_commandHistory;
  NSUInteger _commandHistoryIndex;
  __weak id _notificationToken;
}

- (instancetype)initWithFrame:(CGRect)frame commandDelegate:(id<DEDebugConsoleTextViewCommandDelegate>)commandDelegate
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  self.drawsBackground = YES;
  self.backgroundColor = NSColor.textBackgroundColor;
  // Start with our shared font size if we have one
  NSNumber *const fontSize = [NSUserDefaults.standardUserDefaults objectForKey:kDebugTextViewFontSizeKey];
  __weak const auto weakSelf = self;
  _notificationToken = [NSNotificationCenter.defaultCenter
    addObserverForName:kDebugTextViewFontSizeDidChangeNotification
                object:nil
                 queue:NSOperationQueue.mainQueue
            usingBlock:^(NSNotification *_Nonnull note) {
              NSNumber *const newFontSize = note.userInfo[kDebugTextViewFontSizeKey];
              if (newFontSize != nil) {
                [weakSelf setFontToSize:newFontSize.doubleValue];
              }
            }];
  const double pointSize = fontSize != nil ? fontSize.doubleValue : kDebugTextViewDefaultFontSize;
  self.font = [self _defaultFontWithSize:pointSize];
  self.delegate = self;
  _commandDelegate = commandDelegate;
  _outputController = [[DDebugConsoleOutputController alloc] initWithOutputTextView:self];
  _cursorPositionSnapshot = NSNotFound;
  _commandHistory = [NSMutableArray array];
  return self;
}

- (void)dealloc
{
  if (_notificationToken) {
    [NSNotificationCenter.defaultCenter removeObserver:_notificationToken];
  }
}

- (NSFont *)_defaultFontWithSize:(double)pointSize
{
  return [NSFont monospacedSystemFontOfSize:pointSize weight:NSFontWeightMedium];
}

- (void)setFontToSize:(double)pointSize
{
  NSFont *currentFont = self.font ?: [self _defaultFontWithSize:kDebugTextViewDefaultFontSize];
  NSFontManager *const manager = [NSFontManager sharedFontManager];
  currentFont = [manager convertFont:currentFont toSize:pointSize];
  self.font = currentFont;
}

- (void)setFont:(NSFont *)font
{
  [super setFont:font];
  [_outputController setFont:font];
}

- (BOOL)_handleFontSizeAdjustmentWithEvent:(NSEvent *)event
{
  // Helper function to adjust font size with limits
  NSFontManager *const manager = [NSFontManager sharedFontManager];
  const auto adjustTextSize = [&self, &manager](float amount) {
    NSFont *currentFont = self.font;
    const BOOL increasing = amount > 0;
    if (increasing && self.font.pointSize >= kDebugTextViewMaximumFontSize) {
      return NO; // No-op
    } else if (!increasing && self.font.pointSize <= kDebugTextViewMinimumFontSize) {
      return NO; // No-op
    }
    // Store our font size in user defaults
    const double newPointSize = currentFont.pointSize + amount;
    [NSUserDefaults.standardUserDefaults setDouble:newPointSize forKey:kDebugTextViewFontSizeKey];
    // Notify so other tabs can adjust the size
    [NSNotificationCenter.defaultCenter postNotificationName:kDebugTextViewFontSizeDidChangeNotification
                                                      object:self
                                                    userInfo:@{kDebugTextViewFontSizeKey : @(newPointSize)}];
    // Update our font
    currentFont = [manager convertFont:currentFont toSize:newPointSize];
    self.font = currentFont;
    return YES;
  };
  // Check if we are changing text size
  const BOOL commandDown = (event.modifierFlags & NSEventModifierFlagCommand) != 0;
  if (commandDown && event.keyCode == kDebugTextViewResetFontSizeKeyCode) {
    // Reset text size
    self.font = [manager convertFont:self.font toSize:kDebugTextViewDefaultFontSize];
    return YES;
  } else if (commandDown && event.keyCode == kDebugTextViewIncreaseFontSizeKeyCode) {
    // Increase text size
    return adjustTextSize(1);
  } else if (commandDown && event.keyCode == kDebugTextViewDecreaseFontSizeKeyCode) {
    // Decrease text size
    return adjustTextSize(-1);
  }
  // We didn't handle this
  return NO;
}

- (void)_ensureCursorAtEnd
{
  if (_cursorPositionSnapshot != NSNotFound) {
    self.selectedRange = NSMakeRange(_cursorPositionSnapshot, 0);
    _cursorPositionSnapshot = NSNotFound;
  }
}

- (void)mouseDown:(NSEvent *)event
{
  _mouseDown = YES;
  [super mouseDown:event];
  _mouseDown = NO;
}

- (void)keyDown:(NSEvent *)event
{
  if (_activeCommand) {
    // We can forward ctrl+c up here for console based commands that are continuous
    const BOOL controlDown = (event.modifierFlags & NSEventModifierFlagControl) != 0;
    if (controlDown && event.keyCode == 8 /* c */) {
      // Notify that ctrl+c has been pressed, this can terminate the current command
      [_commandDelegate debugConsoleTextViewTerminateActiveCommand:self];
    }
  }
  [self _ensureCursorAtEnd];
  if ([self _handleFontSizeAdjustmentWithEvent:event]) {
    // If we handled this then don't call super or we'll NSBeep()
    return;
  }
  [super keyDown:event];
}

- (void)updateInsertionPointStateAndRestartTimer:(BOOL)restartFlag
{
  // Don't update insertion point when clicking
  if (_mouseDown) {
    return;
  }
  [super updateInsertionPointStateAndRestartTimer:restartFlag];
}

- (NSRange)textView:(NSTextView *)textView
  willChangeSelectionFromCharacterRange:(NSRange)oldSelectedCharRange
                       toCharacterRange:(NSRange)newSelectedCharRange
{
  // Capture our current selection position so we can reset to it if we type a character
  if (_mouseDown && _cursorPositionSnapshot == NSNotFound) {
    _cursorPositionSnapshot = oldSelectedCharRange.location;
  }
  return newSelectedCharRange;
}

- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  // We still want to process these commands if our buffer is empty, which is possible
  // if the prompt is visible but no text has been entered, so ensure we never have a nil string here
  NSString *const currentBuffer = _outputController.currentInputBuffer ?: @"";

  // Helper function to allow or deny certain commands to be handled by the system
  const auto shouldHandleEventIfInBufferBounds = [&self, &currentBuffer]() {
    if (currentBuffer.length == 0) {
      // No buffer, deny. This is backwards because we are saying we handled it ourselves
      return YES;
    }
    NSUInteger currentSelectionOrigin = self.selectedRange.location;
    NSUInteger commandPromptOrigin = self.textStorage.string.length - currentBuffer.length;
    if (currentSelectionOrigin > commandPromptOrigin) {
      // Allow, we didn't handle this so the system should
      return NO;
    }
    // Default to us handling it to prevent unexpected changes from the system
    return YES;
  };

  // Helper function to replace the contents of the current text buffer
  const auto updateBufferWithString = [&self, &currentBuffer](NSString *replacement) {
    NSUInteger commandPromptOrigin = self.textStorage.string.length - currentBuffer.length;
    NSRange replacementRange = NSMakeRange(commandPromptOrigin, currentBuffer.length);
    [self.textStorage replaceCharactersInRange:replacementRange withString:replacement];
  };

  // Enter
  if (commandSelector == @selector(insertNewline:)) {
    // Write a new line now as our command delegate may also write content
    if (_activeCommand) {
      [_outputController write:currentBuffer];
      [_commandDelegate debugConsoleTextView:self didEnterText:currentBuffer];
    } else {
      [_commandHistory addObject:currentBuffer];
      // Whenever we push history we reset this to the end. Pressing up will decrement
      // and show the history result so it's ok that this is .count and not count - 1
      _commandHistoryIndex = _commandHistory.count;
      [_commandDelegate debugConsoleTextView:self shouldRunCommand:currentBuffer];
    }
    return YES;
  }
  // Back History
  else if (commandSelector == @selector(moveUp:)) {
    if (_commandHistory.count > 0 && _commandHistoryIndex > 0) {
      _commandHistoryIndex--;
      updateBufferWithString(_commandHistory[_commandHistoryIndex]);
    }
    return YES;
  } else if (commandSelector == @selector(moveDown:)) {
    if (_commandHistory.count > 0 && _commandHistoryIndex < _commandHistory.count - 1) {
      _commandHistoryIndex++;
      updateBufferWithString(_commandHistory[_commandHistoryIndex]);
    } else {
      // Clear out the history if you get to the end of the list
      _commandHistoryIndex = _commandHistory.count;
      updateBufferWithString(@"");
    }
    return YES;
  }
  // Special case delete backward
  else if (commandSelector == @selector(deleteBackward:)) {
    // We have to pass NO to allow the system to handle this
    return !(currentBuffer.length > 0);
  }
  // Keyboard navigation is allowed as long as we have a valid buffer/cursor position
  else if (commandSelector == @selector(moveWordLeftAndModifySelection:) ||
           commandSelector == @selector(moveLeftAndModifySelection:) || commandSelector == @selector(moveWordLeft:) ||
           commandSelector == @selector(moveLeft:)) {
    return shouldHandleEventIfInBufferBounds();
  }
  // Special case moving to the start of the buffer
  else if (commandSelector == @selector(moveToLeftEndOfLine:)) {
    // Move to the front of the command buffer
    if (shouldHandleEventIfInBufferBounds() == NO) {
      // We allowed this action to occur meaning we have a buffer, so move the cursor
      NSUInteger commandPromptOrigin = self.textStorage.string.length - currentBuffer.length;
      self.selectedRange = NSMakeRange(commandPromptOrigin, 0);
    }
    return YES;
  }
  // Special case moving to the start of the buffer and selecting
  else if (commandSelector == @selector(moveToLeftEndOfLineAndModifySelection:)) {
    // Select the command buffer
    if (shouldHandleEventIfInBufferBounds() == NO) {
      // We allowed this action to occur meaning we have a buffer, so move the cursor
      NSUInteger commandPromptOrigin = self.textStorage.string.length - currentBuffer.length;
      self.selectedRange = NSMakeRange(commandPromptOrigin, currentBuffer.length);
    }
    return YES;
  }

  return NO;
}

@end
