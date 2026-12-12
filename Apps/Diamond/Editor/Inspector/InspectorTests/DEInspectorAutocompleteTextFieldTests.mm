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

#import <Inspector/DEInspectorAutocompleteController.h>
#import <Inspector/DEInspectorAutocompleteOption.h>
#import <Inspector/DEInspectorAutocompleteTextField.h>
#import <Inspector/DEInspectorTextField+Subclass.h>
#import <Utils/DESafeAccess.h>

#pragma mark - Expose Private Interface for Testing

@interface DEInspectorAutocompleteTextField (Testing) <DEInspectorAutocompleteControllerDelegate>
@end

#pragma mark - Test Responder

// NOLINTBEGIN(facebook-missing-designated-initializer-check)
@interface _DEAutocompleteTestResponder : NSResponder <DEInspectorAutocompleteTextFieldResponder>
@property (nonatomic, strong) DEInspectorAutocompleteTextField *lastField;
@property (nonatomic, assign) NSUInteger didSelectCount;
@property (nonatomic, copy) NSString *lastSelectedIdentifier;
@end

@implementation _DEAutocompleteTestResponder

- (void)autocompleteField:(DEInspectorAutocompleteTextField *)field
  didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option
{
  self.lastField = field;
  self.lastSelectedIdentifier = option.identifier;
  self.didSelectCount++;
}

@end
// NOLINTEND(facebook-missing-designated-initializer-check)

#pragma mark - Test Class

@interface DEInspectorAutocompleteTextFieldTests : XCTestCase
@end

@implementation DEInspectorAutocompleteTextFieldTests {
  DEInspectorAutocompleteTextField *_textField;
  NSWindow *_window;
}

- (void)setUp
{
  [super setUp];
  _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 400, 200)
                                        styleMask:NSWindowStyleMaskBorderless
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
  _textField = [[DEInspectorAutocompleteTextField alloc] initWithFrame:NSMakeRect(0, 0, 200, 22)];
  [_window.contentView addSubview:_textField];
}

