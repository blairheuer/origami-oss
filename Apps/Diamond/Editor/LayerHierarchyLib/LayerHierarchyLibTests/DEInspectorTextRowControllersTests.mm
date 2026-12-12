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

#import <Inspector/DEInspectorFlexiblePlaceholder.h>
#import <Inspector/DEInspectorLabel.h>
#import <Inspector/DEInspectorRow.h>
#import <Inspector/DEInspectorSlider.h>
#import <Inspector/DEInspectorTextField.h>
#import <LayerHierarchyLib/DEInspectorBindingInfoModel.h>
#import <LayerHierarchyLib/DEInspectorRowControllers.h>
#import <LayerHierarchyLib/DEInspectorTextRowControllers.h>
#import <LayerHierarchyLib/DEInspectorTextRowControllers+Layout.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Utils/DESafeAccess.h>

#pragma mark - DEInspectorTextRowController Tests

@interface DEInspectorTextRowControllerTests : XCTestCase
@end

@implementation DEInspectorTextRowControllerTests {
  DEInspectorTextRowController *_controller;
  DEValueFormatter *_formatter;
}

- (void)setUp
{
  [super setUp];
  _formatter = [DEValueFormatter new];
  _controller = [[DEInspectorTextRowController alloc] initWithValueFormatter:_formatter];
}

- (void)tearDown
{
  _controller = nil;
  _formatter = nil;
  [super tearDown];
}

#pragma mark - Initialization

- (void)testKeyViews_ReturnsSingleTextFieldKeyView
{
  NSArray<NSView *> *keyViews = _controller.keyViews;
  XCTAssertEqual(keyViews.count, 1u, @"keyViews should contain exactly one view");
  XCTAssertEqualObjects(keyViews.firstObject,
                        _controller.textField.viewForKeyViewLoop,
                        @"The key view should be the text field's viewForKeyViewLoop");
}

#pragma mark - onValueChange

- (void)testOnValueChange_SetsTextFieldValue
{
  // Set up a port so typeInfo is available
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  DEValue *value = [DEValue valueWithFloat:42.0];
  [_controller onValueChange:value];

  // The text field should now display the formatted value
  NSString *expected = [DEValueFormatter stringFromValue:value typeInfo:typeInfo includeUnits:NO];
  DEInspectorTextField *textField = _controller.textField;
  XCTAssertEqualObjects(textField.value, expected, @"Text field should display the formatted float value");

  [mockPort stopMocking];
}

#pragma mark - onValuesChange (multiple selection)

- (void)testOnValuesChange_WithMultiplePorts_ShowsEllipsis
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort1 = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort1 typeInfo]).andReturn(typeInfo);
  id mockPort2 = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort2 typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort1, mockPort2 ];

  [_controller onValuesChange:@{@0 : [DEValue valueWithFloat:1.0], @1 : [DEValue valueWithFloat:2.0]}];

  DEInspectorTextField *textField = _controller.textField;
  // Should show ellipsis for multiple selection
  XCTAssertEqualObjects(textField.value, @"\u2026", @"Should show ellipsis for multiple selection");

  [mockPort1 stopMocking];
  [mockPort2 stopMocking];
}

- (void)testOnValuesChange_WithSinglePort_ShowsEmptyString
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  [_controller onValuesChange:@{@0 : [DEValue valueWithFloat:1.0]}];

  DEInspectorTextField *textField = _controller.textField;
  XCTAssertEqualObjects(textField.value, @"", @"Should show empty string when single port has no distinct value set");

  [mockPort stopMocking];
}

#pragma mark - onPortBindingsChange

- (void)testOnPortBindingsChange_WhenNotBound_TextFieldIsEditable
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(NO);
  OCMStub([mockBindingInfo isDelegated]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  DEInspectorTextField *textField = _controller.textField;
  XCTAssertTrue(textField.editable, @"Text field should be editable when not bound and not delegated");

  [mockBindingInfo stopMocking];
}

