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

#import <EditorLib/DEEditorControllerInterface.h>
#import <GraphLib/DEPatchEditorView.h>
#import <GraphLib/DEPatchEditorView+AutoLayout.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEIdentifier.h>

#pragma mark - Private Method Declarations

@interface DEPatchEditorView (AutoLayoutTestExposure)

- (NSNumber *)_biggestCommentInComments:(NSArray<NSNumber *> *)comments;

- (NSNumber *)_smallestCommentInComments:(NSArray<NSNumber *> *)comments;

- (NSSet<DEConnectionModel *> *)
  _leftwardsConnectionsWithReference:(DEIdentifier)currentPatchID
                         connections:(NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *)
                                       connectionsDictionary;

@end

#pragma mark - Test Class

@interface DEPatchEditorViewAutoLayoutTests : XCTestCase
@end

@implementation DEPatchEditorViewAutoLayoutTests {
  id _mockView;
  id _mockEditorInterface;
  id _mockViewInterface;
  id _mockConnectionInterface;
}

- (void)setUp
{
  [super setUp];
  _mockViewInterface = OCMProtocolMock(@protocol(DEPatchEditorViewInterface));
  _mockEditorInterface = OCMProtocolMock(@protocol(DEEditorControllerInterface));
  _mockConnectionInterface = OCMProtocolMock(@protocol(DEPatchEditorConnectionInterface));

  DEPatchEditorView *view = [[DEPatchEditorView alloc] initWithViewInterface:_mockViewInterface
                                                             editorInterface:_mockEditorInterface
                                                         connectionInterface:_mockConnectionInterface
                                                             resourceManager:nil
                                                              valueFormatter:nil
                                                                patchLibrary:nil
                                                           portValuesManager:nil];
  _mockView = OCMPartialMock(view);
}

- (void)tearDown
{
  [_mockView stopMocking];
  [super tearDown];
}

#pragma mark - _biggestCommentInComments Tests

- (void)testBiggestComment_WithMultipleComments_ReturnsBiggest
{
  // Arrange: comment 1 is 10x10, comment 2 is 20x20, comment 3 is 15x15
  NSNumber *comment1 = @(100);
  NSNumber *comment2 = @(200);
  NSNumber *comment3 = @(300);

  OCMStub([_mockView boundingRectOfPatch:100]).andReturn(CGRectMake(0, 0, 10, 10));
  OCMStub([_mockView boundingRectOfPatch:200]).andReturn(CGRectMake(0, 0, 20, 20));
  OCMStub([_mockView boundingRectOfPatch:300]).andReturn(CGRectMake(0, 0, 15, 15));

  // Act
  NSNumber *result = [_mockView _biggestCommentInComments:@[ comment1, comment2, comment3 ]];

  // Assert
  XCTAssertEqualObjects(result, comment2, @"Should return the comment with the largest bounding rect");
}

- (void)testBiggestComment_WithSingleComment_ReturnsThatComment
{
  // Arrange
  NSNumber *comment = @(100);
  OCMStub([_mockView boundingRectOfPatch:100]).andReturn(CGRectMake(0, 0, 50, 50));

  // Act
  NSNumber *result = [_mockView _biggestCommentInComments:@[ comment ]];

  // Assert
  XCTAssertEqualObjects(result, comment, @"Should return the only comment");
}

- (void)testBiggestComment_WithEmptyArray_ReturnsNil
{
  // Act
  NSNumber *result = [_mockView _biggestCommentInComments:@[]];

  // Assert
  XCTAssertNil(result, @"Should return nil for empty comments array");
}

- (void)testBiggestComment_WhenReplacementHasSmallerAxis_KeepsOriginal
{
  // Arrange: comment 1 is 100x5 (wide but short), comment 2 is 10x10
  // The algorithm requires BOTH width AND height to be bigger to replace the current biggest
  NSNumber *comment1 = @(100);
  NSNumber *comment2 = @(200);

  OCMStub([_mockView boundingRectOfPatch:100]).andReturn(CGRectMake(0, 0, 100, 5));
  OCMStub([_mockView boundingRectOfPatch:200]).andReturn(CGRectMake(0, 0, 10, 10));

  // Act
  NSNumber *result = [_mockView _biggestCommentInComments:@[ comment1, comment2 ]];

  // Assert: comment1 is selected first (both dims > CGSizeZero).
  // comment2 cannot replace it because width 10 < 100.
  XCTAssertEqualObjects(result, comment1, @"Original selection should be kept when replacement has a smaller axis");
}

#pragma mark - _smallestCommentInComments Tests

