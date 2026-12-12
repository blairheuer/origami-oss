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

#import <EditorUtils/DEConnectionDraggingTarget.h>
#import <EditorUtils/DEEditorDefines.h>
#import <Model/NSNumber+DEIdentifier.h>

#pragma mark - Test Class

@interface DEConnectionDraggingTargetTests : XCTestCase
@end

@implementation DEConnectionDraggingTargetTests

#pragma mark - Factory Method

- (void)testTargetWithResponder_CopiesPorts
{
  // Arrange
  NSMutableArray<NSNumber *> *mutablePorts = [@[ @(100) ] mutableCopy];

  // Act
  DEConnectionDraggingTarget *target = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                 ports:mutablePorts
                                                                                 patch:1
                                                                             component:0];
  [mutablePorts addObject:@(200)];

  // Assert
  XCTAssertEqual(target.ports.count,
                 (NSUInteger)1,
                 @"Ports should be copied, not retained — mutation of original should not affect target");
}

#pragma mark - NSCopying

- (void)testCopyWithZone_ReturnsSameInstance
{
  // Arrange
  DEConnectionDraggingTarget *target = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderLayers
                                                                                 ports:@[ @(10) ]
                                                                                 patch:5
                                                                             component:3];

  // Act
  DEConnectionDraggingTarget *copy = [target copy];

  // Assert
  XCTAssertTrue(target == copy, @"copyWithZone: should return the same instance (immutable value semantics)");
}

#pragma mark - isEqual

- (void)testIsEqual_WhenEqualValues_ReturnsYES
{
  // Arrange
  NSArray<NSNumber *> *ports = @[ @(100), @(200) ];
  DEConnectionDraggingTarget *target1 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderPatchEditor
                                                                                  ports:ports
                                                                                  patch:42
                                                                              component:7];
  DEConnectionDraggingTarget *target2 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderPatchEditor
                                                                                  ports:@[ @(100), @(200) ]
                                                                                  patch:42
                                                                              component:7];

  // Act & Assert
  XCTAssertTrue([target1 isEqual:target2], @"Two targets with identical values should be equal");
}

- (void)testIsEqual_WhenDifferentClass_ReturnsNO
{
  // Arrange
  DEConnectionDraggingTarget *target = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                 ports:@[ @(1) ]
                                                                                 patch:10
                                                                             component:0];
  NSString *notATarget = @"not a target";

  // Act & Assert
  XCTAssertFalse([target isEqual:notATarget], @"Should return NO when compared with a different class");
}

#pragma mark - isEqualToConnectionDraggingTarget

- (void)testIsEqualToConnectionDraggingTarget_WhenDifferentResponder_ReturnsNO
{
  // Arrange
  DEConnectionDraggingTarget *target1 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(1) ]
                                                                                  patch:10
                                                                              component:0];
  DEConnectionDraggingTarget *target2 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderPatchEditor
                                                                                  ports:@[ @(1) ]
                                                                                  patch:10
                                                                              component:0];

  // Act & Assert
  XCTAssertFalse([target1 isEqualToConnectionDraggingTarget:target2], @"Should return NO when responders differ");
}

- (void)testIsEqualToConnectionDraggingTarget_WhenDifferentPorts_ReturnsNO
{
  // Arrange
  DEConnectionDraggingTarget *target1 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(1) ]
                                                                                  patch:10
                                                                              component:0];
  DEConnectionDraggingTarget *target2 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(2) ]
                                                                                  patch:10
                                                                              component:0];

  // Act & Assert
  XCTAssertFalse([target1 isEqualToConnectionDraggingTarget:target2], @"Should return NO when ports differ");
}

- (void)testIsEqualToConnectionDraggingTarget_WhenDifferentPatch_ReturnsNO
{
  // Arrange
  DEConnectionDraggingTarget *target1 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(1) ]
                                                                                  patch:10
                                                                              component:0];
  DEConnectionDraggingTarget *target2 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(1) ]
                                                                                  patch:20
                                                                              component:0];

  // Act & Assert
  XCTAssertFalse([target1 isEqualToConnectionDraggingTarget:target2], @"Should return NO when patches differ");
}

- (void)testIsEqualToConnectionDraggingTarget_WhenDifferentComponent_ReturnsNO
{
  // Arrange
  DEConnectionDraggingTarget *target1 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(1) ]
                                                                                  patch:10
                                                                              component:0];
  DEConnectionDraggingTarget *target2 = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                  ports:@[ @(1) ]
                                                                                  patch:10
                                                                              component:5];

  // Act & Assert
  XCTAssertFalse([target1 isEqualToConnectionDraggingTarget:target2], @"Should return NO when components differ");
}

#pragma mark - singleSelectionPort

- (void)testSingleSelectionPort_ReturnsFirstPortIdentifier
{
  // Arrange
  DEConnectionDraggingTarget *target = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                 ports:@[ @(42), @(99) ]
                                                                                 patch:1
                                                                             component:0];

  // Act
  DEIdentifier port = target.singleSelectionPort;

  // Assert
  XCTAssertEqual(port, (DEIdentifier)42, @"singleSelectionPort should return the identifier value of the first port");
}

- (void)testSingleSelectionPort_WhenEmptyPorts_ReturnsZero
{
  // Arrange
  DEConnectionDraggingTarget *target = [DEConnectionDraggingTarget targetWithResponder:DEEditorResponderViewer
                                                                                 ports:@[]
                                                                                 patch:1
                                                                             component:0];

  // Act
  DEIdentifier port = target.singleSelectionPort;

  // Assert
  XCTAssertEqual(
    port, (DEIdentifier)0, @"singleSelectionPort should return 0 when ports array is empty (firstObject is nil)");
}

@end
