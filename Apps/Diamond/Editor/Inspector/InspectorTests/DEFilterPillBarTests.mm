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

#import <Inspector/DEFilterPillBar.h>
#import <Inspector/DEPillButton.h>

#pragma mark - Test Delegate

@interface _DEFilterPillBarTestDelegate : NSObject <DEFilterPillBarDelegate>
@property (nonatomic, strong) DEFilterPillBar *lastPillBar;
@property (nonatomic, copy) NSString *lastTitle;
@property (nonatomic, assign) NSUInteger lastIndex;
@property (nonatomic, assign) NSUInteger callCount;
@end

@implementation _DEFilterPillBarTestDelegate

- (void)filterPillBar:(DEFilterPillBar *)pillBar filterSelected:(NSString *)title atIndex:(NSUInteger)index
{
  self.lastPillBar = pillBar;
  self.lastTitle = title;
  self.lastIndex = index;
  self.callCount++;
}

@end

#pragma mark - Test Class

@interface DEFilterPillBarTests : XCTestCase
@end

@implementation DEFilterPillBarTests {
  DEFilterPillBar *_pillBar;
  _DEFilterPillBarTestDelegate *_testDelegate;
  NSArray<NSString *> *_titles;
}

- (void)setUp
{
  [super setUp];
  _titles = @[ @"All", @"Filters", @"Effects" ];
  _pillBar = [[DEFilterPillBar alloc] initWithTitles:_titles];
  _testDelegate = [_DEFilterPillBarTestDelegate new];
  _pillBar.delegate = _testDelegate;
}

- (void)tearDown
{
  _pillBar = nil;
  _testDelegate = nil;
  _titles = nil;
  [super tearDown];
}

#pragma mark - Initialization

- (void)testInitWithTitles_DefaultsToFirstItem
{
  XCTAssertEqual(_pillBar.selectedIndex, 0u, @"Initial selectedIndex should be 0");
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"All", @"Initial selectedTitle should be the first title");
}

- (void)testInitWithTitles_SingleTitle_SelectedTitleMatchesSingleTitle
{
  DEFilterPillBar *bar = [[DEFilterPillBar alloc] initWithTitles:@[ @"Only" ]];
  XCTAssertEqualObjects(bar.selectedTitle, @"Only", @"Single title should be selected");
  XCTAssertEqual(bar.selectedIndex, 0u, @"Index should be 0 for single title");
}

#pragma mark - selectedTitle

- (void)testSelectedTitle_ReturnsCorrectTitleForEachIndex
{
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"All", @"selectedTitle at index 0 should be 'All'");

  _pillBar.selectedIndex = 1;
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"Filters", @"selectedTitle at index 1 should be 'Filters'");

  _pillBar.selectedIndex = 2;
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"Effects", @"selectedTitle at index 2 should be 'Effects'");
}

#pragma mark - setSelectedIndex

- (void)testSetSelectedIndex_SameValue_SkipsLayout
{
  // Use a partial mock to verify setNeedsLayout is NOT called when setting the same value
  id partialMock = OCMPartialMock(_pillBar);
  OCMReject([partialMock setNeedsLayout]);

  // Set to 0 (same as default) — DSetterReturnIfSameValue should short-circuit
  _pillBar.selectedIndex = 0;

  // If we reach here without OCMock raising, setNeedsLayout was not called
  XCTAssertEqual(_pillBar.selectedIndex, 0u, @"selectedIndex should remain 0 when set to same value");
  [partialMock stopMocking];
}

- (void)testSetSelectedIndex_DifferentValue_UpdatesSelectedTitle
{
  _pillBar.selectedIndex = 1;
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"Filters", @"selectedTitle should update when index changes");

  _pillBar.selectedIndex = 2;
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"Effects", @"selectedTitle should update again when index changes");
}

#pragma mark - Button Click Behavior

- (void)testPillButtonClicked_WithValidButton_UpdatesSelectionState
{
  NSMutableArray<DEPillButton *> *buttons = [_pillBar valueForKey:@"_buttons"];
  XCTAssertEqual(buttons.count, 3u, @"Should have 3 buttons");

  // Simulate clicking the second button
  DEPillButton *secondButton = buttons[1];
  [secondButton sendActionsForControlEvent:DEControlEventMouseUpInside];

  XCTAssertEqual(_pillBar.selectedIndex, 1u, @"selectedIndex should update to clicked button's index");
  XCTAssertEqualObjects(_pillBar.selectedTitle, @"Filters", @"selectedTitle should match clicked button's title");
}

