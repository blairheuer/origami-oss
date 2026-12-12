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

#import <Model/DComponentReference+Utils.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchContainerTraversalTests : XCTestCase
@end

@implementation DEPatchContainerTraversalTests

#pragma mark - Helpers

- (DEPortModel *)_outputPortWithName:(NSString *)name
{
  return [[DEPortModel alloc] initWithName:name
                                identifier:DEIdentifierCreate()
                                       tag:DEIdentifierCreate()
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEPortModel *)_inputPortWithName:(NSString *)name
{
  return [[DEPortModel alloc] initWithName:name
                                identifier:DEIdentifierCreate()
                                       tag:DEIdentifierCreate()
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEBuiltinInstance *)_patchWithName:(NSString *)name
                               inputs:(NSArray<DEPortModel *> *)inputs
                              outputs:(NSArray<DEPortModel *> *)outputs
{
  return [DEBuiltinInstance modelWithIdentifier:DEIdentifierCreate()
                                        builtin:0
                                      prototype:@""
                             componentReference:[DComponentReference emptyBecauseNotAComponent]
                                           type:DEPatchTypeNormal
                                           name:name
                                         inputs:inputs
                                        outputs:outputs
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:[DEPatchEditorData emptyRootEditorData]
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

/// Creates a DERoot container with the given patches and connections.
- (DERoot *)_rootWithPatches:(NSArray<DEPatchInstance *> *)patches
                 connections:(NSArray<DEConnectionModel *> *)connections
{
  DEPatchGraph *graph = [DEPatchGraph patchGraphWithPatches:patches connections:connections];
  return [DERoot rootWithIdentifier:DEIdentifierCreate() patchGraph:graph layerHierarchy:nil];
}

#pragma mark - traverseConnectionsViaPort

- (void)testTraverseConnectionsViaPort_SingleConnection_CallsBlockWithConnectedPatch
{
  // Arrange: root -> patchA (via output port)
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];
  DEPortModel *patchAInput = [self _inputPortWithName:@"aIn"];
  DEPortModel *patchAOutput = [self _outputPortWithName:@"aOut"];

  DEBuiltinInstance *patchA = [self _patchWithName:@"PatchA" inputs:@[ patchAInput ] outputs:@[ patchAOutput ]];

  DEConnectionModel *conn = [DEConnectionModel modelWithFromPortIdentifier:rootOutput.identifier
                                                         ofPatchIdentifier:DEIdentifierInvalid
                                                          toPortIdentifier:patchAInput.identifier
                                                         ofPatchIdentifier:patchA.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA ] connections:@[ conn ]];

  // Act
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      [visited addObject:connectedPatch.name];
                      return DETraversalActionStop;
                    }];

  // Assert
  XCTAssertEqual(visited.count, 1U, @"Should visit exactly one patch");
  XCTAssertEqualObjects(visited.firstObject, @"PatchA", @"Should visit PatchA");
}

- (void)testTraverseConnectionsViaPort_ChainedPatches_TraversesEntireChain
{
  // Arrange: root -> A -> B -> C
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];

  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEPortModel *bOut = [self _outputPortWithName:@"bOut"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[ bOut ]];

  DEPortModel *cIn = [self _inputPortWithName:@"cIn"];
  DEBuiltinInstance *patchC = [self _patchWithName:@"C" inputs:@[ cIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:rootOutput.identifier
                                                          ofPatchIdentifier:DEIdentifierInvalid
                                                           toPortIdentifier:aIn.identifier
                                                          ofPatchIdentifier:patchA.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  DEConnectionModel *conn3 = [DEConnectionModel modelWithFromPortIdentifier:bOut.identifier
                                                          ofPatchIdentifier:patchB.identifier
                                                           toPortIdentifier:cIn.identifier
                                                          ofPatchIdentifier:patchC.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB, patchC ] connections:@[ conn1, conn2, conn3 ]];

  // Act
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      [visited addObject:connectedPatch.name];
                      return DETraversalActionTraverse;
                    }];

  // Assert
  XCTAssertEqual(visited.count, 3U, @"Should traverse all three patches in chain");
  XCTAssertEqualObjects(visited[0], @"A", @"First visited should be A");
  XCTAssertEqualObjects(visited[1], @"B", @"Second visited should be B");
  XCTAssertEqualObjects(visited[2], @"C", @"Third visited should be C");
}

