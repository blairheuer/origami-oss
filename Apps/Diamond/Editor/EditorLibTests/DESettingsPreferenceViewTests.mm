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

#import <objc/runtime.h>

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <DYDesktop/DYCheckboxButton.h>
#import <DYDesktop/DYRadioButton.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEEditablePreference.h>
#import <EditorLib/DEPreferenceCategory.h>
#import <EditorLib/DESettingsPreferenceView.h>

#pragma mark - Test Helpers

static DEEditablePreference *
_createCheckboxPreference(NSString *name, NSString *about, BOOL value, DESetPreferenceValueBlock block)
{
  return [DEEditablePreference newWithName:name
                                     about:about
                                     value:@(value)
                              displayStyle:DEPreferenceDisplayStyleCheckbox
                                   options:nil
                         titleOptionsBlock:nil
                        setPreferenceBlock:block];
}

static DEEditablePreference *
_createRadioPreference(NSString *name, NSNumber *value, NSArray<NSNumber *> *options, DESetPreferenceValueBlock block)
{
  return [DEEditablePreference newWithName:name
                                     about:@""
                                     value:value
                              displayStyle:DEPreferenceDisplayStyleRadio
                                   options:options
                         titleOptionsBlock:^NSString *(id option) {
                           return [NSString stringWithFormat:@"Option %@", option];
                         }
                        setPreferenceBlock:block];
}

static DEEditablePreference *_createHiddenPreference(NSString *name, DESetPreferenceValueBlock block)
{
  return [DEEditablePreference newWithName:name
                                     about:@""
                                     value:@YES
                              displayStyle:DEPreferenceDisplayStyleNone
                                   options:nil
                         titleOptionsBlock:nil
                        setPreferenceBlock:block];
}

#pragma mark - Test Class

@interface DESettingsPreferenceViewTests : XCTestCase
@end

@implementation DESettingsPreferenceViewTests

#pragma mark - View Setup with Checkbox Preferences

- (void)testSetupViews_WithCheckboxPreference_CreatesCheckboxControl
{
  DEEditablePreference *pref = _createCheckboxPreference(@"Enable Feature",
                                                         @"",
                                                         YES,
                                                         ^(id value) {
                                                         });

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Display" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Should create a checkbox control for checkbox-style preference");
}

#pragma mark - Checkbox Toggle Behavior

- (void)testToggleCheckbox_WhenTurnedOn_CallsSetPreferenceBlockWithTrue
{
  __block id receivedValue = nil;
  DEEditablePreference *pref = _createCheckboxPreference(@"Enable Feature", @"", NO, ^(id value) {
    receivedValue = value;
  });

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Display" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  // Find the checkbox by traversing subviews
  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Should find a checkbox in the view hierarchy");

  // Simulate toggling on
  checkbox.state = NSControlStateValueOn;
  [checkbox sendAction:checkbox.action to:checkbox.target];

  XCTAssertEqualObjects(receivedValue, @YES, @"Toggling checkbox ON should set preference to YES");
}

- (void)testToggleCheckbox_WhenTurnedOff_CallsSetPreferenceBlockWithFalse
{
  __block id receivedValue = nil;
  DEEditablePreference *pref = _createCheckboxPreference(@"Enable Feature", @"", YES, ^(id value) {
    receivedValue = value;
  });

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Display" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Should find a checkbox in the view hierarchy");

  // Simulate toggling off
  checkbox.state = NSControlStateValueOff;
  [checkbox sendAction:checkbox.action to:checkbox.target];

  XCTAssertEqualObjects(receivedValue, @NO, @"Toggling checkbox OFF should set preference to NO");
}

#pragma mark - Radio Button Toggle Behavior