- (void)testPillButtonClicked_NotifiesDelegate
{
  NSMutableArray<DEPillButton *> *buttons = [_pillBar valueForKey:@"_buttons"];
  DEPillButton *secondButton = buttons[1];
  [secondButton sendActionsForControlEvent:DEControlEventMouseUpInside];

  XCTAssertEqual(_testDelegate.callCount, 1u, @"Delegate should be called once");
  XCTAssertEqual(_testDelegate.lastPillBar, _pillBar, @"Delegate should receive the pill bar");
  XCTAssertEqualObjects(_testDelegate.lastTitle, @"Filters", @"Delegate should receive the selected title");
  XCTAssertEqual(_testDelegate.lastIndex, 1u, @"Delegate should receive the selected index");
}

- (void)testPillButtonClicked_DeselectsPreviousAndSelectsNew
{
  NSMutableArray<DEPillButton *> *buttons = [_pillBar valueForKey:@"_buttons"];

  // First trigger layout to mark button 0 as selected (as layout does)
  [_pillBar layout];
  XCTAssertTrue(buttons[0].selected, @"Button 0 should be selected after layout");

  // Click button 2
  [buttons[2] sendActionsForControlEvent:DEControlEventMouseUpInside];

  XCTAssertFalse(buttons[0].selected, @"Previous button should be deselected after clicking another");
  XCTAssertTrue(buttons[2].selected, @"Clicked button should be selected");
}

- (void)testPillButtonClicked_WithNonPillButtonSender_DoesNotChangeState
{
  NSUInteger originalIndex = _pillBar.selectedIndex;

// Call _pillButtonClicked: with a non-DEPillButton sender via performSelector
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
  SEL selector = NSSelectorFromString(@"_pillButtonClicked:");
  [_pillBar performSelector:selector withObject:@"not a button"];
#pragma clang diagnostic pop

  XCTAssertEqual(_pillBar.selectedIndex, originalIndex, @"selectedIndex should not change for non-DEPillButton sender");
  XCTAssertEqual(_testDelegate.callCount, 0u, @"Delegate should not be called for non-DEPillButton sender");
}

- (void)testPillButtonClicked_WithNilSender_DoesNotChangeState
{
  NSUInteger originalIndex = _pillBar.selectedIndex;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
  SEL selector = NSSelectorFromString(@"_pillButtonClicked:");
  [_pillBar performSelector:selector withObject:nil];
#pragma clang diagnostic pop

  XCTAssertEqual(_pillBar.selectedIndex, originalIndex, @"selectedIndex should not change for nil sender");
  XCTAssertEqual(_testDelegate.callCount, 0u, @"Delegate should not be called for nil sender");
}

- (void)testPillButtonClicked_MultipleClicks_TracksCorrectly
{
  NSMutableArray<DEPillButton *> *buttons = [_pillBar valueForKey:@"_buttons"];

  // Click button 1, then button 2, then button 0
  [buttons[1] sendActionsForControlEvent:DEControlEventMouseUpInside];
  XCTAssertEqual(_pillBar.selectedIndex, 1u, @"Should select index 1");

  [buttons[2] sendActionsForControlEvent:DEControlEventMouseUpInside];
  XCTAssertEqual(_pillBar.selectedIndex, 2u, @"Should select index 2");

  [buttons[0] sendActionsForControlEvent:DEControlEventMouseUpInside];
  XCTAssertEqual(_pillBar.selectedIndex, 0u, @"Should select index 0");

  XCTAssertEqual(_testDelegate.callCount, 3u, @"Delegate should be called 3 times");
}

#pragma mark - Layout

- (void)testLayout_SelectsButtonAtCurrentIndex
{
  NSMutableArray<DEPillButton *> *buttons = [_pillBar valueForKey:@"_buttons"];

  _pillBar.selectedIndex = 1;
  [_pillBar layout];

  XCTAssertTrue(buttons[1].selected, @"Button at selectedIndex should be selected after layout");
}

- (void)testLayout_AfterIndexChange_SelectsNewButton
{
  NSMutableArray<DEPillButton *> *buttons = [_pillBar valueForKey:@"_buttons"];

  [_pillBar layout];
  XCTAssertTrue(buttons[0].selected, @"Button 0 should be selected initially after layout");

  _pillBar.selectedIndex = 2;
  [_pillBar layout];
  XCTAssertTrue(buttons[2].selected, @"Button 2 should be selected after index change and layout");
}

@end