- (void)testOnPortBindingsChange_WhenBound_TextFieldIsNotEditable
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(YES);
  OCMStub([mockBindingInfo isDelegated]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  DEInspectorTextField *textField = _controller.textField;
  XCTAssertFalse(textField.editable, @"Text field should not be editable when bound");

  [mockBindingInfo stopMocking];
}

- (void)testOnPortBindingsChange_WhenDelegated_TextFieldIsNotEditable
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(NO);
  OCMStub([mockBindingInfo isDelegated]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  DEInspectorTextField *textField = _controller.textField;
  XCTAssertFalse(textField.editable, @"Text field should not be editable when delegated");

  [mockBindingInfo stopMocking];
}

#pragma mark - onPortsChange

- (void)testOnPortsChange_SetsRowValues
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  [_controller onPortsChange];

  DEInspectorRow *row = _controller.row;
  // Base class has no additional fields, so row should have exactly the text field
  XCTAssertEqual(row.values.count, 1u, @"Row should have exactly one value view (the text field)");
  XCTAssertEqualObjects(
    row.values.firstObject, _controller.textField, @"The row value should be the controller's text field");

  [mockPort stopMocking];
}

#pragma mark - controlTextDidEndEditing

- (void)testControlTextDidEndEditing_ReformatsFloatValue
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  // First set a value
  DEValue *value = [DEValue valueWithFloat:3.14];
  [_controller onValueChange:value];

  // Simulate end editing
  NSNotification *notification = [NSNotification notificationWithName:NSControlTextDidEndEditingNotification
                                                               object:nil];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  [_controller controlTextDidEndEditing:notification];
#pragma clang diagnostic pop

  // The text field should display the reformatted value
  DEInspectorTextField *textField = _controller.textField;
  NSString *expected = [DEValueFormatter stringFromValue:value typeInfo:typeInfo includeUnits:NO];
  XCTAssertEqualObjects(
    textField.value, expected, @"Text field should display the reformatted float value after end editing");

  [mockPort stopMocking];
}

@end

#pragma mark - DEInspectorFloatSliderRowController Tests

@interface DEInspectorFloatSliderRowControllerTests : XCTestCase
@end

@implementation DEInspectorFloatSliderRowControllerTests {
  DEInspectorFloatSliderRowController *_controller;
  DEValueFormatter *_formatter;
}

- (void)setUp
{
  [super setUp];
  _formatter = [DEValueFormatter new];
  _controller = [[DEInspectorFloatSliderRowController alloc] initWithValueFormatter:_formatter];
}

- (void)tearDown
{
  _controller = nil;
  _formatter = nil;
  [super tearDown];
}

- (void)testOnPortsChange_IncludesSliderInRowValues
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  [_controller onPortsChange];

  DEInspectorRow *row = _controller.row;
  // Should have text field + slider = 2 values
  XCTAssertEqual(row.values.count, 2u, @"Row should have text field and slider");

  [mockPort stopMocking];
}

- (void)testOnValueChange_UpdatesSliderValue
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  // Trigger onPortsChange to create the slider
  [_controller onPortsChange];

  DEValue *value = [DEValue valueWithFloat:0.5];
  [_controller onValueChange:value];

  // Verify the slider exists in the row values
  DEInspectorRow *row = _controller.row;
  BOOL hasSlider = NO;
  for (NSView *view in row.values) {
    if ([view isKindOfClass:[DEInspectorSlider class]]) {
      DEInspectorSlider *slider = DESafeCastToClass(view, DEInspectorSlider);
      XCTAssertEqualWithAccuracy(slider.floatValue, 0.5, 0.01, @"Slider should reflect the value");
      hasSlider = YES;
    }
  }
  XCTAssertTrue(hasSlider, @"Row should contain a slider");

  [mockPort stopMocking];
}

