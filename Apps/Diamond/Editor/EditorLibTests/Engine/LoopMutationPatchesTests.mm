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
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchModel+Search.h>

using namespace diamond::engine;

@interface LoopMutationPatchesTests : XCTestCase
@end

@implementation LoopMutationPatchesTests

- (void)testLoopReplaceMutation
{
  const ID loopBuilderID = 1;
  const ID replacePatchID = 2;

  DTComposition c = DTComposition()
                      .child(DTBuiltinPatch(Type::FLOAT, "lb", "builtin.loop.builder", loopBuilderID)
                               .inputByIndex(0, 1.0)
                               .inputByIndex(1, 2.0)
                               .inputByIndex(2, 3.0)
                               .inputByIndex(3, 4.0)
                               .inputByIndex(4, 5.0))
                      .child(DTBuiltinPatch(Type::FLOAT, "replace", "builtin.loop.mutations.replace", replacePatchID)
                               .input(DELoopMutationPortTagIndex, 1)
                               .input(DELoopMutationPortTagItem, 9.0))
                      .connect({.from = {.patch = loopBuilderID, .tag = DELoopBuilderPortTagOutput},
                                .to = {.patch = replacePatchID, .tag = DELoopMutationPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchInstance *const replacePatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:replacePatchID];

  const DEIdentifier replacePatchOutputPortID =
    [replacePatch findOutputPortWithTag:DELoopMutationPortTagOutput].identifier;
  const DEIdentifier replacePatchPulsePortID =
    [replacePatch findInputPortWithTag:DELoopMutationPortTagOperate].identifier;
  const DEIdentifier replacePatchValuePortID = [replacePatch findInputPortWithTag:DELoopMutationPortTagItem].identifier;

  [testEditor.editor setVisibleLoopPorts:[NSSet setWithObjects:@(replacePatchOutputPortID), nil]];

  // Confirm that the output loop is initially unchanged.

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto result = testEditor.modelController.fullLoopValues;

  NSArray<DEValue *> *const actualResult = [result objectForKey:@(replacePatchOutputPortID)];

  NSArray<DEValue *> *expectedResult = @[
    [DEValue valueWithFloat:1],
    [DEValue valueWithFloat:2],
    [DEValue valueWithFloat:3],
    [DEValue valueWithFloat:4],
    [DEValue valueWithFloat:5]
  ];

  XCTAssertEqualObjects(actualResult, expectedResult, @"Initial output loop value was changed.");

  // Confirm that the expected mutation occurs when pulse port is turned on

  {
    DEInsertionModel *im = testEditor.editor.currentContainerInsertionModel;
    im = [im addValues:@{@(replacePatchPulsePortID) : [DEValue valueWithBool:YES]}];
    XCTAssert([testEditor.editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  const auto mutated = testEditor.modelController.fullLoopValues;

  NSArray<DEValue *> *actualResultPostMutate = [mutated objectForKey:@(replacePatchOutputPortID)];

  NSArray<DEValue *> *expectedResultPostMutate = @[
    [DEValue valueWithFloat:1],
    [DEValue valueWithFloat:9],
    [DEValue valueWithFloat:3],
    [DEValue valueWithFloat:4],
    [DEValue valueWithFloat:5]
  ];

  XCTAssertEqualObjects(
    actualResultPostMutate, expectedResultPostMutate, @"Element was not correctly replaced in loop");

  // Confirm that replacement does not occur when pulse port is turned off
  {
    DEInsertionModel *im = testEditor.editor.currentContainerInsertionModel;
    im = [im addValues:@{
      @(replacePatchValuePortID) : [DEValue valueWithFloat:55.5],
      @(replacePatchPulsePortID) : [DEValue valueWithBool:NO],
    }];

    XCTAssert([testEditor.editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
  }

  [testEditor evaluateAndWaitEditorUpdate:self];

  const auto mutatedWithOperaterOff = testEditor.modelController.fullLoopValues;

  NSArray<DEValue *> *actualResultMutatedWithOperaterOff =
    [mutatedWithOperaterOff objectForKey:@(replacePatchOutputPortID)];

  NSArray<DEValue *> *expectedResultMutatedWithOperaterOff = @[
    [DEValue valueWithFloat:1],
    [DEValue valueWithFloat:9],
    [DEValue valueWithFloat:3],
    [DEValue valueWithFloat:4],
    [DEValue valueWithFloat:5]
  ];

  XCTAssertEqualObjects(actualResultMutatedWithOperaterOff,
                        expectedResultMutatedWithOperaterOff,
                        @"Output loop changed even though pulse port was turned off");
}

@end
