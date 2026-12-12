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

#import <Inspector/DEInspectorPopupButton.h>
#import <Inspector/DEInspectorRow.h>
#import <LayerHierarchyLib/DEInspectorBindingInfoModel.h>
#import <LayerHierarchyLib/DEInspectorPositionTypeRowController.h>
#import <LayerHierarchyLib/DEInspectorRowControllers.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>

#pragma mark - DEInspectorPositionTypeRowController Tests

@interface DEInspectorPositionTypeRowControllerTests : XCTestCase
@end

@implementation DEInspectorPositionTypeRowControllerTests {
  DEInspectorPositionTypeRowController *_controller;
  DEInspectorPopupButton *_popup;
}

- (void)setUp
{
  [super setUp];
  id allocated = [DEInspectorPositionTypeRowController alloc];
  _controller = [allocated init];
  DEInspectorRow *row = DESafeCastToClass(_controller.row, DEInspectorRow);
  _popup = DESafeCastToClass(row.values.firstObject, DEInspectorPopupButton);
}

- (void)tearDown
{
  _controller = nil;
  _popup = nil;
  [super tearDown];
}

#pragma mark - keyViews

- (void)testKeyViews_ReturnsPopupViewForKeyViewLoop
{
  NSArray<NSView *> *keyViews = _controller.keyViews;
  XCTAssertEqual(keyViews.count, 1u, @"keyViews should contain exactly one view");
  XCTAssertEqualObjects(
    keyViews.firstObject, _popup.viewForKeyViewLoop, @"Key view should be the popup's viewForKeyViewLoop");
}

#pragma mark - onValueChange

- (void)testOnValueChange_WithIndex1_SelectsSecondItem
{
  id mockEditorData = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData enumOptions]).andReturn((@[ @"Absolute", @"Relative", @"Fixed" ]));
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort editorData]).andReturn(mockEditorData);
  _controller.ports = @[ mockPort ];
  [_controller onPortsChange];

  [_controller onValueChange:[DEValue valueWithInteger:1]];

  XCTAssertEqual(_popup.selectedIndex, 1, @"Popup should select index 1");

  [mockPort stopMocking];
  [mockEditorData stopMocking];
}

- (void)testOnValueChange_WithIndex0_SelectsFirstItem
{
  id mockEditorData = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData enumOptions]).andReturn((@[ @"Option A", @"Option B" ]));
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort editorData]).andReturn(mockEditorData);
  _controller.ports = @[ mockPort ];
  [_controller onPortsChange];

  [_controller onValueChange:[DEValue valueWithInteger:0]];

  XCTAssertEqual(_popup.selectedIndex, 0, @"Popup should select index 0");

  [mockPort stopMocking];
  [mockEditorData stopMocking];
}

- (void)testOnValueChange_WithLastIndex_SelectsLastItem
{
  id mockEditorData = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData enumOptions]).andReturn((@[ @"A", @"B", @"C" ]));
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort editorData]).andReturn(mockEditorData);
  _controller.ports = @[ mockPort ];
  [_controller onPortsChange];

  [_controller onValueChange:[DEValue valueWithInteger:2]];

  XCTAssertEqual(_popup.selectedIndex, 2, @"Popup should select the last index");

  [mockPort stopMocking];
  [mockEditorData stopMocking];
}

#pragma mark - onPortBindingsChange

- (void)testOnPortBindingsChange_WhenNotBoundNotDelegated_PopupIsEnabled
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(NO);
  OCMStub([mockBindingInfo isDelegated]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  XCTAssertTrue(_popup.enabled, @"Popup should be enabled when not bound and not delegated");

  [mockBindingInfo stopMocking];
}

- (void)testOnPortBindingsChange_WhenBound_PopupIsDisabled
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(YES);
  OCMStub([mockBindingInfo isDelegated]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  XCTAssertFalse(_popup.enabled, @"Popup should be disabled when bound");

  [mockBindingInfo stopMocking];
}

- (void)testOnPortBindingsChange_WhenDelegated_PopupIsDisabled
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(NO);
  OCMStub([mockBindingInfo isDelegated]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  XCTAssertFalse(_popup.enabled, @"Popup should be disabled when delegated");

  [mockBindingInfo stopMocking];
}

- (void)testOnPortBindingsChange_WhenBoundAndDelegated_PopupIsDisabled
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBound]).andReturn(YES);
  OCMStub([mockBindingInfo isDelegated]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  [_controller onPortBindingsChange];

  XCTAssertFalse(_popup.enabled, @"Popup should be disabled when both bound and delegated");

  [mockBindingInfo stopMocking];
}

#pragma mark - onPortsChange

- (void)testOnPortsChange_PopulatesPopupMenuItems
{
  id mockEditorData = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData enumOptions]).andReturn((@[ @"Absolute", @"Relative", @"Fixed" ]));
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort editorData]).andReturn(mockEditorData);

  _controller.ports = @[ mockPort ];
  [_controller onPortsChange];

  XCTAssertEqual(_popup.menu.numberOfItems, 3, @"Popup should have 3 menu items matching enum options");

  [mockPort stopMocking];
  [mockEditorData stopMocking];
}