- (void)testTraverseConnectionsViaPort_StopAction_StopsTraversalEarly
{
  // Arrange: root -> A -> B
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];

  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:rootOutput.identifier
                                                          ofPatchIdentifier:DEIdentifierInvalid
                                                           toPortIdentifier:aIn.identifier
                                                          ofPatchIdentifier:patchA.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB ] connections:@[ conn1, conn2 ]];

  // Act: stop at A, should never reach B
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      [visited addObject:connectedPatch.name];
                      return DETraversalActionStop;
                    }];

  // Assert
  XCTAssertEqual(visited.count, 1U, @"Stop action should prevent visiting B");
  XCTAssertEqualObjects(visited.firstObject, @"A", @"Only A should be visited before stop");
}

#pragma mark - traverseConnectionsFromPatchInstance (all outputs)

- (void)testTraverseFromPatchInstance_AllOutputs_TraversesFromEachOutput
{
  // Arrange: patchA has two outputs, each connected to a different patch
  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut1 = [self _outputPortWithName:@"aOut1"];
  DEPortModel *aOut2 = [self _outputPortWithName:@"aOut2"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut1, aOut2 ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[]];

  DEPortModel *cIn = [self _inputPortWithName:@"cIn"];
  DEBuiltinInstance *patchC = [self _patchWithName:@"C" inputs:@[ cIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:aOut1.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:aOut2.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:cIn.identifier
                                                          ofPatchIdentifier:patchC.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB, patchC ] connections:@[ conn1, conn2 ]];

  // Act
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsFromPatchInstance:patchA
                              traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                                DEConnectionModel *traversedConnection) {
                                [visited addObject:connectedPatch.name];
                                return DETraversalActionStop;
                              }];

  // Assert: both B and C should be visited (one from each output)
  XCTAssertEqual(visited.count, 2U, @"Should visit one patch per output port");
  XCTAssertTrue([visited containsObject:@"B"], @"Should visit B from aOut1");
  XCTAssertTrue([visited containsObject:@"C"], @"Should visit C from aOut2");
}

#pragma mark - traverseConnectionsFromPatchInstance with specific port

- (void)testTraverseFromPatchInstance_SpecificPort_OnlyTraversesThatPort
{
  // Arrange: patchA has two outputs, but we only traverse from one
  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut1 = [self _outputPortWithName:@"aOut1"];
  DEPortModel *aOut2 = [self _outputPortWithName:@"aOut2"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut1, aOut2 ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[]];

  DEPortModel *cIn = [self _inputPortWithName:@"cIn"];
  DEBuiltinInstance *patchC = [self _patchWithName:@"C" inputs:@[ cIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:aOut1.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:aOut2.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:cIn.identifier
                                                          ofPatchIdentifier:patchC.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB, patchC ] connections:@[ conn1, conn2 ]];

  // Act: only traverse from aOut1
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsFromPatchInstance:patchA
                                        port:aOut1
                              traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                                DEConnectionModel *traversedConnection) {
                                [visited addObject:connectedPatch.name];
                                return DETraversalActionStop;
                              }];

  // Assert: only B should be visited
  XCTAssertEqual(visited.count, 1U, @"Should only visit patch connected to specified port");
  XCTAssertEqualObjects(visited.firstObject, @"B", @"Should visit B from aOut1 only");
}

#pragma mark - Feedback loop detection

- (void)testTraverseConnectionsViaPort_FeedbackLoop_StopsAtAlreadyVisitedPatch
{
  // Arrange: root -> A -> B -> A (cycle)
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];

  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEPortModel *bOut = [self _outputPortWithName:@"bOut"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[ bOut ]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:rootOutput.identifier
                                                          ofPatchIdentifier:DEIdentifierInvalid
                                                           toPortIdentifier:aIn.identifier
                                                          ofPatchIdentifier:patchA.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  // B connects back to A creating a cycle
  DEConnectionModel *conn3 = [DEConnectionModel modelWithFromPortIdentifier:bOut.identifier
                                                          ofPatchIdentifier:patchB.identifier
                                                           toPortIdentifier:aIn.identifier
                                                          ofPatchIdentifier:patchA.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB ] connections:@[ conn1, conn2, conn3 ]];

  // Act
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      [visited addObject:connectedPatch.name];
                      return DETraversalActionTraverse;
                    }];

  // Assert: A is visited, then B, then A is detected as already visited and traversal stops
  // The block is still called for A the second time (before the visited check), but the
  // visited check prevents infinite recursion
  XCTAssertTrue(visited.count <= 3U, @"Feedback loop should be detected and stop traversal");
  XCTAssertEqualObjects(visited[0], @"A", @"First visit should be A");
  XCTAssertEqualObjects(visited[1], @"B", @"Second visit should be B");
}

