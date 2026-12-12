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

#import <EditorLib/DEConnectionsOverlaySurface.h>
#import <EditorLib/DEDraggingConnectionOverlay.h>
#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorUtils/DEConnectionDraggingTarget.h>
#import <EditorUtils/DEEditorDefines.h>
#import <Model/DETypeInfo.h>

@interface DEEditorConnectionManagerTests : XCTestCase
@end

@implementation DEEditorConnectionManagerTests {
  DEEditorConnectionManager *_manager;
  id _mockPVM;
  id _mockOverlay;
  id _mockSrc;
  id _mockTgt;
  id _mockDrag;
}

- (void)setUp
{
  [super setUp];
  _mockPVM = OCMClassMock([DEPortValuesManager class]);
  _manager = [[DEEditorConnectionManager alloc] initWithPortValuesManager:_mockPVM];
  _mockOverlay = OCMClassMock([DEConnectionsOverlaySurface class]);
  _manager.overlayConnectionsSurface = _mockOverlay;
  _mockSrc = OCMProtocolMock(@protocol(DEEditorConnectionSource));
  _mockTgt = OCMProtocolMock(@protocol(DEEditorConnectionTarget));
  _mockDrag = OCMClassMock([DEDraggingConnectionOverlay class]);
}

- (void)tearDown
{
  [_mockPVM stopMocking];
  [_mockOverlay stopMocking];
  [_mockSrc stopMocking];
  [_mockTgt stopMocking];
  [_mockDrag stopMocking];
  _manager = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (void)_startDrag
{
  OCMStub([_mockSrc connectionManagerCanBegin:_manager]).andReturn(YES);
  OCMStub([_mockOverlay convertWindowPointToOverlay:CGPointMake(100, 200)]).andReturn(CGPointMake(50, 100));
  OCMStub([_mockOverlay currentMousePositionInOverlay]).andReturn(CGPointMake(50, 100));
  OCMStub([_mockOverlay beginDraggingConnectionWithPoint:CGPointMake(50, 100)
                                               lineWidth:2
                                                   color:[NSColor redColor]
                                              validColor:[NSColor greenColor]])
    .andReturn(_mockDrag);
  [_manager beginConnectionDraggingFromSource:_mockSrc
                                  windowPoint:CGPointMake(100, 200)
                                  normalColor:[NSColor redColor]
                             validTargetColor:[NSColor greenColor]
                                   originType:nil];
}

#pragma mark - Initialization

- (void)testInitialState_HasCorrectDefaults
{
  // Verify the manager starts in a clean non-dragging state
  XCTAssertFalse(_manager.isDraggingConnection, @"Should not be dragging initially");
  XCTAssertNil(_manager.currentConnectionDraggingTarget, @"No drag target initially");
  XCTAssertNil(_manager.currentConnectionDraggingOriginType, @"No origin type initially");
}

#pragma mark - Begin Dragging

- (void)testBeginDragging_WhenSourceRefuses_DoesNotStart
{
  OCMStub([_mockSrc connectionManagerCanBegin:_manager]).andReturn(NO);
  [_manager beginConnectionDraggingFromSource:_mockSrc
                                  windowPoint:CGPointZero
                                  normalColor:[NSColor redColor]
                             validTargetColor:[NSColor greenColor]
                                   originType:nil];
  XCTAssertFalse(_manager.isDraggingConnection, @"Should not drag when source refuses");
}

- (void)testBeginDragging_WhenSourceAllows_StartsDrag
{
  [self _startDrag];
  XCTAssertTrue(_manager.isDraggingConnection, @"Should be dragging after begin");
}

- (void)testBeginDragging_DismissesExistingDrag
{
  [self _startDrag];
  // Add stubs for the second drag's different parameters
  OCMStub([_mockOverlay convertWindowPointToOverlay:CGPointMake(200, 300)]).andReturn(CGPointMake(100, 150));
  OCMStub([_mockOverlay beginDraggingConnectionWithPoint:CGPointMake(100, 150)
                                               lineWidth:2
                                                   color:[NSColor blueColor]
                                              validColor:[NSColor yellowColor]])
    .andReturn(_mockDrag);
  [_manager beginConnectionDraggingFromSource:_mockSrc
                                  windowPoint:CGPointMake(200, 300)
                                  normalColor:[NSColor blueColor]
                             validTargetColor:[NSColor yellowColor]
                                   originType:nil];
  OCMVerify([_mockDrag dismissOverlayItem]);
}

#pragma mark - Update Start Point

- (void)testUpdateStartPoint_ConvertsWindowPointAndUpdatesOverlay
{
  [self _startDrag];
  // The overlay surface converts window coordinates to overlay-local coordinates.
  // Verify the manager passes the converted point (not the raw window point) to the drag overlay.
  OCMStub([_mockOverlay convertWindowPointToOverlay:CGPointMake(300, 400)]).andReturn(CGPointMake(150, 200));
  [_manager updateConnectionStartPointWithWindowPoint:CGPointMake(300, 400)];
  // The drag overlay should receive the overlay-local point, not the window point
  OCMVerify([_mockDrag updateWithStartPoint:CGPointMake(150, 200)]);
}

#pragma mark - Cancel Dragging

- (void)testCancelDragging_DismissesAndCleansUp
{
  [self _startDrag];
  [_manager cancelConnectionDragging];
  OCMVerify([_mockDrag dismissOverlayItem]);
  XCTAssertFalse(_manager.isDraggingConnection, @"Not dragging after cancel");
  XCTAssertNil(_manager.currentConnectionDraggingTarget, @"Target nil after cancel");
  XCTAssertNil(_manager.currentConnectionDraggingOriginType, @"Origin nil after cancel");
}

#pragma mark - Finish Dragging

- (void)testFinishDragging_NoTarget_ReturnsFalse
{
  [self _startDrag];
  OCMStub([_mockOverlay currentMousePositionInOverlay]).andReturn(CGPointMake(50, 100));
  BOOL result = [_manager finishConnectionDragging];
  XCTAssertFalse(result, @"Should return NO with no target and no shift");
}

#pragma mark - Resolve Drop

- (void)testResolveDrop_WithTarget_NotifiesSource
{
  [self _startDrag];
  DEConnectionDraggingTarget *dt = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderPatchEditor
                                                                             ports:@[ @1 ]
                                                                             patch:100
                                                                         component:NSNotFound];
  OCMStub([_mockOverlay currentMousePositionInOverlay]).andReturn(CGPointMake(50, 100));
  [_manager resolveConnectionDropWithTarget:dt];
  OCMVerify([_mockSrc connectionManager:_manager didResolveConnectionDropWithTarget:dt]);
}

- (void)testResolveDrop_WithNil_DoesNotNotifySource
{
  [self _startDrag];
  OCMStub([_mockOverlay currentMousePositionInOverlay]).andReturn(CGPointMake(50, 100));
  OCMReject([_mockSrc connectionManager:_manager didResolveConnectionDropWithTarget:OCMOCK_ANY]);
  [_manager resolveConnectionDropWithTarget:nil];
}

@end