- (void)testOnPortsChange_WithDifferentOptions_UpdatesMenuItems
{
  id mockEditorData1 = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData1 enumOptions]).andReturn((@[ @"A", @"B" ]));
  id mockPort1 = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort1 editorData]).andReturn(mockEditorData1);
  _controller.ports = @[ mockPort1 ];
  [_controller onPortsChange];

  XCTAssertEqual(_popup.menu.numberOfItems, 2, @"Should initially have 2 items");

  id mockEditorData2 = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData2 enumOptions]).andReturn((@[ @"X", @"Y", @"Z" ]));
  id mockPort2 = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort2 editorData]).andReturn(mockEditorData2);
  _controller.ports = @[ mockPort2 ];
  [_controller onPortsChange];

  XCTAssertEqual(_popup.menu.numberOfItems, 3, @"Popup should have 3 items after updating with new options");

  [mockPort1 stopMocking];
  [mockPort2 stopMocking];
  [mockEditorData1 stopMocking];
  [mockEditorData2 stopMocking];
}

- (void)testOnPortsChange_WithSameOptions_PreservesSelection
{
  id mockEditorData = OCMClassMock([DEPortEditorData class]);
  OCMStub([mockEditorData enumOptions]).andReturn((@[ @"Absolute", @"Relative" ]));
  id mockPort = OCMClassMock([DEPortModel class]);
  OCMStub([mockPort editorData]).andReturn(mockEditorData);

  _controller.ports = @[ mockPort ];
  [_controller onPortsChange];
  [_controller onValueChange:[DEValue valueWithInteger:1]];

  // Call onPortsChange again with same options
  [_controller onPortsChange];

  XCTAssertEqual(_popup.menu.numberOfItems, 2, @"Item count should be unchanged");
  XCTAssertEqual(_popup.selectedIndex, 1, @"Selection should be preserved when options are identical");

  [mockPort stopMocking];
  [mockEditorData stopMocking];
}

#pragma mark - rowCanPublishComponents

- (void)testRowCanPublishComponents_WhenNotBoundToEntirePort_ReturnsYES
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBoundToEntirePort]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  BOOL result = [_controller rowCanPublishComponents:_controller.row];
  XCTAssertTrue(result, @"Should allow publishing components when not bound to entire port");

  [mockBindingInfo stopMocking];
}

- (void)testRowCanPublishComponents_WhenBoundToEntirePort_ReturnsNO
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBoundToEntirePort]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  BOOL result = [_controller rowCanPublishComponents:_controller.row];
  XCTAssertFalse(result, @"Should not allow publishing components when bound to entire port");

  [mockBindingInfo stopMocking];
}

#pragma mark - rowShouldShowPortPublishButton:forComponent:

- (void)testRowShouldShowPortPublishButton_ForComponent0_ReturnsYES
{
  BOOL result = [_controller rowShouldShowPortPublishButton:_controller.row forComponent:0];
  XCTAssertTrue(result, @"Should show publish button for component 0");
}

- (void)testRowShouldShowPortPublishButton_ForNonZeroComponent_ReturnsNO
{
  BOOL result = [_controller rowShouldShowPortPublishButton:_controller.row forComponent:1];
  XCTAssertFalse(result, @"Should not show publish button for components other than 0");
}

#pragma mark - rowIsPublished:forComponent:

- (void)testRowIsPublished_ForNSNotFound_AlwaysReturnsNO
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBoundToEntirePort]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  BOOL result = [_controller rowIsPublished:_controller.row forComponent:NSNotFound];
  XCTAssertFalse(result, @"Should return NO for NSNotFound component regardless of binding state");

  [mockBindingInfo stopMocking];
}

- (void)testRowIsPublished_ForComponent0_WhenBoundToEntirePort_ReturnsYES
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBoundToEntirePort]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  BOOL result = [_controller rowIsPublished:_controller.row forComponent:0];
  XCTAssertTrue(result, @"Should return YES for component 0 when bound to entire port");

  [mockBindingInfo stopMocking];
}

- (void)testRowIsPublished_ForComponent0_WhenNotBound_ReturnsNO
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBoundToEntirePort]).andReturn(NO);
  _controller.bindingInfo = mockBindingInfo;

  BOOL result = [_controller rowIsPublished:_controller.row forComponent:0];
  XCTAssertFalse(result, @"Should return NO for component 0 when not bound to entire port");

  [mockBindingInfo stopMocking];
}

- (void)testRowIsPublished_ForNonZeroComponent_WhenBound_ReturnsNO
{
  id mockBindingInfo = OCMClassMock([DEInspectorBindingInfoModel class]);
  OCMStub([mockBindingInfo isBoundToEntirePort]).andReturn(YES);
  _controller.bindingInfo = mockBindingInfo;

  BOOL result = [_controller rowIsPublished:_controller.row forComponent:1];
  XCTAssertFalse(result, @"Should return NO for component != 0 even when bound to entire port");

  [mockBindingInfo stopMocking];
}

@end