- (void)testToggleRadioButton_WhenSelected_CallsSetPreferenceBlockWithTag
{
  __block id receivedValue = nil;
  NSArray<NSNumber *> *options = @[ @0, @1, @2 ];
  DEEditablePreference *pref = _createRadioPreference(@"Mode", @0, options, ^(id value) {
    receivedValue = value;
  });

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Mode" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  // Find a radio button with tag 2
  DYRadioButton *radio = [self _findRadioButtonWithTag:2 inView:view];
  XCTAssertNotNil(radio, @"Should find radio button with tag 2");

  // Simulate selecting that radio button
  [radio sendAction:radio.action to:radio.target];

  XCTAssertEqualObjects(receivedValue, @(2), @"Selecting radio button should set preference to its tag value");
}

#pragma mark - Update Preference

- (void)testToggleCheckbox_CallsSetPreferenceBlock
{
  // Test that a preference with a no-op block doesn't crash when toggled
  __block BOOL blockCalled = NO;
  DEEditablePreference *pref = [DEEditablePreference newWithName:@"NoOp"
                                                           about:@""
                                                           value:@YES
                                                    displayStyle:DEPreferenceDisplayStyleCheckbox
                                                         options:nil
                                               titleOptionsBlock:nil
                                              setPreferenceBlock:^(id __unused value) {
                                                blockCalled = YES;
                                              }];

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Test" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Should find checkbox for preference");

  // Toggle the checkbox
  checkbox.state = NSControlStateValueOff;
  [checkbox sendAction:checkbox.action to:checkbox.target];

  XCTAssertTrue(blockCalled, @"Set preference block should be called when checkbox is toggled");
}

#pragma mark - Display Style None (Hidden)

- (void)testSetupViews_WithDisplayStyleNone_DoesNotCreateControl
{
  __block BOOL blockCalled = NO;
  DEEditablePreference *hiddenPref = _createHiddenPreference(@"Hidden", ^(id value) {
    blockCalled = YES;
  });

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Section" : @[ hiddenPref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  // No checkbox or radio button should exist for a hidden preference
  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  DYRadioButton *radio = [self _findRadioButtonWithTag:0 inView:view];
  XCTAssertNil(checkbox, @"Hidden preference should not create a checkbox");
  XCTAssertNil(radio, @"Hidden preference should not create a radio button");
  XCTAssertFalse(blockCalled, @"Hidden preference block should never be called during setup");
}

#pragma mark - About Description

- (void)testSetupViews_WithAboutDescription_DoesNotCrash
{
  DEEditablePreference *prefWithAbout = _createCheckboxPreference(@"Feature",
                                                                  @"This is a description of the feature",
                                                                  NO,
                                                                  ^(id value) {
                                                                  });

  DEPreferenceCategory *category =
    [DEPreferenceCategory newWithPreferencesBySection:@{@"Display" : @[ prefWithAbout ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  // Verify the view was created and a checkbox is still findable alongside the about text
  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Checkbox should be created even when about text is present");
}

#pragma mark - Multiple Sections

- (void)testSetupViews_WithMultipleSections_CreatesAllSections
{
  DEEditablePreference *pref1 = _createCheckboxPreference(@"Feature A",
                                                          @"",
                                                          YES,
                                                          ^(id value) {
                                                          });
  DEEditablePreference *pref2 = _createCheckboxPreference(@"Feature B",
                                                          @"",
                                                          NO,
                                                          ^(id value) {
                                                          });

  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{
    @"Section A" : @[ pref1 ],
    @"Section B" : @[ pref2 ],
  }];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  // Find all checkboxes - should be two (one per section)
  NSArray<DYCheckboxButton *> *checkboxes = [self _findAllCheckboxesInView:view];
  XCTAssertEqual(checkboxes.count, 2u, @"Should create a checkbox for each checkbox preference across sections");
}

#pragma mark - Message Display

- (void)testSetupViews_WithMessage_DoesNotCrashAndCreatesControls
{
  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{
    @"Test" : @[ _createCheckboxPreference(@"Pref",
                                           @"",
                                           YES,
                                           ^(id value) {
                                           }) ],
  }];
  DESettingsPreferenceView *view =
    [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:@"Important experimental notice"];

  // Verify that even with a message, the preference controls are still created
  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Checkbox should still be created when a message is present");
}

#pragma mark - Checkbox Initial State

- (void)testCheckboxInitialState_WhenValueTrue_CheckboxIsOn
{
  DEEditablePreference *pref = _createCheckboxPreference(@"Enabled",
                                                         @"",
                                                         YES,
                                                         ^(id value) {
                                                         });
  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Section" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Should find checkbox");
  XCTAssertEqual(checkbox.state, NSControlStateValueOn, @"Checkbox should be ON when preference value is YES");
}

