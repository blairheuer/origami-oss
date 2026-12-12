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

#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchContainerValidator.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>

@interface DEPatchContainerValidatorTests : XCTestCase

@end

@implementation DEPatchContainerValidatorTests

- (void)testPatchWithUniquePortsUnchanged
{
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001, @1002 ],
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertEqual(patch, validation.upgradedRootPatch); // Asserts pointer equality, which is a stricter guarantee
}

- (void)testPatchWithInputPortCollisionRepaired
{
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001, @1001 ],
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNotNil(validation.upgradedRootPatch);
  XCTAssertNotEqualObjects(patch, validation.upgradedRootPatch);
}

- (void)testPatchWithOutputPortCollisionRepaired
{
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"outputs" : @[ @1001, @1001 ],
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNotNil(validation.upgradedRootPatch);
  XCTAssertNotEqualObjects(patch, validation.upgradedRootPatch);
}

- (void)testPatchWithInputPortCollisionUnrepairableDueInboundConnection
{
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001, @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @"conns" : @ {
      @2001 : @1101,
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNil(validation);
}

- (void)testPatchWithOutputPortCollisionUnrepairableDueOutboundConnection
{
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101, @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @"conns" : @ {
      @2001 : @1101,
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNil(validation);
}

- (void)testPatchWithLayerNotPresentInSubpatches
{
  DELayer *rootHierarchy = [DELayer modelWithIdentifier:0
                                              sublayers:@[ [DELayer modelWithIdentifier:2000
                                                                              sublayers:@[]
                                                                           maskedLayers:@[]] ]
                                           maskedLayers:@[]];

  DERoot *patch = [[DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
  }] modelByUpdatingLayerHierarchyRoot:rootHierarchy];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch, patch);
  // Check that there are no sublayers, but we still have a model
  XCTAssertNotNil(validation.upgradedRootPatch.layerHierarchy.root);
  XCTAssertEqual(validation.upgradedRootPatch.layerHierarchy.root.sublayers.count, 0);
}

- (void)testPatchWithLayerSubpatchInLayerHierarchy
{
  // Should not remove layer in subpatches that is correctly in layer hierarchy.
  DELayer *rootHierarchy = [DELayer modelWithIdentifier:0
                                              sublayers:@[
                                                [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                              ]
                                           maskedLayers:@[]];

  DERoot *patch = [[DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
  }] modelByUpdatingLayerHierarchyRoot:rootHierarchy];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];
  XCTAssertEqual(validation.upgradedRootPatch, patch); // Stronger assert that even pointer equality holds
}

- (void)testPatchWithLayerSubpatchesNotInLayerHierarchy
{
  // Should remove layer in subpatches that is not in layer hierarchy.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  DERoot *expected = [DERoot _fakeRoot:@{
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
  }];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch, patch);
  XCTAssertEqualObjects(expected, validation.upgradedRootPatch);
}

- (void)testPatchWithLayerSubpatchNotInLayerHierarchyAndHasDeleteWithPatch
{
  // Should remove patch that specifies removed layer in deleteWith.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
      @"editorData" : [[DEPatchEditorData emptyRootEditorData] withDeleteWith:[NSSet setWithObject:@1000]],
    },
    @"conns" : @ {
      @1001 : @2101,
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  DERoot *expected = [DERoot _fakeRoot:@{}];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch, patch);
  XCTAssertEqualObjects(expected, validation.upgradedRootPatch);
}

- (void)testPatchWithLayerSubpatchNotInLayerHierarchyAndHasChainedDeleteWithPatches
{
  // Should remove patch that specifies removed layer in deleteWith and the one that specifies that one.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
      @"editorData" : [[DEPatchEditorData emptyRootEditorData] withDeleteWith:[NSSet setWithObject:@1000]],
    },
    @3000 : @ {
      @"inputs" : @[ @3001 ],
      @"outputs" : @[ @3101 ],
      @"editorData" : [[DEPatchEditorData emptyRootEditorData] withDeleteWith:[NSSet setWithObject:@2000]],
    },
    @"conns" : @ {
      @1001 : @2101,
      @2001 : @3101,
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  DERoot *expected = [DERoot _fakeRoot:@{}];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch, patch);
  XCTAssertEqualObjects(expected, validation.upgradedRootPatch);
}