- (void)testOnPortBindingsChange_WhenBound_DisablesSlider
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  // Trigger onPortsChange to create the slider
  [_controller onPortsChange];

  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(YES);
  OCMStub([mockBindingInfo isDelegated]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  DEInspectorRow *row = _controller.row;
  BOOL foundSlider = NO;
  for (NSView *view in row.values) {
    if ([view isKindOfClass:[DEInspectorSlider class]]) {
      DEInspectorSlider *slider = DESafeCastToClass(view, DEInspectorSlider);
      XCTAssertFalse(slider.enabled, @"Slider should be disabled when bound");
      foundSlider = YES;
    }
  }
  XCTAssertTrue(foundSlider, @"Should have found a slider in row values");

  [mockPort stopMocking];
  [mockBindingInfo stopMocking];
}

@end

#pragma mark - DEInspectorFloatLabelRowController Tests

@interface DEInspectorFloatLabelRowControllerTests : XCTestCase
@end

@implementation DEInspectorFloatLabelRowControllerTests {
  DEInspectorFloatLabelRowController *_controller;
  DEValueFormatter *_formatter;
}

- (void)setUp
{
  [super setUp];
  _formatter = [DEValueFormatter new];
  _controller = [[DEInspectorFloatLabelRowController alloc] initWithValueFormatter:_formatter];
}

- (void)tearDown
{
  _controller = nil;
  _formatter = nil;
  [super tearDown];
}

- (void)testOnPortsChange_IncludesLabelInRowValues
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  [_controller onPortsChange];

  DEInspectorRow *row = _controller.row;
  // Should have text field + label = 2 values
  XCTAssertEqual(row.values.count, 2u, @"Row should have text field and label");

  BOOL hasLabel = NO;
  for (NSView *view in row.values) {
    if ([view isKindOfClass:[DEInspectorLabel class]]) {
      hasLabel = YES;
    }
  }
  XCTAssertTrue(hasLabel, @"Row should contain a label");

  [mockPort stopMocking];
}

@end

#pragma mark - DEInspectorNumberRowController Tests

@interface DEInspectorNumberRowControllerTests : XCTestCase
@end

@implementation DEInspectorNumberRowControllerTests {
  DEInspectorNumberRowController *_controller;
  DEValueFormatter *_formatter;
}

- (void)setUp
{
  [super setUp];
  _formatter = [DEValueFormatter new];
  _controller = [[DEInspectorNumberRowController alloc] initWithValueFormatter:_formatter];
}

- (void)tearDown
{
  _controller = nil;
  _formatter = nil;
  [super tearDown];
}

- (void)testOnPortsChange_IncludesFlexiblePlaceholderInRowValues
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::INTEGER];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  [_controller onPortsChange];

  DEInspectorRow *row = _controller.row;
  // Should have text field + flexible placeholder = 2 values
  XCTAssertEqual(row.values.count, 2u, @"Row should have text field and flexible placeholder");

  BOOL hasPlaceholder = NO;
  for (NSView *view in row.values) {
    if ([view isKindOfClass:[DEInspectorFlexiblePlaceholder class]]) {
      hasPlaceholder = YES;
    }
  }
  XCTAssertTrue(hasPlaceholder, @"Row should contain a flexible placeholder");

  [mockPort stopMocking];
}

- (void)testOnValueChange_WithIntegerType_DisplaysFormattedValue
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::INTEGER];
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort typeInfo]).andReturn(typeInfo);
  _controller.ports = @[ mockPort ];

  DEValue *value = [DEValue valueWithInteger:99];
  [_controller onValueChange:value];

  NSString *expected = [DEValueFormatter stringFromValue:value typeInfo:typeInfo includeUnits:NO];
  DEInspectorTextField *textField = _controller.textField;
  XCTAssertEqualObjects(textField.value, expected, @"Text field should display the formatted integer value");

  [mockPort stopMocking];
}

@end
