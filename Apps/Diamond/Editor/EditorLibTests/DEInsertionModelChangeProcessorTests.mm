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

#import <EditorModel/DEInsertionModelChangeProcessor.h>
#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>

@interface DEInsertionModelChangeProcessorTests : XCTestCase
@end

@implementation DEInsertionModelChangeProcessorTests

#pragma mark - Validation

- (void)testValidWithNoDuplicateIdentifiers
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidWithDuplicatePatchIdentifiers
{
  // NOTE: _fakeRoot can't add subpatches with the same identifier, so build it manually
  // for this test.
  DEBuiltinInstance *patchA = [DEBuiltinInstance _fakeInstance:1000 withInputs:@[ @1001 ] andOutputs:@[ @1101 ]];

  DEBuiltinInstance *patchB = [DEBuiltinInstance _fakeInstance:1000 withInputs:@[ @2001 ] andOutputs:@[ @2101 ]];
  DERoot *const root = [DERoot rootWithIdentifier:DEIdentifierInvalid
                                       patchGraph:[DEPatchGraph patchGraphWithPatches:@[ patchA, patchB ]
                                                                          connections:@[]]
                                   layerHierarchy:nil];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertFalse([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidWithDuplicateInputPortIdentifiers
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @2101 ],
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertFalse([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidWithDuplicateOutputPortIdentifiers
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @1101 ],
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertFalse([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidWithDuplicateInputAndOutputPortIdentifiers
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @1001 ],
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertFalse([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidWithDuplicatePatchAndPortIdentifiers
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @1000 ],
      @"outputs" : @[ @1001 ],
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertFalse([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidWithLayerSubpatchNotInLayerHierarchy
{
  DERoot *root = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertFalse([processor processNextRootPatch:root diff:nil]);
}

- (void)testInvalidDiffWithAddedLayerSubpatchNotInLayerHierarchy
{
  DERoot *before = [DERoot _fakeRoot:@{}];
  DERoot *after = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertFalse([processor processNextRootPatch:after
                                            diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
}

- (void)testInvalidDiffWithRemovedLayerSubpatchInLayerHierarchy
{
  DELayer *rootHierarchy = [DELayer modelWithIdentifier:0
                                              sublayers:@[
                                                [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                              ]
                                           maskedLayers:@[]];

  DERoot *before = [[DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
  }] modelByUpdatingLayerHierarchyRoot:rootHierarchy];
  DERoot *after = [[DERoot _fakeRoot:@{}] modelByUpdatingLayerHierarchyRoot:rootHierarchy];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertFalse([processor processNextRootPatch:after
                                            diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
}

- (void)testInvalidDiffWithInsertedLayerInLayerHierarchyNotInSubpatches
{
  DERoot *before = [DERoot _fakeRoot:@{}];

  DELayer *afterHierarchy = [DELayer modelWithIdentifier:DEIdentifierInvalid
                                               sublayers:@[
                                                 [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                               ]
                                            maskedLayers:@[]];
  DERoot *after = [[DERoot _fakeRoot:@{}] modelByUpdatingLayerHierarchyRoot:afterHierarchy];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertFalse([processor processNextRootPatch:after
                                            diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
}

- (void)testInvalidDiffWithDeletedLayerFromLayerHierarchyStillInSubpatches
{
  DELayer *beforeHierarchy = [DELayer modelWithIdentifier:DEIdentifierInvalid
                                                sublayers:@[
                                                  [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                                ]
                                             maskedLayers:@[]];
  DERoot *before = [[DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
  }] modelByUpdatingLayerHierarchyRoot:beforeHierarchy];

  DERoot *after = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertFalse([processor processNextRootPatch:after
                                            diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
}

#pragma mark - RemovedPortIDs

- (void)testDiffRemovedPortIDsWithNoChange
{
  DEComponent *before = [DEComponent _fakeComponent:1000 withInputs:@[ @1001, @1002 ] andOutputs:@[ @1101, @1102 ]];
  DEComponent *after = before;

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after diff:nil]);
  XCTAssertTrue(processor.removedPortIDs.count == 0);

  // Do it again, but using a diff
  processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after
                                           diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
  XCTAssertTrue(processor.removedPortIDs.count == 0);
}

- (void)testDiffRemovedPortIDsWithRemovedInput
{
  DEComponent *before = [DEComponent _fakeComponent:1000 withInputs:@[ @1001, @1002 ] andOutputs:@[ @1101, @1102 ]];

  DEComponent *after = [DEComponent _fakeComponent:1000 withInputs:@[ @1001 ] andOutputs:@[ @1101, @1102 ]];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after diff:nil]);
  XCTAssertTrue(processor.removedPortIDs.count == 1);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1002]);

  // Do it again but using a diff
  processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after
                                           diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
  XCTAssertTrue(processor.removedPortIDs.count == 1);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1002]);
}

- (void)testDiffRemovedPortIDsWithRemovedOutput
{
  DEComponent *before = [DEComponent _fakeComponent:1000 withInputs:@[ @1001, @1002 ] andOutputs:@[ @1101, @1102 ]];

  DEComponent *after = [DEComponent _fakeComponent:1000 withInputs:@[ @1001, @1002 ] andOutputs:@[ @1102 ]];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after diff:nil]);
  XCTAssertTrue(processor.removedPortIDs.count == 1);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1101]);

  // Do it again but using a diff
  processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after
                                           diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
  XCTAssertTrue(processor.removedPortIDs.count == 1);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1101]);
}

- (void)testDiffRemovedPortIDsWithRemovedFromSubpatch
{
  DERoot *before = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001, @1002 ],
      @"outputs" : @[ @1101, @1102 ],
    },
  }];
  DERoot *after = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1002 ],
      @"outputs" : @[ @1101 ],
    },
  }];

  DEInsertionModelChangeProcessor *processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after diff:nil]);
  XCTAssertTrue(processor.removedPortIDs.count == 2);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1001]);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1102]);

  // Do it again but using a diff
  processor = [DEInsertionModelChangeProcessor new];
  XCTAssertTrue([processor processNextRootPatch:before diff:nil]);
  XCTAssertTrue([processor processNextRootPatch:after
                                           diff:[DEPatchGraphDiff diffChangesFromPatch:before toPatch:after]]);
  XCTAssertTrue(processor.removedPortIDs.count == 2);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1001]);
  XCTAssertTrue([processor.removedPortIDs containsObject:@1102]);
}

@end
