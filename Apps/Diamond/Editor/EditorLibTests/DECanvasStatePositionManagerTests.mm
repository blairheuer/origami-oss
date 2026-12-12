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

#import <EditorLib/DECanvasStatePositionManager.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECanvasEditorData+Utils.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchEditorDataLibraryInfo+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>

using namespace diamond::editor::canvas;

@interface DECanvasStatePositionManagerTests : XCTestCase

@end

@implementation DECanvasStatePositionManagerTests

- (void)testSetPosition
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  [manager setPosition:CGPointMake(1, 1) forState:1];
  const StatePositions expected = {{1, CGPointMake(1, 1)}};
  XCTAssertEqual(manager.positions, expected);
}

- (void)testSetPositionReplacesExistingValue
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  [manager setPosition:CGPointMake(1, 1) forState:1];
  [manager setPosition:CGPointMake(2, 2) forState:1];
  const StatePositions expected = {{1, CGPointMake(2, 2)}};
  XCTAssertEqual(manager.positions, expected);
}

- (void)testRemovePosition
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  [manager setPosition:CGPointMake(1, 1) forState:1];
  [manager removePositionForState:1];
  const StatePositions expected;
  XCTAssertEqual(manager.positions, expected);
}

- (void)testPositionForStateReturnsNoneForMissingIdentifier
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  const auto position = [manager positionForState:1];
  XCTAssertFalse(position.has_value());
}

- (void)testPositionForStateReturnsValueForKnownIdentifier
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  [manager setPosition:CGPointMake(1, 1) forState:1];
  const auto position = [manager positionForState:1];
  const CGPoint expected = CGPointMake(1, 1);
  XCTAssertTrue(CGPointEqualToPoint(*position, expected));
}

- (void)testPositionForStateReturnsValueForKnownIdentifierAfterReplacement
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  [manager setPosition:CGPointMake(1, 1) forState:1];
  [manager setPosition:CGPointMake(2, 2) forState:1];
  const auto position = [manager positionForState:1];
  const CGPoint expected = CGPointMake(2, 2);
  XCTAssertTrue(CGPointEqualToPoint(*position, expected));
}

- (void)testReadingInitialStateFromEditorData
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];

  DECanvasEditorData *canvasEditorData =
    [[DECanvasEditorData alloc] initWithIdentifier:1
                                          position:CGPointMake(1, 1) // the actual value we want
                                     resizableSize:CGSizeZero];

  DEPatchEditorData *editorData = [[DEPatchEditorData emptyRootEditorData] withCanvasEditorData:canvasEditorData];

  DEComponentInstance *fakeScreen =
    [[DEComponentInstance alloc] initWithIdentifier:0
                                            builtin:700
                                          prototype:@"desktop.Screen"
                                 componentReference:[DComponentReference emptyButShouldBeComponentInstance]
                                               type:DEPatchTypeLayer
                                               name:@"Artboard"
                                             inputs:@[]
                                            outputs:@[]
                                         patchGraph:[DEPatchGraph empty]
                                     layerHierarchy:nil
                                         editorData:editorData
                                replaceableBuiltins:nil
                                   isPatchEphemeral:NO];

  DERoot *root = [DERoot rootWithIdentifier:DEIdentifierInvalid
                                 patchGraph:[DEPatchGraph patchGraphWithPatches:@[ fakeScreen ] connections:@[]]
                             layerHierarchy:nil];

  DEComposition *composition = [DEComposition compositionWithRoot:root];
  [manager readInitialStatePositionsFromComposition:composition];
  const StatePositions expected = {{1, CGPointMake(1, 1)}};
  XCTAssertEqual(manager.positions, expected);
}

- (void)testResetRemovesAllKnownValues
{
  DECanvasStatePositionManager *manager = [DECanvasStatePositionManager new];
  [manager setPosition:CGPointMake(1, 1) forState:1];
  [manager reset];
  XCTAssertTrue(manager.positions.empty());
}

@end
