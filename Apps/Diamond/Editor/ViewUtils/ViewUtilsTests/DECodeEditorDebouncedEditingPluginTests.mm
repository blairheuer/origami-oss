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

#import <ViewUtils/DECodeEditorDebouncedEditingPlugin.h>
#import <ViewUtils/DECodeEditorUpdateSource.h>

#pragma mark - Test Class

@interface DECodeEditorDebouncedEditingPluginTests : XCTestCase
@end

@implementation DECodeEditorDebouncedEditingPluginTests

#pragma mark - codeEditorTextDidChange — CodePath source (early return)

- (void)testTextDidChange_WhenUpdateSourceIsCodePath_DoesNotFireCallback
{
  XCTestExpectation *expectation = [self expectationWithDescription:@"Callback should not fire"];
  expectation.inverted = YES;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.05
                                                             onEdited:^(NSString *text) {
                                                               [expectation fulfill];
                                                             }];
  [plugin codeEditorTextDidChange:@"hello" updateSource:DECodeEditorUpdateSourceCodePath];
  [self waitForExpectations:@[ expectation ] timeout:0.2];
}

#pragma mark - codeEditorTextDidChange — ManualEdit source (fires callback)

- (void)testTextDidChange_WhenUpdateSourceIsManualEdit_FiresCallbackWithText
{
  XCTestExpectation *expectation = [self expectationWithDescription:@"Callback should fire"];
  __block NSString *receivedText = nil;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.05
                                                             onEdited:^(NSString *text) {
                                                               receivedText = text;
                                                               [expectation fulfill];
                                                             }];
  [plugin codeEditorTextDidChange:@"typed text" updateSource:DECodeEditorUpdateSourceManualEdit];
  [self waitForExpectations:@[ expectation ] timeout:1.0];
  XCTAssertEqualObjects(receivedText, @"typed text", @"Callback should receive the exact text that was typed");
}

#pragma mark - codeEditorTextDidChange — Paste source (fires callback)

- (void)testTextDidChange_WhenUpdateSourceIsPaste_FiresCallbackWithText
{
  XCTestExpectation *expectation = [self expectationWithDescription:@"Callback should fire for paste"];
  __block NSString *receivedText = nil;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.05
                                                             onEdited:^(NSString *text) {
                                                               receivedText = text;
                                                               [expectation fulfill];
                                                             }];
  [plugin codeEditorTextDidChange:@"pasted content" updateSource:DECodeEditorUpdateSourcePaste];
  [self waitForExpectations:@[ expectation ] timeout:1.0];
  XCTAssertEqualObjects(receivedText, @"pasted content", @"Callback should receive the pasted text");
}

#pragma mark - Debounce behavior — rapid calls coalesce

- (void)testTextDidChange_WhenCalledRapidly_OnlyFiresCallbackOnce
{
  XCTestExpectation *expectation = [self expectationWithDescription:@"Callback fires once"];
  __block NSInteger callCount = 0;
  __block NSString *receivedText = nil;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.1
                                                             onEdited:^(NSString *text) {
                                                               callCount++;
                                                               receivedText = text;
                                                               [expectation fulfill];
                                                             }];
  // Simulate rapid typing — each call should invalidate the previous timer
  [plugin codeEditorTextDidChange:@"a" updateSource:DECodeEditorUpdateSourceManualEdit];
  [plugin codeEditorTextDidChange:@"ab" updateSource:DECodeEditorUpdateSourceManualEdit];
  [plugin codeEditorTextDidChange:@"abc" updateSource:DECodeEditorUpdateSourceManualEdit];

  [self waitForExpectations:@[ expectation ] timeout:1.0];
  XCTAssertEqual(callCount, 1, @"Debounce should coalesce rapid calls into a single callback");
  XCTAssertEqualObjects(receivedText, @"abc", @"Callback should receive the last text submitted");
}

#pragma mark - Debounce behavior — separated calls fire independently

- (void)testTextDidChange_WhenCalledAfterDebounceExpires_FiresCallbackAgain
{
  XCTestExpectation *firstExpectation = [self expectationWithDescription:@"First callback"];
  XCTestExpectation *secondExpectation = [self expectationWithDescription:@"Second callback"];
  __block NSInteger callCount = 0;
  __block NSString *lastReceivedText = nil;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.05
                                                             onEdited:^(NSString *text) {
                                                               callCount++;
                                                               lastReceivedText = text;
                                                               if (callCount == 1) {
                                                                 [firstExpectation fulfill];
                                                               } else if (callCount == 2) {
                                                                 [secondExpectation fulfill];
                                                               }
                                                             }];

  [plugin codeEditorTextDidChange:@"first" updateSource:DECodeEditorUpdateSourceManualEdit];
  [self waitForExpectations:@[ firstExpectation ] timeout:1.0];

  // After the first debounce fires, send another change
  [plugin codeEditorTextDidChange:@"second" updateSource:DECodeEditorUpdateSourceManualEdit];
  [self waitForExpectations:@[ secondExpectation ] timeout:1.0];

  XCTAssertEqual(callCount, 2, @"Each debounce period should fire its own callback");
  XCTAssertEqualObjects(lastReceivedText, @"second", @"Second callback should receive the second text");
}

#pragma mark - Mixed update sources

- (void)testTextDidChange_WhenCodePathFollowedByManualEdit_OnlyManualEditFiresCallback
{
  XCTestExpectation *expectation = [self expectationWithDescription:@"Callback fires for manual edit"];
  __block NSString *receivedText = nil;
  __block NSInteger callCount = 0;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.05
                                                             onEdited:^(NSString *text) {
                                                               callCount++;
                                                               receivedText = text;
                                                               [expectation fulfill];
                                                             }];

  // CodePath source should be ignored
  [plugin codeEditorTextDidChange:@"code path text" updateSource:DECodeEditorUpdateSourceCodePath];
  // ManualEdit source should schedule the timer
  [plugin codeEditorTextDidChange:@"manual text" updateSource:DECodeEditorUpdateSourceManualEdit];

  [self waitForExpectations:@[ expectation ] timeout:1.0];
  XCTAssertEqual(callCount, 1, @"Only the manual edit should trigger the callback");
  XCTAssertEqualObjects(receivedText, @"manual text", @"Callback should receive the manual edit text");
}

#pragma mark - Debounce delay is respected

- (void)testTextDidChange_WithLongerDelay_CallbackDoesNotFirePrematurely
{
  XCTestExpectation *prematureExpectation = [self expectationWithDescription:@"Should not fire prematurely"];
  prematureExpectation.inverted = YES;

  DECodeEditorDebouncedEditingPlugin *plugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:0.5
                                                             onEdited:^(NSString *text) {
                                                               [prematureExpectation fulfill];
                                                             }];

  [plugin codeEditorTextDidChange:@"delayed" updateSource:DECodeEditorUpdateSourceManualEdit];
  // Wait only 0.1s — the 0.5s debounce should not have fired yet
  [self waitForExpectations:@[ prematureExpectation ] timeout:0.1];
}

@end