- (void)testCheckboxInitialState_WhenValueFalse_CheckboxIsOff
{
  DEEditablePreference *pref = _createCheckboxPreference(@"Disabled",
                                                         @"",
                                                         NO,
                                                         ^(id value) {
                                                         });
  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Section" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  DYCheckboxButton *checkbox = [self _findCheckboxInView:view];
  XCTAssertNotNil(checkbox, @"Should find checkbox");
  XCTAssertEqual(checkbox.state, NSControlStateValueOff, @"Checkbox should be OFF when preference value is NO");
}

#pragma mark - Radio Button Initial State

- (void)testRadioButtonInitialState_SelectedOptionIsOn
{
  NSArray<NSNumber *> *options = @[ @0, @1, @2 ];
  DEEditablePreference *pref = _createRadioPreference(@"Mode",
                                                      @1,
                                                      options,
                                                      ^(id value) {
                                                      });
  DEPreferenceCategory *category = [DEPreferenceCategory newWithPreferencesBySection:@{@"Section" : @[ pref ]}];
  DESettingsPreferenceView *view = [[DESettingsPreferenceView alloc] initWithEditablePreferences:category message:nil];

  DYRadioButton *selectedRadio = [self _findRadioButtonWithTag:1 inView:view];
  DYRadioButton *unselectedRadio = [self _findRadioButtonWithTag:0 inView:view];

  XCTAssertNotNil(selectedRadio, @"Should find radio button for selected option");
  XCTAssertEqual(selectedRadio.state, NSControlStateValueOn, @"Selected radio button should be ON");
  XCTAssertNotNil(unselectedRadio, @"Should find radio button for unselected option");
  XCTAssertEqual(unselectedRadio.state, NSControlStateValueOff, @"Unselected radio button should be OFF");
}

#pragma mark - Helpers

- (nullable DYCheckboxButton *)_findCheckboxInView:(NSView *)view
{
  for (NSView *subview in view.subviews) {
    if ([subview isKindOfClass:[DYCheckboxButton class]]) {
      return (DYCheckboxButton *)subview; // NOLINT(facebook-objc-unsafe-type-casts)
    }
    DYCheckboxButton *found = [self _findCheckboxInView:subview];
    if (found) {
      return found;
    }
  }
  return nil;
}

- (NSArray<DYCheckboxButton *> *)_findAllCheckboxesInView:(NSView *)view
{
  NSMutableArray<DYCheckboxButton *> *results = [NSMutableArray new];
  [self _collectCheckboxesInView:view results:results];
  return results;
}

- (void)_collectCheckboxesInView:(NSView *)view results:(NSMutableArray<DYCheckboxButton *> *)results
{
  for (NSView *subview in view.subviews) {
    if ([subview isKindOfClass:[DYCheckboxButton class]]) {
      [results addObject:(DYCheckboxButton *)subview]; // NOLINT(facebook-objc-unsafe-type-casts)
    }
    [self _collectCheckboxesInView:subview results:results];
  }
}

- (nullable DYRadioButton *)_findRadioButtonWithTag:(NSInteger)tag inView:(NSView *)view
{
  for (NSView *subview in view.subviews) {
    if ([subview isKindOfClass:[DYRadioButton class]] && subview.tag == tag) {
      return (DYRadioButton *)subview; // NOLINT(facebook-objc-unsafe-type-casts)
    }
    DYRadioButton *found = [self _findRadioButtonWithTag:tag inView:subview];
    if (found) {
      return found;
    }
  }
  return nil;
}

@end
