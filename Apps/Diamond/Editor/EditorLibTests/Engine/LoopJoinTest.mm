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

#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Engine/builtins/LoopJoinPatch.h>
#import <Model/DEConnectionModel.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

@interface LoopJoinTest : XCTestCase
@end

@implementation LoopJoinTest

- (void)testLoopJoin
{
  const ID loopBuilderID1 = 1001;
  const ID loopBuilderID2 = 1002;
  const ID loopJoinID = 1003;

  NSArray<DEValue *> *const testDEValues = @[
    [DEValue valueWithInteger:19],
    [DEValue valueWithInteger:20],
    [DEValue valueWithInteger:21],
    [DEValue valueWithInteger:22],
    [DEValue valueWithInteger:23],
    [DEValue valueWithInteger:9],
    [DEValue valueWithInteger:8],
    [DEValue valueWithInteger:7],
    [DEValue valueWithInteger:6],
    [DEValue valueWithInteger:5]
  ];

  const NSInteger testValuesCount = [testDEValues count];

  DTComposition c = DTComposition()
                      .child(DTBuiltinPatch(Type::INTEGER, "loop builder", "builtin.loop.builder", loopBuilderID1)
                               .inputByIndex(0, testDEValues[0].engineValue)
                               .inputByIndex(1, testDEValues[1].engineValue)
                               .inputByIndex(2, testDEValues[2].engineValue)
                               .inputByIndex(3, testDEValues[3].engineValue)
                               .inputByIndex(4, testDEValues[4].engineValue))
                      .child(DTBuiltinPatch(Type::INTEGER, "loop builder", "builtin.loop.builder", loopBuilderID2)
                               .inputByIndex(0, testDEValues[5].engineValue)
                               .inputByIndex(1, testDEValues[6].engineValue)
                               .inputByIndex(2, testDEValues[7].engineValue)
                               .inputByIndex(3, testDEValues[8].engineValue)
                               .inputByIndex(4, testDEValues[9].engineValue))
                      .child(DTBuiltinPatch(Type::INTEGER, "loop join", "builtin.loop.join", loopJoinID))
                      .connect({.from = {.patch = loopBuilderID1, .tag = DELoopBuilderPortTagOutput},
                                .to = {.patch = loopJoinID, .index = 0}})
                      .connect({.from = {.patch = loopBuilderID2, .tag = DELoopBuilderPortTagOutput},
                                .to = {.patch = loopJoinID, .index = 1}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchInstance *const loopJoinPatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:loopJoinID];

  const DEIdentifier loopJoinOutputPortIndexID =
    [loopJoinPatch.outputs de_firstObjectPassingTest:^BOOL(
                             DEPortModel *_Nonnull port, NSUInteger idx, BOOL *_Nonnull stop) {
      return port.tag == diamond::engine::LoopJoinPatch::Ports::Index;
    }].identifier;
  const DEIdentifier loopJoinOutputPortValueID =
    [loopJoinPatch.outputs de_firstObjectPassingTest:^BOOL(
                             DEPortModel *_Nonnull port, NSUInteger idx, BOOL *_Nonnull stop) {
      return port.tag == diamond::engine::LoopJoinPatch::Ports::Result;
    }].identifier;

  [testEditor.editor
    setVisibleLoopPorts:[NSSet setWithObjects:@(loopJoinOutputPortIndexID), @(loopJoinOutputPortValueID), nil]];
  [testEditor evaluateAndWaitEditorUpdate:self]; // step a frame

  const auto loopJoinResult = testEditor.modelController.fullLoopValues;
  NSArray<DEValue *> *const loopJoinResultIndexArr = [loopJoinResult objectForKey:@(loopJoinOutputPortIndexID)];
  NSArray<DEValue *> *const loopJoinResultValueArr = [loopJoinResult objectForKey:@(loopJoinOutputPortValueID)];

  XCTAssertEqual(
    loopJoinResultIndexArr.count, testValuesCount, "Length of indices output from Loop Join patch doesn't match.");
  XCTAssertEqual(
    loopJoinResultValueArr.count, testValuesCount, "Length of values outout from Loop Join patch doesn't match.");

  XCTAssertEqualObjects(loopJoinResultValueArr, testDEValues, "Output from Loop Join patch doesn't match.");
}

@end
