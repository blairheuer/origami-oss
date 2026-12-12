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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <DebugCore/DDebugCommand.h>
#import <EditorUI/DEDebugConsoleTextView.h>

static NSString *const kCommandPromptCursor = @"-> ";

#pragma mark - Test Helpers

@interface DEDebugConsoleTextView (Testing) <NSTextViewDelegate>
- (void)setFontToSize:(double)pointSize;
- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector;
- (NSRange)textView:(NSTextView *)textView
  willChangeSelectionFromCharacterRange:(NSRange)oldSelectedCharRange
                       toCharacterRange:(NSRange)newSelectedCharRange;
@end

/// Helper to create a text view with a mock delegate and set up the text storage
/// with a prompt and optional buffer text.
static DEDebugConsoleTextView *_createTextView(id mockDelegate)
{
  DEDebugConsoleTextView *tv = [[DEDebugConsoleTextView alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)
                                                             commandDelegate:mockDelegate];
  return tv;
}

/// Sets the text storage to simulate a prompt with the given buffer text.
static void _setPromptWithBuffer(DEDebugConsoleTextView *tv, NSString *buffer)
{
  NSString *content = [kCommandPromptCursor stringByAppendingString:buffer];
  [tv.textStorage replaceCharactersInRange:NSMakeRange(0, tv.textStorage.length) withString:content];
  // Place cursor at end
  tv.selectedRange = NSMakeRange(tv.textStorage.length, 0);
}

#pragma mark - Test Class

@interface DEDebugConsoleTextViewTests : XCTestCase
@end

@implementation DEDebugConsoleTextViewTests {
  id _mockDelegate;
  DEDebugConsoleTextView *_sut;
}

- (void)setUp
{
  [super setUp];
  _mockDelegate = OCMProtocolMock(@protocol(DEDebugConsoleTextViewCommandDelegate));
  _sut = _createTextView(_mockDelegate);
}

- (void)tearDown
{
  [_mockDelegate stopMocking];
  _sut = nil;
  [super tearDown];
}

#pragma mark - doCommandBySelector: insertNewline (no active command)

- (void)testInsertNewline_WhenNoActiveCommand_CallsShouldRunCommand
{
  _setPromptWithBuffer(_sut, @"help");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  XCTAssertTrue(handled, @"insertNewline should always return YES");
  OCMVerify([_mockDelegate debugConsoleTextView:_sut shouldRunCommand:@"help"]);
}

- (void)testInsertNewline_WhenNoActiveCommand_AddsToCommandHistory
{
  _setPromptWithBuffer(_sut, @"first");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  _setPromptWithBuffer(_sut, @"second");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  // Verify history by pressing up twice
  _setPromptWithBuffer(_sut, @"");
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];
  NSString *lastLine = [_sut.textStorage.string componentsSeparatedByString:@"\n"].lastObject;
  // The buffer should now contain "second" (most recent)
  XCTAssertTrue([lastLine hasSuffix:@"second"], @"Up arrow should show most recent command, got: %@", lastLine);
}

#pragma mark - doCommandBySelector: insertNewline (with active command)

- (void)testInsertNewline_WhenActiveCommand_CallsDidEnterText
{
  _sut.activeCommand = OCMClassMock([DDebugCommand class]);
  _setPromptWithBuffer(_sut, @"input text");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  XCTAssertTrue(handled, @"insertNewline should always return YES");
  OCMVerify([_mockDelegate debugConsoleTextView:_sut didEnterText:@"input text"]);
}

#pragma mark - doCommandBySelector: moveUp (command history)

- (void)testMoveUp_WhenNoHistory_ReturnsYESWithoutChangingBuffer
{
  _setPromptWithBuffer(_sut, @"current");
  NSString *beforeText = [_sut.textStorage.string copy];

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];

  XCTAssertTrue(handled, @"moveUp should always return YES");
  XCTAssertEqualObjects(_sut.textStorage.string, beforeText, @"Buffer should not change when no history");
}