- (void)testSmallestComment_WithMultipleComments_ReturnsSmallest
{
  // Arrange: comment 1 is 10x10, comment 2 is 20x20, comment 3 is 5x5
  NSNumber *comment1 = @(100);
  NSNumber *comment2 = @(200);
  NSNumber *comment3 = @(300);

  OCMStub([_mockView boundingRectOfPatch:100]).andReturn(CGRectMake(0, 0, 10, 10));
  OCMStub([_mockView boundingRectOfPatch:200]).andReturn(CGRectMake(0, 0, 20, 20));
  OCMStub([_mockView boundingRectOfPatch:300]).andReturn(CGRectMake(0, 0, 5, 5));

  // Act
  NSNumber *result = [_mockView _smallestCommentInComments:@[ comment1, comment2, comment3 ]];

  // Assert
  XCTAssertEqualObjects(result, comment3, @"Should return the comment with the smallest bounding rect");
}

- (void)testSmallestComment_WithSingleComment_ReturnsThatComment
{
  // Arrange
  NSNumber *comment = @(100);
  OCMStub([_mockView boundingRectOfPatch:100]).andReturn(CGRectMake(0, 0, 50, 50));

  // Act
  NSNumber *result = [_mockView _smallestCommentInComments:@[ comment ]];

  // Assert
  XCTAssertEqualObjects(result, comment, @"Should return the only comment");
}

- (void)testSmallestComment_WithEmptyArray_ReturnsNil
{
  // Act
  NSNumber *result = [_mockView _smallestCommentInComments:@[]];

  // Assert
  XCTAssertNil(result, @"Should return nil for empty comments array");
}

- (void)testSmallestComment_WhenReplacementHasLargerAxis_KeepsOriginal
{
  // Arrange: comment 1 is 5x100 (narrow but tall), comment 2 is 10x10
  // The algorithm requires BOTH width AND height to be smaller to replace the current smallest
  NSNumber *comment1 = @(100);
  NSNumber *comment2 = @(200);

  OCMStub([_mockView boundingRectOfPatch:100]).andReturn(CGRectMake(0, 0, 5, 100));
  OCMStub([_mockView boundingRectOfPatch:200]).andReturn(CGRectMake(0, 0, 10, 10));

  // Act
  NSNumber *result = [_mockView _smallestCommentInComments:@[ comment1, comment2 ]];

  // Assert: comment1 is selected first (both dims < CGFLOAT_MAX).
  // comment2 cannot replace it because width 10 > 5.
  XCTAssertEqualObjects(result, comment1, @"Original selection should be kept when replacement has a larger axis");
}

#pragma mark - _leftwardsConnectionsWithReference Tests

- (void)testLeftwardsConnections_WhenFromIsRightOfTo_IdentifiesAsLeftward
{
  // Arrange: fromPatch at x=100, toPatch at x=10 (leftward connection)
  DEConnectionModel *connection = [[DEConnectionModel alloc] initWithFromPort:110 fromPatch:1 toPort:200 toPatch:2];

  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];
  connectionsDictionary[@(1)] = [NSMutableSet setWithObject:connection];

  // fromPatch bounding rect at x=100
  OCMStub([_mockView boundingRectOfPatch:1]).andReturn(CGRectMake(100, 0, 20, 10));
  // toPatch bounding rect at x=10
  OCMStub([_mockView boundingRectOfPatch:2]).andReturn(CGRectMake(10, 0, 20, 10));
  // convertToContentRect returns the same rect (identity transform for testing)
  OCMStub([_mockView convertToContentRect:CGRectMake(100, 0, 20, 10)]).andReturn(CGRectMake(100, 0, 20, 10));
  OCMStub([_mockView convertToContentRect:CGRectMake(10, 0, 20, 10)]).andReturn(CGRectMake(10, 0, 20, 10));

  // Act
  NSSet<DEConnectionModel *> *result = [_mockView _leftwardsConnectionsWithReference:1
                                                                         connections:connectionsDictionary];

  // Assert
  XCTAssertTrue([result containsObject:connection], @"Connection from right to left should be identified as leftward");
  XCTAssertEqual(result.count, 1u, @"Should find exactly one leftward connection");
}