#pragma mark - No connections

- (void)testTraverseConnectionsViaPort_NoConnections_BlockNotCalled
{
  // Arrange: root with an output port but no connections
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];

  DERoot *root = [self _rootWithPatches:@[] connections:@[]];

  // Act
  __block NSUInteger callCount = 0;
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      callCount++;
                      return DETraversalActionTraverse;
                    }];

  // Assert
  XCTAssertEqual(callCount, 0U, @"Block should not be called when there are no connections");
}

#pragma mark - traverseBackwardsFromPort

- (void)testTraverseBackwardsFromPort_SingleHop_VisitsConnectedPatch
{
  // Arrange: A -> B (we traverse backwards from B's input)
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[]];

  DEConnectionModel *conn = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                         ofPatchIdentifier:patchA.identifier
                                                          toPortIdentifier:bIn.identifier
                                                         ofPatchIdentifier:patchB.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB ] connections:@[ conn ]];

  // Act
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseBackwardsFromPort:bIn
                   traversedBlock:^DEPortModel *_Nullable(DEPatchInstance *connectedPatch,
                                                          DEConnectionModel *traversedConnection) {
                     [visited addObject:connectedPatch.name];
                     return nil; // stop after one hop
                   }];

  // Assert
  XCTAssertEqual(visited.count, 1U, @"Should visit exactly one patch backwards");
  XCTAssertEqualObjects(visited.firstObject, @"A", @"Should visit A when walking backwards from B");
}

- (void)testTraverseBackwardsFromPort_MultipleHops_TraversesChainBackwards
{
  // Arrange: A -> B -> C, traverse backwards from C's input
  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEPortModel *bOut = [self _outputPortWithName:@"bOut"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[ bOut ]];

  DEPortModel *cIn = [self _inputPortWithName:@"cIn"];
  DEBuiltinInstance *patchC = [self _patchWithName:@"C" inputs:@[ cIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:bOut.identifier
                                                          ofPatchIdentifier:patchB.identifier
                                                           toPortIdentifier:cIn.identifier
                                                          ofPatchIdentifier:patchC.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB, patchC ] connections:@[ conn1, conn2 ]];

  // Act: walk backwards from C, returning the input port to continue
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseBackwardsFromPort:cIn
                   traversedBlock:^DEPortModel *_Nullable(DEPatchInstance *connectedPatch,
                                                          DEConnectionModel *traversedConnection) {
                     [visited addObject:connectedPatch.name];
                     // Return the input port of the current patch to continue backwards
                     return connectedPatch.inputs.firstObject;
                   }];

  // Assert
  XCTAssertEqual(visited.count, 2U, @"Should traverse backwards through B then A");
  XCTAssertEqualObjects(visited[0], @"B", @"First backwards visit should be B");
  XCTAssertEqualObjects(visited[1], @"A", @"Second backwards visit should be A");
}

- (void)testTraverseBackwardsFromPort_ReturnsNil_StopsTraversal
{
  // Arrange: A -> B -> C, but we return nil at B to stop
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEPortModel *bOut = [self _outputPortWithName:@"bOut"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[ bOut ]];

  DEPortModel *cIn = [self _inputPortWithName:@"cIn"];
  DEBuiltinInstance *patchC = [self _patchWithName:@"C" inputs:@[ cIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:bOut.identifier
                                                          ofPatchIdentifier:patchB.identifier
                                                           toPortIdentifier:cIn.identifier
                                                          ofPatchIdentifier:patchC.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB, patchC ] connections:@[ conn1, conn2 ]];

  // Act: return nil at B to stop traversal
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseBackwardsFromPort:cIn
                   traversedBlock:^DEPortModel *_Nullable(DEPatchInstance *connectedPatch,
                                                          DEConnectionModel *traversedConnection) {
                     [visited addObject:connectedPatch.name];
                     return nil; // stop here
                   }];

  // Assert
  XCTAssertEqual(visited.count, 1U, @"Returning nil should stop backwards traversal");
  XCTAssertEqualObjects(visited.firstObject, @"B", @"Should only visit B before stopping");
}