- (void)testMoveUp_WhenHistoryExists_ShowsPreviousCommand
{
  // Add commands to history
  _setPromptWithBuffer(_sut, @"alpha");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];
  _setPromptWithBuffer(_sut, @"beta");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  // Now press up
  _setPromptWithBuffer(_sut, @"");
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];

  NSString *text = _sut.textStorage.string;
  XCTAssertTrue([text hasSuffix:@"beta"], @"First up should show 'beta', got: %@", text);
}

- (void)testMoveUp_Twice_ShowsOlderCommand
{
  _setPromptWithBuffer(_sut, @"alpha");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];
  _setPromptWithBuffer(_sut, @"beta");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  _setPromptWithBuffer(_sut, @"");
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];

  NSString *text = _sut.textStorage.string;
  XCTAssertTrue([text hasSuffix:@"alpha"], @"Second up should show 'alpha', got: %@", text);
}

#pragma mark - doCommandBySelector: moveDown (command history)

- (void)testMoveDown_WhenAtEndOfHistory_ClearsBuffer
{
  _setPromptWithBuffer(_sut, @"cmd");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  _setPromptWithBuffer(_sut, @"");
  // Move up to show "cmd"
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];
  // Move down past end
  [_sut textView:_sut doCommandBySelector:@selector(moveDown:)];

  NSString *text = _sut.textStorage.string;
  XCTAssertTrue([text hasSuffix:kCommandPromptCursor], @"Down past end should clear buffer, got: %@", text);
}

- (void)testMoveDown_WhenInMiddleOfHistory_ShowsNewerCommand
{
  _setPromptWithBuffer(_sut, @"first");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];
  _setPromptWithBuffer(_sut, @"second");
  [_sut textView:_sut doCommandBySelector:@selector(insertNewline:)];

  _setPromptWithBuffer(_sut, @"");
  // Go up twice to "first"
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];
  [_sut textView:_sut doCommandBySelector:@selector(moveUp:)];
  // Go down once to "second"
  [_sut textView:_sut doCommandBySelector:@selector(moveDown:)];

  NSString *text = _sut.textStorage.string;
  XCTAssertTrue([text hasSuffix:@"second"], @"Down should show 'second', got: %@", text);
}

- (void)testMoveDown_AlwaysReturnsYES
{
  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveDown:)];
  XCTAssertTrue(handled, @"moveDown should always return YES");
}

#pragma mark - doCommandBySelector: deleteBackward

- (void)testDeleteBackward_WhenBufferHasContent_AllowsSystemHandling
{
  _setPromptWithBuffer(_sut, @"x");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(deleteBackward:)];

  XCTAssertFalse(handled, @"deleteBackward should return NO (allow system) when buffer has content");
}

- (void)testDeleteBackward_WhenBufferEmpty_PreventsSystemHandling
{
  _setPromptWithBuffer(_sut, @"");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(deleteBackward:)];

  XCTAssertTrue(handled, @"deleteBackward should return YES (block system) when buffer is empty");
}

#pragma mark - doCommandBySelector: left movement

- (void)testMoveLeft_WhenBufferEmpty_ReturnsYES
{
  _setPromptWithBuffer(_sut, @"");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveLeft:)];

  XCTAssertTrue(handled, @"moveLeft should return YES when buffer is empty");
}

- (void)testMoveLeft_WhenCursorInBuffer_AllowsMovement
{
  _setPromptWithBuffer(_sut, @"hello");
  // Cursor is at end of text, which is inside the buffer
  NSUInteger bufferStart = _sut.textStorage.length - 5;
  _sut.selectedRange = NSMakeRange(bufferStart + 3, 0); // cursor inside buffer

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveLeft:)];

  XCTAssertFalse(handled, @"moveLeft should return NO (allow system) when cursor is inside buffer");
}