- (void)tearDown
{
  _textField = nil;
  _window = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (std::vector<DEInspectorAutocompleteOption>)sampleOptions
{
  return {
    {.identifier = @"opt1",
     .title = @"Option One",
     .subtitle = @"Sub1",
     .iconName = @"icon1",
     .autoSelectRequiresExactMatch = NO},
    {.identifier = @"opt2",
     .title = @"Option Two",
     .subtitle = @"Sub2",
     .iconName = @"icon2",
     .autoSelectRequiresExactMatch = YES},
  };
}

#pragma mark - textFieldDidBecomeFirstResponder

- (void)testTextFieldDidBecomeFirstResponder_WithOptions_ShowsArrows
{
  _textField.autoCompleteOptions = [self sampleOptions];

  NSTextField *dummyField = [[NSTextField alloc] init];
  [_textField textFieldDidBecomeFirstResponder:dummyField];

  // showArrows setter creates and unhides the arrows view but doesn't update the backing ivar,
  // so we verify the arrows view is visible instead
  NSView *arrows = [_textField valueForKey:@"_arrows"];
  XCTAssertNotNil(arrows, @"Arrows view should be created when options are set and field becomes first responder");
  XCTAssertFalse(arrows.hidden, @"Arrows view should be visible when autocomplete options are set");
}

- (void)testTextFieldDidBecomeFirstResponder_WithEmptyOptions_DoesNotShowArrows
{
  _textField.autoCompleteOptions = {};

  NSTextField *dummyField = [[NSTextField alloc] init];
  [_textField textFieldDidBecomeFirstResponder:dummyField];

  NSView *arrows = [_textField valueForKey:@"_arrows"];
  // Either arrows is nil or it's hidden
  XCTAssertTrue(arrows == nil || arrows.hidden,
                @"Arrows view should not be visible when autocomplete options are empty");
}

#pragma mark - textFieldDidResignFirstResponder

- (void)testTextFieldDidResignFirstResponder_HidesArrows
{
  _textField.autoCompleteOptions = [self sampleOptions];

  // First trigger become first responder to show arrows
  NSTextField *dummyField = [[NSTextField alloc] init];
  [_textField textFieldDidBecomeFirstResponder:dummyField];

  NSView *arrows = [_textField valueForKey:@"_arrows"];
  XCTAssertNotNil(arrows, @"Arrows should exist after becoming first responder with options");
  XCTAssertFalse(arrows.hidden, @"Arrows should be visible after becoming first responder");

  // Now resign
  [_textField textFieldDidResignFirstResponder:dummyField];

  XCTAssertTrue(arrows.hidden, @"Arrows view should be hidden after resigning first responder");
}

#pragma mark - setAutoCompleteOptions

- (void)testSetAutoCompleteOptions_WithNonEmptyOptions_CreatesController
{
  _textField.autoCompleteOptions = [self sampleOptions];

  // Verify the controller was created by checking that delegation methods don't crash
  // and that bestMatchingAutocompleteOptionWithText works
  auto result = [_textField bestMatchingAutocompleteOptionWithText:@"Option One"];
  XCTAssertTrue(result.has_value(), @"Should find a matching option after setting autocomplete options");
  XCTAssertEqualObjects(result->identifier, @"opt1", @"Should match the first option");
}

- (void)testSetAutoCompleteOptions_WithEmptyOptions_ClearsController
{
  _textField.autoCompleteOptions = [self sampleOptions];
  _textField.autoCompleteOptions = {};

  auto result = [_textField bestMatchingAutocompleteOptionWithText:@"Option One"];
  XCTAssertFalse(result.has_value(), @"Should not find matching options after clearing");
}

#pragma mark - bestMatchingAutocompleteOptionWithText

- (void)testBestMatchingAutocompleteOptionWithText_ExactMatch_ReturnsOption
{
  _textField.autoCompleteOptions = [self sampleOptions];

  auto result = [_textField bestMatchingAutocompleteOptionWithText:@"Option Two"];
  XCTAssertTrue(result.has_value(), @"Should find exact match");
  XCTAssertEqualObjects(result->identifier, @"opt2", @"Should return the matching option's identifier");
}

- (void)testBestMatchingAutocompleteOptionWithText_NoMatch_ReturnsEmpty
{
  _textField.autoCompleteOptions = [self sampleOptions];

  auto result = [_textField bestMatchingAutocompleteOptionWithText:@"Nonexistent"];
  XCTAssertFalse(result.has_value(), @"Should not find a match for nonexistent text");
}

#pragma mark - bestMatchingAutocompleteOptionWithTextPrefix

- (void)testBestMatchingAutocompleteOptionWithTextPrefix_MatchingPrefix_ReturnsOption
{
  _textField.autoCompleteOptions = [self sampleOptions];

  auto result = [_textField bestMatchingAutocompleteOptionWithTextPrefix:@"Option"];
  XCTAssertTrue(result.has_value(), @"Should find a prefix match");
}

- (void)testBestMatchingAutocompleteOptionWithTextPrefix_NoMatchingPrefix_ReturnsEmpty
{
  _textField.autoCompleteOptions = [self sampleOptions];

  auto result = [_textField bestMatchingAutocompleteOptionWithTextPrefix:@"ZZZ"];
  XCTAssertFalse(result.has_value(), @"Should not find a match for non-matching prefix");
}

#pragma mark - handleCommandWithSelector

- (void)testHandleCommandWithSelector_CancelOperation_ReturnsFalseWhenPanelNotVisible
{
  _textField.autoCompleteOptions = [self sampleOptions];

  // Without a visible autocomplete panel, cancelOperation: should not be handled
  BOOL handled = [_textField handleCommandWithSelector:@selector(cancelOperation:)];

  XCTAssertFalse(handled, @"cancelOperation: should not be handled when autocomplete panel is not visible");
}

#pragma mark - autocompleteController:shouldUpdateText:

- (void)testAutocompleteControllerShouldUpdateText_UpdatesUnderlyingTextField
{
  _textField.autoCompleteOptions = [self sampleOptions];

  // Call the delegate method directly
  DEInspectorAutocompleteController *controller = [_textField valueForKey:@"_autocompleteController"];
  XCTAssertNotNil(controller, @"Controller should exist after setting options");

  id<DEInspectorAutocompleteControllerDelegate> delegate =
    DESafeCastToProtocol(_textField, DEInspectorAutocompleteControllerDelegate);
  [delegate autocompleteController:controller shouldUpdateText:@"Updated Text"];

  // The underlying text field should be updated
  NSTextField *underlyingField = [_textField valueForKey:@"_valueField"];
  XCTAssertEqualObjects(
    underlyingField.stringValue, @"Updated Text", @"Underlying text field should be updated with the provided text");
}

#pragma mark - autocompleteControllerShouldFindNextKeyView

- (void)testAutocompleteControllerShouldFindNextKeyView_WithNextKeyView_MakesItFirstResponder
{
  _textField.autoCompleteOptions = [self sampleOptions];

  // Create a view that can become key view
  NSTextField *nextField = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 30, 200, 22)];
  [_window.contentView addSubview:nextField];

  // Set up key view loop
  NSView *keyView = [_textField viewForKeyViewLoop];
  keyView.nextKeyView = nextField;

  // Use a partial mock on the window to verify makeFirstResponder: is called
  id windowMock = OCMPartialMock(_window);
  OCMExpect([windowMock makeFirstResponder:nextField]);

  DEInspectorAutocompleteController *controller = [_textField valueForKey:@"_autocompleteController"];
  id<DEInspectorAutocompleteControllerDelegate> delegate =
    DESafeCastToProtocol(_textField, DEInspectorAutocompleteControllerDelegate);
  [delegate autocompleteControllerShouldFindNextKeyView:controller];

  OCMVerifyAll(windowMock);
  [windowMock stopMocking];
}