- (void)testTraverseBackwardsFromPort_NoConnection_BlockNotCalled
{
  // Arrange: port with no inbound connection
  DEPortModel *orphanIn = [self _inputPortWithName:@"orphanIn"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ orphanIn ] outputs:@[]];

  DERoot *root = [self _rootWithPatches:@[ patchA ] connections:@[]];

  // Act
  __block NSUInteger callCount = 0;
  [root traverseBackwardsFromPort:orphanIn
                   traversedBlock:^DEPortModel *_Nullable(DEPatchInstance *connectedPatch,
                                                          DEConnectionModel *traversedConnection) {
                     callCount++;
                     return nil;
                   }];

  // Assert
  XCTAssertEqual(callCount, 0U, @"Block should not be called when there is no inbound connection");
}

#pragma mark - Branching graph

- (void)testTraverseConnectionsViaPort_BranchingGraph_VisitsAllBranches
{
  // Arrange: root -> A, A has one output connected to both B and C
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];

  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEPortModel *aOut = [self _outputPortWithName:@"aOut"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[ aOut ]];

  DEPortModel *bIn = [self _inputPortWithName:@"bIn"];
  DEBuiltinInstance *patchB = [self _patchWithName:@"B" inputs:@[ bIn ] outputs:@[]];

  DEPortModel *cIn = [self _inputPortWithName:@"cIn"];
  DEBuiltinInstance *patchC = [self _patchWithName:@"C" inputs:@[ cIn ] outputs:@[]];

  DEConnectionModel *conn1 = [DEConnectionModel modelWithFromPortIdentifier:rootOutput.identifier
                                                          ofPatchIdentifier:DEIdentifierInvalid
                                                           toPortIdentifier:aIn.identifier
                                                          ofPatchIdentifier:patchA.identifier];
  // A's output fans out to both B and C
  DEConnectionModel *conn2 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:bIn.identifier
                                                          ofPatchIdentifier:patchB.identifier];
  DEConnectionModel *conn3 = [DEConnectionModel modelWithFromPortIdentifier:aOut.identifier
                                                          ofPatchIdentifier:patchA.identifier
                                                           toPortIdentifier:cIn.identifier
                                                          ofPatchIdentifier:patchC.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA, patchB, patchC ] connections:@[ conn1, conn2, conn3 ]];

  // Act
  NSMutableArray<NSString *> *visited = [NSMutableArray array];
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      [visited addObject:connectedPatch.name];
                      return DETraversalActionTraverse;
                    }];

  // Assert: A, then both B and C
  XCTAssertEqual(visited.count, 3U, @"Should visit A, B, and C");
  XCTAssertEqualObjects(visited[0], @"A", @"First visited should be A");
  XCTAssertTrue([visited containsObject:@"B"], @"Should visit B in branch");
  XCTAssertTrue([visited containsObject:@"C"], @"Should visit C in branch");
}

#pragma mark - Connection block receives correct connection model

- (void)testTraverseConnectionsViaPort_BlockReceivesCorrectConnection
{
  // Arrange
  DEPortModel *rootOutput = [self _outputPortWithName:@"rootOut"];
  DEPortModel *aIn = [self _inputPortWithName:@"aIn"];
  DEBuiltinInstance *patchA = [self _patchWithName:@"A" inputs:@[ aIn ] outputs:@[]];

  DEConnectionModel *conn = [DEConnectionModel modelWithFromPortIdentifier:rootOutput.identifier
                                                         ofPatchIdentifier:DEIdentifierInvalid
                                                          toPortIdentifier:aIn.identifier
                                                         ofPatchIdentifier:patchA.identifier];

  DERoot *root = [self _rootWithPatches:@[ patchA ] connections:@[ conn ]];

  // Act
  __block DEConnectionModel *receivedConnection = nil;
  [root traverseConnectionsViaPort:rootOutput
                    traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                      DEConnectionModel *traversedConnection) {
                      receivedConnection = traversedConnection;
                      return DETraversalActionStop;
                    }];

  // Assert
  XCTAssertNotNil(receivedConnection, @"Block should receive the connection model");
  XCTAssertEqual(receivedConnection.toPort, aIn.identifier, @"Connection should point to patchA's input");
  XCTAssertEqual(receivedConnection.toPatch, patchA.identifier, @"Connection toPatch should be patchA");
}

@end

NS_ASSUME_NONNULL_END
