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

#import <XCTest/XCTest.h>

#import <AppKit/AppKit.h>
#import <ViewUtils/DETextView.h>

#pragma mark - Testing Category

@interface DETextView (Testing)
- (NSRect)cursorRectRange;
@end

#pragma mark - Test Class

@interface DETextViewTests : XCTestCase
@end

@implementation DETextViewTests {
  DETextView *_textView;
}

- (void)setUp
{
  [super setUp];
  _textView = [[DETextView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
}

- (void)tearDown
{
  _textView = nil;
  [super tearDown];
}

#pragma mark - textContainerOrigin — offset behavior

- (void)testTextContainerOrigin_WhenOffsetApplied_ShiftsOriginByExactOffset
{
  _textView.originOffset = CGPointZero;
  NSPoint baseOrigin = [_textView textContainerOrigin];

  CGPoint offset = CGPointMake(10.0, 5.0);
  _textView.originOffset = offset;
  NSPoint offsetOrigin = [_textView textContainerOrigin];

  XCTAssertEqualWithAccuracy(
    offsetOrigin.x - baseOrigin.x, 10.0, 0.001, @"X offset should shift origin by exactly 10 points");
  XCTAssertEqualWithAccuracy(
    offsetOrigin.y - baseOrigin.y, 5.0, 0.001, @"Y offset should shift origin by exactly 5 points");
}

#pragma mark - cursorRectRange — computation with text content

- (void)testCursorRectRange_WhenSelectionExists_ReturnsRectMatchingTextContainerOrigin
{
  [_textView.textStorage replaceCharactersInRange:NSMakeRange(0, 0) withString:@"Hello World"];
  NSTextContainer *textContainer = _textView.textContainer;
  XCTAssertNotNil(textContainer, @"Text container must exist for layout");
  [_textView.layoutManager ensureLayoutForTextContainer:textContainer];

  // Select the full text range so the bounding rect covers actual glyphs
  [_textView setSelectedRange:NSMakeRange(0, _textView.textStorage.length)];

  _textView.originOffset = CGPointZero;
  NSRect rect = [_textView cursorRectRange];
  NSPoint containerOrigin = [_textView textContainerOrigin];

  XCTAssertGreaterThan(rect.size.width, 0.0, @"Cursor rect width should be positive for a non-empty selection");
  XCTAssertGreaterThan(rect.size.height, 0.0, @"Cursor rect height should be positive for a non-empty selection");
  // The rect origin includes the container origin plus the line fragment padding
  XCTAssertGreaterThanOrEqual(
    rect.origin.x, containerOrigin.x, @"Cursor rect origin X should be at or after the text container origin X");
  XCTAssertGreaterThanOrEqual(
    rect.origin.y, containerOrigin.y, @"Cursor rect origin Y should be at or after the text container origin Y");
  XCTAssertTrue(NSContainsRect(_textView.bounds, rect), @"Cursor rect should be within the text view's bounds");
}

- (void)testCursorRectRange_WhenOriginOffsetApplied_RectShiftsByOffset
{
  [_textView.textStorage replaceCharactersInRange:NSMakeRange(0, 0) withString:@"Test"];
  NSTextContainer *textContainer = _textView.textContainer;
  XCTAssertNotNil(textContainer, @"Text container must exist for layout");
  [_textView.layoutManager ensureLayoutForTextContainer:textContainer];

  _textView.originOffset = CGPointZero;
  NSRect baseRect = [_textView cursorRectRange];

  _textView.originOffset = CGPointMake(20.0, 10.0);
  NSRect offsetRect = [_textView cursorRectRange];

  // cursorRectRange uses textContainerOrigin which includes the offset
  XCTAssertEqualWithAccuracy(
    offsetRect.origin.x - baseRect.origin.x, 20.0, 0.001, @"Cursor rect X should shift by the origin offset");
  XCTAssertEqualWithAccuracy(
    offsetRect.origin.y - baseRect.origin.y, 10.0, 0.001, @"Cursor rect Y should shift by the origin offset");
}

@end