- (void)testAutocompleteControllerShouldFindNextKeyView_WithNoEligibleKeyView_DoesNotChangeFirstResponder
{
  _textField.autoCompleteOptions = [self sampleOptions];
  DEInspectorAutocompleteController *controller = [_textField valueForKey:@"_autocompleteController"];

  // Capture current first responder before the call
  id currentFirstResponder = _window.firstResponder;

  // No next key view set, so the loop should terminate without changing first responder
  id<DEInspectorAutocompleteControllerDelegate> delegate =
    DESafeCastToProtocol(_textField, DEInspectorAutocompleteControllerDelegate);
  [delegate autocompleteControllerShouldFindNextKeyView:controller];

  // First responder should remain unchanged when no eligible key view exists
  XCTAssertEqual(_window.firstResponder,
                 currentFirstResponder,
                 @"First responder should not change when no eligible next key view exists");
}

#pragma mark - autocompleteController:didSelectAutocompleteOption:

- (void)testAutocompleteControllerDidSelectOption_SendsActionThroughResponderChain
{
  _textField.autoCompleteOptions = [self sampleOptions];

  // Set up a responder in the chain that handles the action
  _DEAutocompleteTestResponder *responder = [[_DEAutocompleteTestResponder alloc] init];
  responder.nextResponder = _textField.nextResponder;
  _textField.nextResponder = responder;

  DEInspectorAutocompleteController *controller = [_textField valueForKey:@"_autocompleteController"];
  DEInspectorAutocompleteOption option = {
    .identifier = @"testId",
    .title = @"Test Title",
    .subtitle = @"Test Sub",
    .iconName = @"testIcon",
    .autoSelectRequiresExactMatch = NO,
  };

  id<DEInspectorAutocompleteControllerDelegate> delegate =
    DESafeCastToProtocol(_textField, DEInspectorAutocompleteControllerDelegate);
  [delegate autocompleteController:controller didSelectAutocompleteOption:option];

  XCTAssertEqual(responder.didSelectCount, 1u, @"Responder should receive the autocomplete selection action");
  XCTAssertEqualObjects(
    responder.lastSelectedIdentifier, @"testId", @"Responder should receive the correct option identifier");
  XCTAssertEqual(responder.lastField, _textField, @"Responder should receive the text field as sender");
}

@end