- (void)testMoveLeft_WhenCursorAtPromptOrigin_BlocksMovement
{
  _setPromptWithBuffer(_sut, @"hello");
  NSUInteger bufferStart = _sut.textStorage.length - 5;
  _sut.selectedRange = NSMakeRange(bufferStart, 0); // cursor at start of buffer

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveLeft:)];

  XCTAssertTrue(handled, @"moveLeft should return YES (block system) when cursor is at prompt origin");
}

- (void)testMoveWordLeft_WhenBufferEmpty_ReturnsYES
{
  _setPromptWithBuffer(_sut, @"");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveWordLeft:)];

  XCTAssertTrue(handled, @"moveWordLeft should return YES when buffer is empty");
}

#pragma mark - doCommandBySelector: moveToLeftEndOfLine

- (void)testMoveToLeftEndOfLine_WhenBufferEmpty_ReturnsYES
{
  _setPromptWithBuffer(_sut, @"");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveToLeftEndOfLine:)];

  XCTAssertTrue(handled, @"moveToLeftEndOfLine should return YES when buffer is empty");
}

- (void)testMoveToLeftEndOfLine_WhenBufferHasContent_MovesCursorToBufferStart
{
  _setPromptWithBuffer(_sut, @"hello");
  NSUInteger expectedOrigin = _sut.textStorage.length - 5;

  [_sut textView:_sut doCommandBySelector:@selector(moveToLeftEndOfLine:)];

  XCTAssertEqual(_sut.selectedRange.location, expectedOrigin, @"Cursor should move to start of buffer");
  XCTAssertEqual(_sut.selectedRange.length, (NSUInteger)0, @"Selection length should be 0");
}

#pragma mark - doCommandBySelector: moveToLeftEndOfLineAndModifySelection

- (void)testMoveToLeftEndOfLineAndModifySelection_WhenBufferEmpty_ReturnsYES
{
  _setPromptWithBuffer(_sut, @"");

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveToLeftEndOfLineAndModifySelection:)];

  XCTAssertTrue(handled, @"Should return YES when buffer is empty");
}

- (void)testMoveToLeftEndOfLineAndModifySelection_WhenBufferHasContent_SelectsEntireBuffer
{
  _setPromptWithBuffer(_sut, @"hello");
  NSUInteger expectedOrigin = _sut.textStorage.length - 5;

  [_sut textView:_sut doCommandBySelector:@selector(moveToLeftEndOfLineAndModifySelection:)];

  XCTAssertEqual(_sut.selectedRange.location, expectedOrigin, @"Selection should start at buffer origin");
  XCTAssertEqual(_sut.selectedRange.length, (NSUInteger)5, @"Selection should cover entire buffer");
}

#pragma mark - doCommandBySelector: unhandled selector

- (void)testUnhandledSelector_ReturnsFalse
{
  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(selectAll:)];

  XCTAssertFalse(handled, @"Unhandled selectors should return NO");
}

#pragma mark - setFontToSize

- (void)testSetFontToSize_ChangesToDifferentSize
{
  CGFloat originalSize = _sut.font.pointSize;
  CGFloat newSize = originalSize + 5.0;

  [_sut setFontToSize:newSize];

  XCTAssertEqualWithAccuracy(
    _sut.font.pointSize, newSize, 0.5, @"Font size should change from %.0f to %.0f", originalSize, newSize);
}

#pragma mark - doCommandBySelector: moveLeftAndModifySelection

- (void)testMoveLeftAndModifySelection_WhenCursorInBuffer_AllowsMovement
{
  _setPromptWithBuffer(_sut, @"hello world");
  NSUInteger bufferStart = _sut.textStorage.length - 11;
  _sut.selectedRange = NSMakeRange(bufferStart + 5, 0);

  BOOL handled = [_sut textView:_sut doCommandBySelector:@selector(moveLeftAndModifySelection:)];

  XCTAssertFalse(handled, @"moveLeftAndModifySelection should allow system handling when cursor is inside buffer");
}

@end