- (void)testPatchWithLayerSubpatchNotInLayerHierarchyAndHasDeleteWithPatchWithAnotherDeleteWith
{
  // Should not remove patch that specifies removed layer in deleteWith but has another as well.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
      @"type" : @(DEPatchTypeLayer),
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @3000 : @ {
      @"inputs" : @[ @3001 ],
      @"outputs" : @[ @3101 ],
      @"editorData" : [[DEPatchEditorData emptyRootEditorData] withDeleteWith:[NSSet setWithObjects:@1000, @2000, nil]],
    },
    @"conns" : @ {
      @1001 : @3101,
      @2001 : @3101,
    },
  }];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  DERoot *expected = [DERoot _fakeRoot:@{
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @3000 : @ {
      @"inputs" : @[ @3001 ],
      @"outputs" : @[ @3101 ],
      @"editorData" : [[DEPatchEditorData emptyRootEditorData] withDeleteWith:[NSSet setWithObjects:@2000, nil]],
    },
    @"conns" : @ {
      @2001 : @3101,
    },
  }];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch, patch);
  XCTAssertEqualObjects(expected, validation.upgradedRootPatch);
}

- (void)testPatchWithDuplicatedLayerInHierarchy
{
  DELayer *rootHierarchy =
    [DELayer modelWithIdentifier:0
                       sublayers:@[
                         [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                         [DELayer modelWithIdentifier:3000
                                            sublayers:@[
                                              [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                              [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                                            ]
                                         maskedLayers:@[]],
                       ]
                    maskedLayers:@[]];

  DERoot *patch = [[DERoot _fakeRoot:@{
    @1000 : @ {},
    @2000 : @ {},
    @3000 : @ {},
  }] modelByUpdatingLayerHierarchyRoot:rootHierarchy];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch, patch);
  XCTAssertNotNil(validation.upgradedRootPatch.layerHierarchy.root);

  XCTAssertEqual(validation.upgradedRootPatch.layerHierarchy.root.sublayers.count, 2);

  DELayer *expectedHierarchy =
    [DELayer modelWithIdentifier:0
                       sublayers:@[
                         [DELayer modelWithIdentifier:2000 sublayers:@[] maskedLayers:@[]],
                         [DELayer modelWithIdentifier:3000
                                            sublayers:@[
                                              [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                            ]
                                         maskedLayers:@[]],
                       ]
                    maskedLayers:@[]];

  XCTAssertEqualObjects(validation.upgradedRootPatch.layerHierarchy.root, expectedHierarchy);
}

- (void)testPatchWithDuplicatedLayerInMasked
{
  DELayer *rootHierarchy =
    [DELayer modelWithIdentifier:0
                       sublayers:@[
                         [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                         [DELayer modelWithIdentifier:2000
                                            sublayers:@[]
                                         maskedLayers:@[
                                           [DELayer modelWithIdentifier:1000 sublayers:@[] maskedLayers:@[]],
                                         ]],
                       ]
                    maskedLayers:@[]];

  DERoot *patch = [[DERoot _fakeRoot:@{
    @1000 : @ {},
    @2000 : @ {},
  }] modelByUpdatingLayerHierarchyRoot:rootHierarchy];

  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];

  XCTAssertNotEqualObjects(validation.upgradedRootPatch.layerHierarchy.root, patch.layerHierarchy.root);
}

- (void)testPatchWithConnectionFromNowhere
{
  // Connection from patch/port that does not exist should be removed.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @"conns" : @ {
      @1001 : @2101,
      @2001 : @3101, // BAD
    },
  }];

  XCTAssertEqual(patch.patchGraph.connections.count, 2);
  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];
  XCTAssertEqual(validation.upgradedRootPatch.patchGraph.connections.count, 1);
}

- (void)testPatchWithConnectionToNowhere
{
  // Connection to patch/port that does not exist should be removed.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @"conns" : @ {
      @1001 : @2101,
      @3001 : @1101, // BAD
    },
  }];

  XCTAssertEqual(patch.patchGraph.connections.count, 2);
  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];
  XCTAssertEqual(validation.upgradedRootPatch.patchGraph.connections.count, 1);
}

- (void)testPatchWithConnectionToFromNowhere
{
  // Connection to/from patches/ports that do not exist should be removed.
  DERoot *patch = [DERoot _fakeRoot:@{
    @1000 : @ {
      @"inputs" : @[ @1001 ],
      @"outputs" : @[ @1101 ],
    },
    @2000 : @ {
      @"inputs" : @[ @2001 ],
      @"outputs" : @[ @2101 ],
    },
    @"conns" : @ {
      @1001 : @2101,
      @3001 : @4101, // BAD
    },
  }];

  XCTAssertEqual(patch.patchGraph.connections.count, 2);
  DEComponentUpgradeResult *validation = [DEPatchContainerValidator validateContainer:patch
                                                                         staticValues:[DIdentifierDictionary new]
                                                                            outErrors:nil];
  XCTAssertEqual(validation.upgradedRootPatch.patchGraph.connections.count, 1);
}

@end