- (void)testLeftwardsConnections_WhenFromIsLeftOfTo_NotIdentifiedAsLeftward
{
  // Arrange: fromPatch at x=10, toPatch at x=100 (rightward connection)
  DEConnectionModel *connection = [[DEConnectionModel alloc] initWithFromPort:110 fromPatch:1 toPort:200 toPatch:2];

  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];
  connectionsDictionary[@(1)] = [NSMutableSet setWithObject:connection];

  OCMStub([_mockView boundingRectOfPatch:1]).andReturn(CGRectMake(10, 0, 20, 10));
  OCMStub([_mockView boundingRectOfPatch:2]).andReturn(CGRectMake(100, 0, 20, 10));
  OCMStub([_mockView convertToContentRect:CGRectMake(10, 0, 20, 10)]).andReturn(CGRectMake(10, 0, 20, 10));
  OCMStub([_mockView convertToContentRect:CGRectMake(100, 0, 20, 10)]).andReturn(CGRectMake(100, 0, 20, 10));

  // Act
  NSSet<DEConnectionModel *> *result = [_mockView _leftwardsConnectionsWithReference:1
                                                                         connections:connectionsDictionary];

  // Assert
  XCTAssertEqual(result.count, 0u, @"Rightward connection should not be identified as leftward");
}

- (void)testLeftwardsConnections_WithMixedDirections_OnlyReturnsLeftward
{
  // Arrange: two connections - one leftward, one rightward
  DEConnectionModel *leftwardConnection = [[DEConnectionModel alloc] initWithFromPort:110
                                                                            fromPatch:1
                                                                               toPort:200
                                                                              toPatch:2];
  DEConnectionModel *rightwardConnection = [[DEConnectionModel alloc] initWithFromPort:310
                                                                             fromPatch:3
                                                                                toPort:400
                                                                               toPatch:4];

  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];
  connectionsDictionary[@(1)] = [NSMutableSet setWithObject:leftwardConnection];
  connectionsDictionary[@(3)] = [NSMutableSet setWithObject:rightwardConnection];

  // leftward: from x=100 to x=10
  OCMStub([_mockView boundingRectOfPatch:1]).andReturn(CGRectMake(100, 0, 20, 10));
  OCMStub([_mockView boundingRectOfPatch:2]).andReturn(CGRectMake(10, 0, 20, 10));
  // rightward: from x=10 to x=100
  OCMStub([_mockView boundingRectOfPatch:3]).andReturn(CGRectMake(10, 0, 20, 10));
  OCMStub([_mockView boundingRectOfPatch:4]).andReturn(CGRectMake(100, 0, 20, 10));

  OCMStub([_mockView convertToContentRect:CGRectMake(100, 0, 20, 10)]).andReturn(CGRectMake(100, 0, 20, 10));
  OCMStub([_mockView convertToContentRect:CGRectMake(10, 0, 20, 10)]).andReturn(CGRectMake(10, 0, 20, 10));

  // Act
  NSSet<DEConnectionModel *> *result = [_mockView _leftwardsConnectionsWithReference:1
                                                                         connections:connectionsDictionary];

  // Assert
  XCTAssertEqual(result.count, 1u, @"Should find exactly one leftward connection");
  XCTAssertTrue([result containsObject:leftwardConnection], @"The leftward connection should be in the result");
  XCTAssertFalse([result containsObject:rightwardConnection], @"The rightward connection should not be in the result");
}

- (void)testLeftwardsConnections_WithEmptyDictionary_ReturnsEmptySet
{
  // Arrange
  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];

  // Act
  NSSet<DEConnectionModel *> *result = [_mockView _leftwardsConnectionsWithReference:1
                                                                         connections:connectionsDictionary];

  // Assert
  XCTAssertEqual(result.count, 0u, @"Should return empty set for empty connections dictionary");
}

- (void)testLeftwardsConnections_WhenFromAndToAtSamePosition_NotLeftward
{
  // Arrange: both patches at same x position
  DEConnectionModel *connection = [[DEConnectionModel alloc] initWithFromPort:110 fromPatch:1 toPort:200 toPatch:2];

  NSMutableDictionary<NSNumber *, NSMutableSet<DEConnectionModel *> *> *connectionsDictionary =
    [NSMutableDictionary new];
  connectionsDictionary[@(1)] = [NSMutableSet setWithObject:connection];

  OCMStub([_mockView boundingRectOfPatch:1]).andReturn(CGRectMake(50, 0, 20, 10));
  OCMStub([_mockView boundingRectOfPatch:2]).andReturn(CGRectMake(50, 0, 20, 10));
  OCMStub([_mockView convertToContentRect:CGRectMake(50, 0, 20, 10)]).andReturn(CGRectMake(50, 0, 20, 10));

  // Act
  NSSet<DEConnectionModel *> *result = [_mockView _leftwardsConnectionsWithReference:1
                                                                         connections:connectionsDictionary];

  // Assert
  XCTAssertEqual(result.count, 0u, @"Connection at same position should not be leftward");
}

@end
